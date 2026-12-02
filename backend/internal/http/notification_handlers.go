package http

import (
	"context"
	"errors"
	"net/http"
	"strings"

	"github.com/ZSultanbek/ProductionFlow/backend/internal/domain"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/store"
)

// NotificationStore is the slice of store.DB the notification and device
// handlers need.
type NotificationStore interface {
	NotificationsForUser(ctx context.Context, userID string, unreadOnly bool, after *store.Keyset, limit int) ([]domain.Notification, error)
	UnreadCount(ctx context.Context, userID string) (int, error)
	MarkNotificationRead(ctx context.Context, userID, notificationID string) error
	MarkAllNotificationsRead(ctx context.Context, userID string) error
	SaveDeviceToken(ctx context.Context, userID, token, platform string) error
	DeleteDeviceToken(ctx context.Context, userID, token string) error
	ForgetDeviceTokens(ctx context.Context, tokens []string) error
	DeviceTokensFor(ctx context.Context, participantIDs []string) ([]string, error)
}

type notificationJSON struct {
	ID      string `json:"id"`
	Project struct {
		ID   string `json:"id"`
		Name string `json:"name"`
	} `json:"project"`
	ChangeEvent changeEventJSON `json:"change_event"`
	CreatedAt   string          `json:"created_at"`
	ReadAt      *string         `json:"read_at"`
}

func toNotificationJSON(n domain.Notification) notificationJSON {
	out := notificationJSON{
		ID:          n.ID,
		ChangeEvent: toChangeEventJSON(n.Event),
		CreatedAt:   formatInstant(n.CreatedAt),
	}
	out.Project.ID, out.Project.Name = n.ProjectID, n.ProjectName
	if n.ReadAt != nil {
		at := formatInstant(*n.ReadAt)
		out.ReadAt = &at
	}
	return out
}

// handleListNotifications: GET /api/me/notifications — the caller's own,
// newest first, with the number for the bell. ?unread_only=true for just the
// unread ones.
func handleListNotifications(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		cursor, limit, fieldErrs := parsePage[projectCursor](r)
		unreadOnly := false
		switch r.URL.Query().Get("unread_only") {
		case "", "false":
		case "true":
			unreadOnly = true
		default:
			fieldErrs["unread_only"] = "must be true or false"
		}
		if len(fieldErrs) > 0 {
			writeValidationError(w, fieldErrs)
			return
		}
		var after *store.Keyset
		if cursor != nil {
			after = &store.Keyset{CreatedAt: cursor.CreatedAt, ID: cursor.ID}
		}

		userID := userIDFrom(r.Context())
		list, err := deps.Notifications.NotificationsForUser(r.Context(), userID, unreadOnly, after, limit+1)
		if err != nil {
			writeInternalError(w, deps.Logger, "list notifications", err)
			return
		}
		unread, err := deps.Notifications.UnreadCount(r.Context(), userID)
		if err != nil {
			writeInternalError(w, deps.Logger, "count unread", err)
			return
		}

		list, next := page(list, limit, func(n domain.Notification) any {
			return projectCursor{CreatedAt: n.CreatedAt, ID: n.ID}
		})
		data := make([]notificationJSON, 0, len(list))
		for _, n := range list {
			data = append(data, toNotificationJSON(n))
		}
		writeJSON(w, http.StatusOK, struct {
			Data        []notificationJSON `json:"data"`
			NextCursor  *string            `json:"next_cursor"`
			UnreadCount int                `json:"unread_count"`
		}{data, next, unread})
	}
}

// handleReadNotification: POST /api/me/notifications/{notification_id}/read.
func handleReadNotification(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		err := deps.Notifications.MarkNotificationRead(r.Context(), userIDFrom(r.Context()), r.PathValue("notification_id"))
		if errors.Is(err, store.ErrNotFound) {
			writeError(w, http.StatusNotFound, "notification_not_found", "no such notification")
			return
		}
		if err != nil {
			writeInternalError(w, deps.Logger, "read notification", err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}

// handleReadAllNotifications: POST /api/me/notifications/read-all.
func handleReadAllNotifications(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if err := deps.Notifications.MarkAllNotificationsRead(r.Context(), userIDFrom(r.Context())); err != nil {
			writeInternalError(w, deps.Logger, "read all notifications", err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}

const maxDeviceTokenLen = 4096

// handleSaveDevice: POST /api/me/devices — the phone's Firebase registration
// token, sent after login and whenever Firebase rotates it.
func handleSaveDevice(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var req struct {
			Token    string `json:"token"`
			Platform string `json:"platform"`
		}
		if !decodeJSON(w, r, &req) {
			return
		}
		fieldErrs := domain.FieldErrors{}
		req.Token = strings.TrimSpace(req.Token)
		if req.Token == "" || len(req.Token) > maxDeviceTokenLen {
			fieldErrs["token"] = "must be a Firebase registration token"
		}
		if req.Platform != "android" {
			fieldErrs["platform"] = "must be android"
		}
		if len(fieldErrs) > 0 {
			writeValidationError(w, fieldErrs)
			return
		}
		if err := deps.Notifications.SaveDeviceToken(r.Context(), userIDFrom(r.Context()), req.Token, req.Platform); err != nil {
			writeInternalError(w, deps.Logger, "save device", err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}

// handleDeleteDevice: DELETE /api/me/devices/{token} — on logout, so the next
// person on this phone does not get the last one's notifications.
func handleDeleteDevice(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if err := deps.Notifications.DeleteDeviceToken(r.Context(), userIDFrom(r.Context()), r.PathValue("token")); err != nil {
			writeInternalError(w, deps.Logger, "delete device", err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}
