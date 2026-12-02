package push

import (
	"context"
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/json"
	"encoding/pem"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"

	"github.com/golang-jwt/jwt/v5"
)

// fakeGoogle plays both Google endpoints: the OAuth token exchange and FCM.
type fakeGoogle struct {
	mu        sync.Mutex
	key       *rsa.PrivateKey
	tokenHits int
	sent      []map[string]any
	deadToken string
}

func (g *fakeGoogle) handler(t *testing.T) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("POST /token", func(w http.ResponseWriter, r *http.Request) {
		_ = r.ParseForm()
		// The assertion must be signed with the service account's key.
		_, err := jwt.Parse(r.PostForm.Get("assertion"), func(*jwt.Token) (any, error) { return &g.key.PublicKey, nil },
			jwt.WithValidMethods([]string{"RS256"}))
		if err != nil {
			t.Errorf("bad assertion: %v", err)
			http.Error(w, "bad", http.StatusBadRequest)
			return
		}
		g.mu.Lock()
		g.tokenHits++
		g.mu.Unlock()
		_ = json.NewEncoder(w).Encode(map[string]any{"access_token": "ya29.test", "expires_in": 3600})
	})
	mux.HandleFunc("POST /send", func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("Authorization") != "Bearer ya29.test" {
			http.Error(w, "no token", http.StatusUnauthorized)
			return
		}
		var body map[string]any
		raw, _ := io.ReadAll(r.Body)
		_ = json.Unmarshal(raw, &body)
		msg := body["message"].(map[string]any)
		if msg["token"] == g.deadToken {
			http.Error(w, `{"error":{"status":"NOT_FOUND","details":[{"errorCode":"UNREGISTERED"}]}}`, http.StatusNotFound)
			return
		}
		g.mu.Lock()
		g.sent = append(g.sent, msg)
		g.mu.Unlock()
		_, _ = w.Write([]byte(`{"name":"projects/p/messages/1"}`))
	})
	return mux
}

func newTestFCM(t *testing.T) (*FCM, *fakeGoogle) {
	t.Helper()
	key, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatal(err)
	}
	g := &fakeGoogle{key: key, deadToken: "uninstalled"}
	srv := httptest.NewServer(g.handler(t))
	t.Cleanup(srv.Close)

	pemKey := pem.EncodeToMemory(&pem.Block{Type: "PRIVATE KEY", Bytes: mustPKCS8(t, key)})
	creds, _ := json.Marshal(map[string]string{
		"type":         "service_account",
		"project_id":   "productionflow-test",
		"client_email": "push@productionflow-test.iam.gserviceaccount.com",
		"private_key":  string(pemKey),
		"token_uri":    srv.URL + "/token",
	})
	f, err := NewFCM(creds, slog.New(slog.NewTextHandler(io.Discard, nil)))
	if err != nil {
		t.Fatal(err)
	}
	f.sendURL = srv.URL + "/send"
	return f, g
}

func mustPKCS8(t *testing.T, key *rsa.PrivateKey) []byte {
	t.Helper()
	b, err := x509.MarshalPKCS8PrivateKey(key)
	if err != nil {
		t.Fatal(err)
	}
	return b
}

func TestFCMSendsToEveryTokenAndReportsDeadOnes(t *testing.T) {
	f, g := newTestFCM(t)
	msg := Message{Title: "Dead Air · Mon 2 Nov moved", Body: "Now Wed 4 Nov, call 08:00", Data: map[string]string{"day_id": "d1"}}

	dead := f.Send(context.Background(), []string{"phone-a", "uninstalled", "phone-b"}, msg)

	if len(dead) != 1 || dead[0] != "uninstalled" {
		t.Errorf("dead = %v, want [uninstalled]", dead)
	}
	if len(g.sent) != 2 {
		t.Fatalf("sent %d messages, want 2", len(g.sent))
	}
	first := g.sent[0]
	note := first["notification"].(map[string]any)
	android := first["android"].(map[string]any)
	if note["title"] != msg.Title || first["data"].(map[string]any)["day_id"] != "d1" ||
		android["notification"].(map[string]any)["channel_id"] != AndroidChannel {
		t.Errorf("message = %v", first)
	}

	// The access token is cached between sends.
	f.Send(context.Background(), []string{"phone-c"}, msg)
	if g.tokenHits != 1 {
		t.Errorf("token fetched %d times, want once", g.tokenHits)
	}
}

func TestNewFCMRejectsBrokenCredentials(t *testing.T) {
	for name, creds := range map[string]string{
		"not json":       "nope",
		"missing fields": `{"project_id":"p"}`,
		"bad key":        `{"project_id":"p","client_email":"e","private_key":"-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----\n"}`,
	} {
		if _, err := NewFCM([]byte(creds), slog.Default()); err == nil {
			t.Errorf("%s: accepted", name)
		} else if strings.Contains(err.Error(), "BEGIN") {
			t.Errorf("%s: the error leaks the key: %v", name, err)
		}
	}
}
