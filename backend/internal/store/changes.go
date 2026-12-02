package store

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"

	"github.com/ZSultanbek/ProductionFlow/backend/internal/domain"
)

// ErrPreviewStale: what the producer confirmed is no longer true — the day
// was changed, or someone was attached to it or taken off it, since the
// preview. Nothing was written.
var ErrPreviewStale = errors.New("store: preview no longer matches the day")

// DayMoveRequest is a confirmed move, with what the preview saw.
type DayMoveRequest struct {
	DayID              string
	ActorParticipantID string
	Move               domain.DayMove
	// From the preview token: the day's updated_at (Unix microseconds) and
	// the fingerprint of the impact the producer was shown.
	SeenUpdatedAt int64
	SeenImpact    string
}

// AppliedMove is what applying a move did.
type AppliedMove struct {
	Day         domain.ShootingDay
	ProjectName string
	Event       domain.ChangeEvent
	// Recipients are the participants who got a notification.
	Recipients []string
}

// ApplyDayMove is step two of the impact flow (docs/architecture.md §4.4), in
// one transaction: lock the day, check that it and its impact are exactly what
// the preview showed, move it, log the change, notify the affected people.
//
// Every write that changes who a day affects takes the same lock first
// (lockDays), so the impact recomputed here cannot change before COMMIT.
func (db *DB) ApplyDayMove(ctx context.Context, req DayMoveRequest) (AppliedMove, error) {
	var out AppliedMove
	err := db.WithTx(ctx, func(tx pgx.Tx) error {
		day := domain.ShootingDay{}
		err := tx.QueryRow(ctx, `
			SELECT `+dayColumns+`, p.name
			FROM shooting_day d
			JOIN project p ON p.id = d.project_id
			WHERE d.id = $1
			FOR UPDATE OF d`, req.DayID,
		).Scan(&day.ID, &day.ProjectID, &day.ShootDate, &day.CallTime, &day.Location, &day.UpdatedAt, &out.ProjectName)
		if errors.Is(err, pgx.ErrNoRows) || isInvalidText(err) {
			return ErrNotFound
		}
		if err != nil {
			return err
		}

		// Someone else moved the day after the preview.
		if day.UpdatedAt.UnixMicro() != req.SeenUpdatedAt {
			return ErrPreviewStale
		}
		// Someone attached a person to the day, or took one off it.
		in, err := loadImpactInput(ctx, tx, day)
		if err != nil {
			return err
		}
		impact := domain.ComputeImpact(day, in)
		if impact.Fingerprint() != req.SeenImpact {
			return ErrPreviewStale
		}
		diff, err := req.Move.Diff(day)
		if err != nil {
			// Unreachable while updated_at matches, but never write an empty event.
			return ErrPreviewStale
		}

		err = tx.QueryRow(ctx, `
			UPDATE shooting_day AS d SET
				shoot_date = coalesce($2::date, d.shoot_date),
				call_time  = coalesce($3::time, d.call_time),
				location   = coalesce($4, d.location),
				updated_at = now()
			WHERE d.id = $1
			RETURNING `+dayColumns,
			day.ID, req.Move.ShootDate, req.Move.CallTime, req.Move.Location,
		).Scan(&out.Day.ID, &out.Day.ProjectID, &out.Day.ShootDate, &out.Day.CallTime, &out.Day.Location, &out.Day.UpdatedAt)
		if err != nil {
			return err
		}
		out.Day.SceneCount = len(impact.Scenes)

		raw, err := json.Marshal(diff)
		if err != nil {
			return err
		}
		out.Event = domain.ChangeEvent{
			ProjectID:          day.ProjectID,
			ActorParticipantID: req.ActorParticipantID,
			EntityType:         domain.EntityShootingDay,
			EntityID:           day.ID,
			EntityLabel:        out.Day.ShootDate,
			Diff:               diff,
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO change_event (project_id, actor_participant_id, entity_type, entity_id, diff)
			VALUES ($1, $2, 'shooting_day', $3, $4)
			RETURNING id::text, created_at,
			          (SELECT display_name FROM participant WHERE id = $2)`,
			day.ProjectID, req.ActorParticipantID, day.ID, raw,
		).Scan(&out.Event.ID, &out.Event.CreatedAt, &out.Event.ActorName)
		if err != nil {
			return err
		}

		out.Recipients = impact.Recipients(req.ActorParticipantID)
		_, err = tx.Exec(ctx, `
			INSERT INTO notification (recipient_participant_id, change_event_id)
			SELECT unnest($1::uuid[]), $2`,
			out.Recipients, out.Event.ID)
		return err
	})
	switch {
	case errors.Is(err, ErrNotFound), errors.Is(err, ErrPreviewStale):
		return AppliedMove{}, err
	case err != nil:
		return AppliedMove{}, fmt.Errorf("apply day move: %w", err)
	}
	return out, nil
}

// changeColumns and changeJoins read a ChangeEvent; scanChange reads them in
// this order. Callers alias change_event as ce.
//
// The label is looked up at read time rather than stored: a scene's number
// never changes, and for a day "where is it now" is more useful in a feed
// than where it was when the event was written.
const (
	changeColumns = `ce.id::text, ce.project_id::text,
		coalesce(ce.actor_participant_id::text, ''), coalesce(actor.display_name, ''),
		ce.entity_type, ce.entity_id::text,
		coalesce(sc.number, to_char(sd.shoot_date, 'YYYY-MM-DD'), ''),
		ce.diff, ce.created_at`
	changeJoins = `
		LEFT JOIN participant actor ON actor.id = ce.actor_participant_id
		LEFT JOIN scene sc ON ce.entity_type = 'scene' AND sc.id = ce.entity_id
		LEFT JOIN shooting_day sd ON ce.entity_type = 'shooting_day' AND sd.id = ce.entity_id`
)

func scanChange(dst *domain.ChangeEvent) []any {
	return []any{&dst.ID, &dst.ProjectID, &dst.ActorParticipantID, &dst.ActorName,
		&dst.EntityType, &dst.EntityID, &dst.EntityLabel, &dst.Diff, &dst.CreatedAt}
}

// ChangesForProject is the change feed, newest first. dayID, if not "", keeps
// only the history of that day: its own moves, and scenes moved onto or off it.
// Pass after = nil for the first page.
func (db *DB) ChangesForProject(ctx context.Context, projectID, dayID string, after *Keyset, limit int) ([]domain.ChangeEvent, error) {
	var (
		day       *string
		afterTime *time.Time
		afterID   *string
	)
	if dayID != "" {
		day = &dayID
	}
	if after != nil {
		afterTime, afterID = &after.CreatedAt, &after.ID
	}

	rows, err := db.Pool.Query(ctx, `
		SELECT `+changeColumns+`
		FROM change_event ce `+changeJoins+`
		WHERE ce.project_id = $1
		  AND ($2::text IS NULL
		       OR ce.entity_id = $2::uuid
		       OR (ce.entity_type = 'scene'
		           AND $2::text IN (ce.diff #>> '{shooting_day_id,from}', ce.diff #>> '{shooting_day_id,to}')))
		  AND ($3::timestamptz IS NULL OR (ce.created_at, ce.id) < ($3, $4::uuid))
		ORDER BY ce.created_at DESC, ce.id DESC
		LIMIT $5`,
		projectID, day, afterTime, afterID, limit)
	if err != nil {
		return nil, fmt.Errorf("changes for project: %w", err)
	}
	events, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (domain.ChangeEvent, error) {
		var e domain.ChangeEvent
		err := row.Scan(scanChange(&e)...)
		return e, err
	})
	if err != nil {
		return nil, fmt.Errorf("changes for project: %w", err)
	}
	return events, nil
}
