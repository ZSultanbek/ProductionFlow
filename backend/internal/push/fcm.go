package push

import (
	"bytes"
	"context"
	"crypto/rsa"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"net/url"
	"strings"
	"sync"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

// AndroidChannel must match the channel the app creates; Android files every
// notification under a channel the user can switch off in system settings.
const AndroidChannel = "schedule_changes"

const (
	scope       = "https://www.googleapis.com/auth/firebase.messaging"
	fcmEndpoint = "https://fcm.googleapis.com/v1/projects/%s/messages:send"
)

// serviceAccount is the part of a Firebase service-account key file we use.
// The file comes from Firebase console → Project settings → Service accounts
// → Generate new private key.
type serviceAccount struct {
	ProjectID   string `json:"project_id"`
	ClientEmail string `json:"client_email"`
	PrivateKey  string `json:"private_key"`
	TokenURI    string `json:"token_uri"`
}

// FCM sends through the FCM HTTP v1 API.
type FCM struct {
	account serviceAccount
	key     *rsa.PrivateKey
	client  *http.Client
	logger  *slog.Logger
	now     func() time.Time
	// sendURL is fcmEndpoint for the project; a test points it elsewhere.
	sendURL string

	mu          sync.Mutex
	accessToken string
	expiresAt   time.Time
}

// NewFCM reads a service-account key file's contents.
func NewFCM(credentialsJSON []byte, logger *slog.Logger) (*FCM, error) {
	var acc serviceAccount
	if err := json.Unmarshal(credentialsJSON, &acc); err != nil {
		return nil, fmt.Errorf("firebase credentials: not a service-account JSON file: %w", err)
	}
	if acc.ProjectID == "" || acc.ClientEmail == "" || acc.PrivateKey == "" {
		return nil, errors.New("firebase credentials: project_id, client_email and private_key are required")
	}
	if acc.TokenURI == "" {
		acc.TokenURI = "https://oauth2.googleapis.com/token"
	}
	key, err := jwt.ParseRSAPrivateKeyFromPEM([]byte(acc.PrivateKey))
	if err != nil {
		return nil, fmt.Errorf("firebase credentials: private_key: %w", err)
	}
	return &FCM{
		account: acc,
		key:     key,
		client:  &http.Client{Timeout: 10 * time.Second},
		logger:  logger,
		now:     time.Now,
		sendURL: fmt.Sprintf(fcmEndpoint, acc.ProjectID),
	}, nil
}

// Send posts one message per token. FCM v1 has no multicast; a crew is a
// dozen phones, so a loop is fine.
func (f *FCM) Send(ctx context.Context, tokens []string, msg Message) []string {
	if len(tokens) == 0 {
		return nil
	}
	access, err := f.token(ctx)
	if err != nil {
		f.logger.Error("push: get access token", "error", err)
		return nil
	}

	var dead []string
	for _, token := range tokens {
		gone, err := f.sendOne(ctx, access, token, msg)
		if gone {
			dead = append(dead, token)
		}
		if err != nil {
			f.logger.Warn("push: send", "error", err)
		}
	}
	return dead
}

func (f *FCM) sendOne(ctx context.Context, access, token string, msg Message) (gone bool, err error) {
	body, _ := json.Marshal(map[string]any{
		"message": map[string]any{
			"token":        token,
			"notification": map[string]string{"title": msg.Title, "body": msg.Body},
			"data":         msg.Data,
			"android": map[string]any{
				// High priority wakes a dozing phone: a call time moved at
				// night has to be on the lock screen by morning.
				"priority":     "high",
				"notification": map[string]string{"channel_id": AndroidChannel},
			},
		},
	})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, f.sendURL, bytes.NewReader(body))
	if err != nil {
		return false, err
	}
	req.Header.Set("Authorization", "Bearer "+access)
	req.Header.Set("Content-Type", "application/json")

	resp, err := f.client.Do(req)
	if err != nil {
		return false, err
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusOK {
		return false, nil
	}

	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 4096))
	// 404 UNREGISTERED: the app was uninstalled or its token rotated.
	// 400 INVALID_ARGUMENT on the token: it was never valid. Both: forget it.
	gone = resp.StatusCode == http.StatusNotFound ||
		(resp.StatusCode == http.StatusBadRequest && strings.Contains(string(raw), "registration token"))
	return gone, fmt.Errorf("fcm answered %d: %s", resp.StatusCode, raw)
}

// token returns a cached OAuth access token, fetching a new one a minute
// before the old one expires. Google's tokens last an hour.
func (f *FCM) token(ctx context.Context) (string, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	now := f.now()
	if f.accessToken != "" && now.Before(f.expiresAt.Add(-time.Minute)) {
		return f.accessToken, nil
	}

	assertion, err := jwt.NewWithClaims(jwt.SigningMethodRS256, jwt.MapClaims{
		"iss":   f.account.ClientEmail,
		"scope": scope,
		"aud":   f.account.TokenURI,
		"iat":   now.Unix(),
		"exp":   now.Add(time.Hour).Unix(),
	}).SignedString(f.key)
	if err != nil {
		return "", err
	}

	form := url.Values{
		"grant_type": {"urn:ietf:params:oauth:grant-type:jwt-bearer"},
		"assertion":  {assertion},
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, f.account.TokenURI, strings.NewReader(form.Encode()))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	resp, err := f.client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		raw, _ := io.ReadAll(io.LimitReader(resp.Body, 4096))
		return "", fmt.Errorf("token endpoint answered %d: %s", resp.StatusCode, raw)
	}
	var answer struct {
		AccessToken string `json:"access_token"`
		ExpiresIn   int    `json:"expires_in"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&answer); err != nil || answer.AccessToken == "" {
		return "", fmt.Errorf("token endpoint: unexpected answer (%v)", err)
	}
	f.accessToken = answer.AccessToken
	f.expiresAt = now.Add(time.Duration(answer.ExpiresIn) * time.Second)
	return f.accessToken, nil
}
