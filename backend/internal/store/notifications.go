package store

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"

	"github.com/ZSultanbek/ProductionFlow/backend/internal/domain"
)

// NotificationsForUser lists the user's notifications across all their
// projects, newest first. Pass after = nil for the first page.
func (db *DB) NotificationsForUser(ctx context.Context, userID string, unreadOnly bool, after *Keyset, limit int) ([]domain.Notification, error) {
	var (
		afterTime *time.Time
		afterID   *string
	)
	if after != nil {
		afterTime, afterID = &after.CreatedAt, &after.ID
	}

	// The join on "me" is the access check: only notifications addressed to
	// one of this user's participant rows.
	rows, err := db.Pool.Query(ctx, `
		SELECT n.id::text, n.created_at, n.read_at, p.id::text, p.name, `+changeColumns+`
		FROM notification n
		JOIN participant me ON me.id = n.recipient_participant_id AND me.user_id = $1
		JOIN project p ON p.id = me.project_id
		JOIN change_event ce ON ce.id = n.change_event_id `+changeJoins+`
		WHERE (NOT $2 OR n.read_at IS NULL)
		  AND ($3::timestamptz IS NULL OR (n.created_at, n.id) < ($3, $4::uuid))
		ORDER BY n.created_at DESC, n.id DESC
		LIMIT $5`,
		userID, unreadOnly, afterTime, afterID, limit)
	if err != nil {
		return nil, fmt.Errorf("notifications: %w", err)
	}
	list, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (domain.Notification, error) {
		var n domain.Notification
		dst := append([]any{&n.ID, &n.CreatedAt, &n.ReadAt, &n.ProjectID, &n.ProjectName}, scanChange(&n.Event)...)
		err := row.Scan(dst...)
		return n, err
	})
	if err != nil {
		return nil, fmt.Errorf("notifications: %w", err)
	}
	return list, nil
}

// UnreadCount is the number on the bell.
func (db *DB) UnreadCount(ctx context.Context, userID string) (int, error) {
	var n int
	err := db.Pool.QueryRow(ctx, `
		SELECT count(*)
		FROM notification n
		JOIN participant me ON me.id = n.recipient_participant_id AND me.user_id = $1
		WHERE n.read_at IS NULL`, userID).Scan(&n)
	if err != nil {
		return 0, fmt.Errorf("unread count: %w", err)
	}
	return n, nil
}

// MarkNotificationRead marks one of the user's notifications read. Marking it
// again keeps the first read_at. ErrNotFound if it is not theirs.
func (db *DB) MarkNotificationRead(ctx context.Context, userID, notificationID string) error {
	tag, err := db.Pool.Exec(ctx, `
		UPDATE notification n SET read_at = coalesce(n.read_at, now())
		FROM participant me
		WHERE n.id = $2 AND me.id = n.recipient_participant_id AND me.user_id = $1`,
		userID, notificationID)
	if isInvalidText(err) || (err == nil && tag.RowsAffected() == 0) {
		return ErrNotFound
	}
	if err != nil {
		return fmt.Errorf("mark notification read: %w", err)
	}
	return nil
}

// MarkAllNotificationsRead clears the bell.
func (db *DB) MarkAllNotificationsRead(ctx context.Context, userID string) error {
	_, err := db.Pool.Exec(ctx, `
		UPDATE notification n SET read_at = now()
		FROM participant me
		WHERE n.read_at IS NULL AND me.id = n.recipient_participant_id AND me.user_id = $1`,
		userID)
	if err != nil {
		return fmt.Errorf("mark all notifications read: %w", err)
	}
	return nil
}

// --- devices (Firebase registration tokens) ---

// SaveDeviceToken records that this phone wants pushes for userID. A token
// already saved for someone else moves to this user: it is the same phone,
// and whoever logged in last is who is holding it.
func (db *DB) SaveDeviceToken(ctx context.Context, userID, token, platform string) error {
	_, err := db.Pool.Exec(ctx, `
		INSERT INTO device_token (token, user_id, platform)
		VALUES ($1, $2, $3)
		ON CONFLICT (token) DO UPDATE SET user_id = $2, platform = $3, updated_at = now()`,
		token, userID, platform)
	if err != nil {
		return fmt.Errorf("save device token: %w", err)
	}
	return nil
}

// DeleteDeviceToken forgets a phone on logout. Only the owner's token is
// deleted; anything else is quietly a no-op, so it cannot be used to probe.
func (db *DB) DeleteDeviceToken(ctx context.Context, userID, token string) error {
	_, err := db.Pool.Exec(ctx, `DELETE FROM device_token WHERE token = $1 AND user_id = $2`, token, userID)
	if err != nil {
		return fmt.Errorf("delete device token: %w", err)
	}
	return nil
}

// ForgetDeviceTokens drops tokens Firebase said are dead (app uninstalled).
func (db *DB) ForgetDeviceTokens(ctx context.Context, tokens []string) error {
	_, err := db.Pool.Exec(ctx, `DELETE FROM device_token WHERE token = ANY($1)`, tokens)
	if err != nil {
		return fmt.Errorf("forget device tokens: %w", err)
	}
	return nil
}

// DeviceTokensFor returns the phones of the users behind these participants.
func (db *DB) DeviceTokensFor(ctx context.Context, participantIDs []string) ([]string, error) {
	if len(participantIDs) == 0 {
		return nil, nil
	}
	rows, err := db.Pool.Query(ctx, `
		SELECT DISTINCT dt.token
		FROM device_token dt
		JOIN participant pa ON pa.user_id = dt.user_id
		WHERE pa.id = ANY($1::uuid[])`, participantIDs)
	if err != nil {
		return nil, fmt.Errorf("device tokens: %w", err)
	}
	tokens, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		return nil, fmt.Errorf("device tokens: %w", err)
	}
	return tokens, nil
}
