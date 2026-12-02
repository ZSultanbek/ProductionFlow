package http

import (
	"context"
	"errors"
	"net/http"
	"time"

	"github.com/ZSultanbek/ProductionFlow/backend/internal/auth"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/domain"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/push"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/store"
)

// --- wire shapes (docs/api.md, "The impact view") ---

type viaJSON struct {
	Day          bool     `json:"day"`
	SceneNumbers []string `json:"scene_numbers"`
}

type affectedParticipantJSON struct {
	ID          string  `json:"id"`
	DisplayName string  `json:"display_name"`
	Role        string  `json:"role"`
	HasAccount  bool    `json:"has_account"`
	Via         viaJSON `json:"via"`
}

type previewJSON struct {
	PreviewToken string `json:"preview_token"`
	ExpiresAt    string `json:"expires_at"`
	Change       struct {
		Kind          string      `json:"kind"`
		ShootingDayID string      `json:"shooting_day_id"`
		Diff          domain.Diff `json:"diff"`
	} `json:"change"`
	Affected struct {
		Scenes       []sceneRefJSON            `json:"scenes"`
		Participants []affectedParticipantJSON `json:"participants"`
	} `json:"affected"`
	WillNotifyCount int `json:"will_notify_count"`
}

// changeRequest is the body of preview, and (with a token) of apply.
type changeRequest struct {
	Kind          string `json:"kind"`
	ShootingDayID string `json:"shooting_day_id"`
	// A field left out — or sent as null — stays as it is.
	To *struct {
		ShootDate *string `json:"shoot_date"`
		CallTime  *string `json:"call_time"`
		Location  *string `json:"location"`
	} `json:"to"`
}

// handlePreviewChange: POST /api/changes/preview — producer only. Shows who and
// what moving a day would affect, and writes nothing. The steps follow
// docs/architecture.md §4.4; the rule itself is domain.ComputeImpact.
func handlePreviewChange(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var req changeRequest
		if !decodeJSON(w, r, &req) {
			return
		}
		// The day decides whose project this is, so it has to be read before
		// the permission check — but nothing else in the body is looked at
		// until the caller is known to be its producer.
		if req.ShootingDayID == "" {
			writeValidationError(w, domain.FieldErrors{"shooting_day_id": "is required"})
			return
		}
		day, m, ok := dayOf(w, r, deps, req.ShootingDayID, true)
		if !ok {
			return
		}

		fieldErrs := domain.FieldErrors{}
		if req.Kind != domain.ChangeKindMoveDay {
			fieldErrs["kind"] = "must be move_shooting_day"
		}
		var move domain.DayMove
		if req.To == nil {
			fieldErrs["to"] = "is required"
		} else {
			var moveErrs domain.FieldErrors
			move, moveErrs = domain.ValidateDayMove(domain.DayMove{
				ShootDate: req.To.ShootDate, CallTime: req.To.CallTime, Location: req.To.Location,
			})
			for k, v := range moveErrs {
				fieldErrs[k] = v
			}
		}
		if len(fieldErrs) > 0 {
			writeValidationError(w, fieldErrs)
			return
		}

		diff, err := move.Diff(day)
		if errors.Is(err, domain.ErrNoChange) {
			writeError(w, http.StatusUnprocessableEntity, "no_change", "the day already has these values")
			return
		}

		in, err := deps.Scenes.ImpactInput(r.Context(), day)
		if err != nil {
			writeInternalError(w, deps.Logger, "load impact", err)
			return
		}
		impact := domain.ComputeImpact(day, in)

		token, expiresAt := deps.Previews.Sign(auth.PreviewClaims{
			Kind:         domain.ChangeKindMoveDay,
			DayID:        day.ID,
			MoveHash:     move.Fingerprint(),
			DayUpdatedAt: day.UpdatedAt.UnixMicro(),
			ImpactHash:   impact.Fingerprint(),
			UserID:       userIDFrom(r.Context()),
		})

		var out previewJSON
		out.PreviewToken = token
		out.ExpiresAt = formatInstant(expiresAt)
		out.Change.Kind = domain.ChangeKindMoveDay
		out.Change.ShootingDayID = day.ID
		out.Change.Diff = diff
		out.Affected.Scenes = make([]sceneRefJSON, 0, len(impact.Scenes))
		for _, s := range impact.Scenes {
			out.Affected.Scenes = append(out.Affected.Scenes, sceneRefJSON{ID: s.ID, Number: s.Number, Description: s.Description})
		}
		out.Affected.Participants = make([]affectedParticipantJSON, 0, len(impact.Participants))
		for _, p := range impact.Participants {
			out.Affected.Participants = append(out.Affected.Participants, affectedParticipantJSON{
				ID: p.ID, DisplayName: p.DisplayName, Role: string(p.Role), HasAccount: p.HasAccount,
				Via: viaJSON{Day: p.OnSetAllDay, SceneNumbers: p.SceneNumbers},
			})
		}
		out.WillNotifyCount = impact.WillNotify(m.ParticipantID)
		writeJSON(w, http.StatusOK, out)
	}
}

// ChangeStore is the slice of store.DB the apply and feed handlers need.
type ChangeStore interface {
	ApplyDayMove(ctx context.Context, req store.DayMoveRequest) (store.AppliedMove, error)
	ChangesForProject(ctx context.Context, projectID, dayID string, after *store.Keyset, limit int) ([]domain.ChangeEvent, error)
}

type actorJSON struct {
	ParticipantID string `json:"participant_id"`
	DisplayName   string `json:"display_name"`
}

type changeEventJSON struct {
	ID          string      `json:"id"`
	ProjectID   string      `json:"project_id"`
	Actor       *actorJSON  `json:"actor"` // null once the person has left the project
	EntityType  string      `json:"entity_type"`
	EntityID    string      `json:"entity_id"`
	EntityLabel string      `json:"entity_label"`
	Diff        domain.Diff `json:"diff"`
	CreatedAt   string      `json:"created_at"`
}

func toChangeEventJSON(e domain.ChangeEvent) changeEventJSON {
	out := changeEventJSON{
		ID:          e.ID,
		ProjectID:   e.ProjectID,
		EntityType:  e.EntityType,
		EntityID:    e.EntityID,
		EntityLabel: e.EntityLabel,
		Diff:        e.Diff,
		CreatedAt:   formatInstant(e.CreatedAt),
	}
	if out.Diff == nil {
		out.Diff = domain.Diff{}
	}
	if e.ActorParticipantID != "" {
		out.Actor = &actorJSON{ParticipantID: e.ActorParticipantID, DisplayName: e.ActorName}
	}
	return out
}

// handleApplyChange: POST /api/changes/apply — producer only. Step two of the
// impact flow: the same body as the preview plus its token. The store re-checks
// in one transaction that the day and its impact are what the preview showed,
// then moves the day, logs the change and notifies the affected people.
func handleApplyChange(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var req struct {
			changeRequest
			PreviewToken string `json:"preview_token"`
		}
		if !decodeJSON(w, r, &req) {
			return
		}
		if req.ShootingDayID == "" {
			writeValidationError(w, domain.FieldErrors{"shooting_day_id": "is required"})
			return
		}
		day, m, ok := dayOf(w, r, deps, req.ShootingDayID, true)
		if !ok {
			return
		}

		fieldErrs := domain.FieldErrors{}
		if req.Kind != domain.ChangeKindMoveDay {
			fieldErrs["kind"] = "must be move_shooting_day"
		}
		if req.PreviewToken == "" {
			fieldErrs["preview_token"] = "is required; preview the change first"
		}
		var move domain.DayMove
		if req.To == nil {
			fieldErrs["to"] = "is required"
		} else {
			var moveErrs domain.FieldErrors
			move, moveErrs = domain.ValidateDayMove(domain.DayMove{
				ShootDate: req.To.ShootDate, CallTime: req.To.CallTime, Location: req.To.Location,
			})
			for k, v := range moveErrs {
				fieldErrs[k] = v
			}
		}
		if len(fieldErrs) > 0 {
			writeValidationError(w, fieldErrs)
			return
		}

		claims, err := deps.Previews.Verify(req.PreviewToken)
		if errors.Is(err, auth.ErrPreviewExpired) {
			writeError(w, http.StatusConflict, "preview_expired", "this preview is too old; look at the change again")
			return
		}
		// A token that is not ours, or was made for a different change, a
		// different day or a different person, is a stale preview too.
		if err != nil || claims.Kind != domain.ChangeKindMoveDay || claims.DayID != day.ID ||
			claims.MoveHash != move.Fingerprint() || claims.UserID != userIDFrom(r.Context()) {
			writePreviewStale(w)
			return
		}

		applied, err := deps.Changes.ApplyDayMove(r.Context(), store.DayMoveRequest{
			DayID:              day.ID,
			ActorParticipantID: m.ParticipantID,
			Move:               move,
			SeenUpdatedAt:      claims.DayUpdatedAt,
			SeenImpact:         claims.ImpactHash,
		})
		switch {
		case errors.Is(err, store.ErrPreviewStale):
			writePreviewStale(w)
			return
		case errors.Is(err, store.ErrNotFound):
			writeError(w, http.StatusNotFound, "day_not_found", "no such shooting day")
			return
		case err != nil:
			writeInternalError(w, deps.Logger, "apply change", err)
			return
		}

		// After the commit, never inside it: a slow Firebase must not hold
		// the day's lock, and a failed push must not undo the change.
		go pushDayMove(deps, applied)

		writeJSON(w, http.StatusOK, struct {
			ShootingDay   dayJSON         `json:"shooting_day"`
			ChangeEvent   changeEventJSON `json:"change_event"`
			NotifiedCount int             `json:"notified_count"`
		}{toDayJSON(applied.Day), toChangeEventJSON(applied.Event), len(applied.Recipients)})
	}
}

func writePreviewStale(w http.ResponseWriter) {
	writeError(w, http.StatusConflict, "preview_stale",
		"the day or the people on it changed since this preview; look at the change again")
}

// pushDayMove sends the phone notifications for an applied move. It runs on
// its own after the response, so it gets its own context and time limit.
func pushDayMove(deps Deps, applied store.AppliedMove) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	tokens, err := deps.Notifications.DeviceTokensFor(ctx, applied.Recipients)
	if err != nil {
		deps.Logger.Error("push: load device tokens", "error", err)
		return
	}
	if len(tokens) == 0 {
		return
	}
	title, body := domain.DescribeDayMove(applied.ProjectName, applied.Event.Diff, applied.Day)
	dead := deps.Push.Send(ctx, tokens, push.Message{
		Title: title,
		Body:  body,
		Data: map[string]string{
			"project_id":      applied.Day.ProjectID,
			"day_id":          applied.Day.ID,
			"change_event_id": applied.Event.ID,
		},
	})
	if len(dead) > 0 {
		if err := deps.Notifications.ForgetDeviceTokens(ctx, dead); err != nil {
			deps.Logger.Error("push: forget dead tokens", "error", err)
		}
	}
}

// handleListChanges: GET /api/projects/{project_id}/changes — any member. The
// change feed, newest first. ?shooting_day_id= narrows it to one day's history.
func handleListChanges(deps Deps) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		m, ok := memberOf(w, r, deps, r.PathValue("project_id"))
		if !ok {
			return
		}
		// A change event is ordered like a project: created_at, id.
		cursor, limit, fieldErrs := parsePage[projectCursor](r)
		dayID := r.URL.Query().Get("shooting_day_id")
		if dayID != "" && !isUUID(dayID) {
			fieldErrs["shooting_day_id"] = "must be a shooting day id"
		}
		if len(fieldErrs) > 0 {
			writeValidationError(w, fieldErrs)
			return
		}
		var after *store.Keyset
		if cursor != nil {
			after = &store.Keyset{CreatedAt: cursor.CreatedAt, ID: cursor.ID}
		}

		events, err := deps.Changes.ChangesForProject(r.Context(), m.Project.ID, dayID, after, limit+1)
		if err != nil {
			writeInternalError(w, deps.Logger, "list changes", err)
			return
		}
		events, next := page(events, limit, func(e domain.ChangeEvent) any {
			return projectCursor{CreatedAt: e.CreatedAt, ID: e.ID}
		})
		data := make([]changeEventJSON, 0, len(events))
		for _, e := range events {
			data = append(data, toChangeEventJSON(e))
		}
		writeJSON(w, http.StatusOK, listResponse[changeEventJSON]{Data: data, NextCursor: next})
	}
}
