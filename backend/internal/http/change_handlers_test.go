package http

import (
	"context"
	"fmt"
	"net/http"
	"sort"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/ZSultanbek/ProductionFlow/backend/internal/auth"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/domain"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/push"
	"github.com/ZSultanbek/ProductionFlow/backend/internal/store"
)

// --- fakes for US-08 and US-09 ---

// fakeChanges applies moves to fakeDays with the same checks as the real
// store: updated_at and the impact fingerprint must still match the preview.
type fakeChanges struct {
	mu       sync.Mutex
	projects *fakeProjects
	days     *fakeDays
	scenes   *fakeScenes
	notes    *fakeNotifications
	events   []domain.ChangeEvent
	n        int
}

func (f *fakeChanges) ApplyDayMove(ctx context.Context, req store.DayMoveRequest) (store.AppliedMove, error) {
	f.mu.Lock()
	defer f.mu.Unlock()

	f.days.mu.Lock()
	index := -1
	for i, d := range f.days.days {
		if d.ID == req.DayID {
			index = i
		}
	}
	if index < 0 {
		f.days.mu.Unlock()
		return store.AppliedMove{}, store.ErrNotFound
	}
	day := f.days.days[index]
	f.days.mu.Unlock()

	if day.UpdatedAt.UnixMicro() != req.SeenUpdatedAt {
		return store.AppliedMove{}, store.ErrPreviewStale
	}
	in, _ := f.scenes.ImpactInput(ctx, day)
	impact := domain.ComputeImpact(day, in)
	if impact.Fingerprint() != req.SeenImpact {
		return store.AppliedMove{}, store.ErrPreviewStale
	}
	diff, err := req.Move.Diff(day)
	if err != nil {
		return store.AppliedMove{}, store.ErrPreviewStale
	}

	if req.Move.ShootDate != nil {
		day.ShootDate = *req.Move.ShootDate
	}
	if req.Move.CallTime != nil {
		day.CallTime = *req.Move.CallTime
	}
	if req.Move.Location != nil {
		day.Location = *req.Move.Location
	}
	day.UpdatedAt = day.UpdatedAt.Add(time.Second)
	f.days.mu.Lock()
	f.days.days[index] = day
	f.days.mu.Unlock()

	f.n++
	m, _ := f.projectOf(day.ProjectID)
	event := domain.ChangeEvent{
		ID: fmt.Sprintf("99999999-0000-4000-8000-%012d", f.n), ProjectID: day.ProjectID,
		ActorParticipantID: req.ActorParticipantID, ActorName: "Madina",
		EntityType: domain.EntityShootingDay, EntityID: day.ID, EntityLabel: day.ShootDate,
		Diff: diff, CreatedAt: time.Date(2026, 11, 2, 10, 0, f.n, 0, time.UTC),
	}
	f.events = append(f.events, event)
	recipients := impact.Recipients(req.ActorParticipantID)
	f.notes.deliver(recipients, event, m.Name)
	return store.AppliedMove{Day: day, ProjectName: m.Name, Event: event, Recipients: recipients}, nil
}

func (f *fakeChanges) projectOf(projectID string) (domain.Project, bool) {
	f.projects.mu.Lock()
	defer f.projects.mu.Unlock()
	p, ok := f.projects.projects[projectID]
	return p, ok
}

func (f *fakeChanges) ChangesForProject(_ context.Context, projectID, dayID string, _ *store.Keyset, limit int) ([]domain.ChangeEvent, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	var out []domain.ChangeEvent
	for i := len(f.events) - 1; i >= 0; i-- {
		e := f.events[i]
		if e.ProjectID == projectID && (dayID == "" || e.EntityID == dayID) {
			out = append(out, e)
		}
	}
	if len(out) > limit {
		out = out[:limit]
	}
	return out, nil
}

type fakeNote struct {
	n             domain.Notification
	participantID string
}

type fakeNotifications struct {
	mu       sync.Mutex
	projects *fakeProjects
	notes    []fakeNote
	devices  map[string]string // token → user id
	n        int
}

func (f *fakeNotifications) deliver(participantIDs []string, e domain.ChangeEvent, projectName string) {
	f.mu.Lock()
	defer f.mu.Unlock()
	for _, pid := range participantIDs {
		f.n++
		f.notes = append(f.notes, fakeNote{participantID: pid, n: domain.Notification{
			ID: fmt.Sprintf("88888888-0000-4000-8000-%012d", f.n), ProjectID: e.ProjectID,
			ProjectName: projectName, Event: e, CreatedAt: e.CreatedAt,
		}})
	}
}

// mine reports whether participantID belongs to userID.
func (f *fakeNotifications) mine(userID, participantID string) bool {
	f.projects.mu.Lock()
	defer f.projects.mu.Unlock()
	for _, pa := range f.projects.participants {
		if pa.ID == participantID {
			return pa.UserID == userID
		}
	}
	return false
}

func (f *fakeNotifications) NotificationsForUser(_ context.Context, userID string, unreadOnly bool, _ *store.Keyset, limit int) ([]domain.Notification, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	var out []domain.Notification
	for i := len(f.notes) - 1; i >= 0; i-- {
		note := f.notes[i]
		if f.mine(userID, note.participantID) && (!unreadOnly || note.n.ReadAt == nil) {
			out = append(out, note.n)
		}
	}
	if len(out) > limit {
		out = out[:limit]
	}
	return out, nil
}

func (f *fakeNotifications) UnreadCount(ctx context.Context, userID string) (int, error) {
	list, _ := f.NotificationsForUser(ctx, userID, true, nil, 1000)
	return len(list), nil
}

func (f *fakeNotifications) MarkNotificationRead(_ context.Context, userID, id string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	for i, note := range f.notes {
		if note.n.ID == id && f.mine(userID, note.participantID) {
			if note.n.ReadAt == nil {
				at := time.Date(2026, 11, 2, 11, 0, 0, 0, time.UTC)
				f.notes[i].n.ReadAt = &at
			}
			return nil
		}
	}
	return store.ErrNotFound
}

func (f *fakeNotifications) MarkAllNotificationsRead(ctx context.Context, userID string) error {
	list, _ := f.NotificationsForUser(ctx, userID, true, nil, 1000)
	for _, n := range list {
		_ = f.MarkNotificationRead(ctx, userID, n.ID)
	}
	return nil
}

func (f *fakeNotifications) SaveDeviceToken(_ context.Context, userID, token, _ string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.devices[token] = userID
	return nil
}

func (f *fakeNotifications) DeleteDeviceToken(_ context.Context, userID, token string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.devices[token] == userID {
		delete(f.devices, token)
	}
	return nil
}

func (f *fakeNotifications) ForgetDeviceTokens(_ context.Context, tokens []string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	for _, t := range tokens {
		delete(f.devices, t)
	}
	return nil
}

func (f *fakeNotifications) DeviceTokensFor(_ context.Context, participantIDs []string) ([]string, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	var out []string
	for token, userID := range f.devices {
		for _, pid := range participantIDs {
			if f.mine(userID, pid) {
				out = append(out, token)
			}
		}
	}
	sort.Strings(out)
	return out, nil
}

// fakePush hands every push to the test through a channel: pushes are sent
// after the response, so the test has to wait for them.
type fakePush struct {
	sent chan pushed
	dead map[string]bool
}

type pushed struct {
	tokens []string
	msg    push.Message
}

func (f *fakePush) Send(_ context.Context, tokens []string, msg push.Message) []string {
	f.sent <- pushed{tokens, msg}
	var dead []string
	for _, t := range tokens {
		if f.dead[t] {
			dead = append(dead, t)
		}
	}
	return dead
}

func (f *fakePush) wait(t *testing.T) pushed {
	t.Helper()
	select {
	case p := <-f.sent:
		return p
	case <-time.After(2 * time.Second):
		t.Fatal("no push was sent")
		return pushed{}
	}
}

// --- helpers ---

func (f crewFixture) previewMove(t *testing.T, dayID string, to map[string]any) previewResponse {
	t.Helper()
	rec := do(t, f.h, http.MethodPost, "/api/changes/preview", f.producer.Token, preview(dayID, to))
	if rec.Code != http.StatusOK {
		t.Fatalf("preview: status %d, body %s", rec.Code, rec.Body)
	}
	return decode[previewResponse](t, rec)
}

func apply(dayID string, to map[string]any, token string) map[string]any {
	body := preview(dayID, to)
	body["preview_token"] = token
	return body
}

type applyResponse struct {
	ShootingDay   dayJSON         `json:"shooting_day"`
	ChangeEvent   changeEventJSON `json:"change_event"`
	NotifiedCount int             `json:"notified_count"`
}

type notificationsResponse struct {
	Data        []notificationJSON `json:"data"`
	NextCursor  *string            `json:"next_cursor"`
	UnreadCount int                `json:"unread_count"`
}

// --- US-08: apply ---

func TestApplyMovesTheDayLogsItAndNotifiesTheCrew(t *testing.T) {
	f := newCrew(t)
	day := f.addDay(t, "2026-11-02", "07:30", "Kok-Tobe")
	daniyar := f.participantID(t, f.crew.Token)
	do(t, f.h, http.MethodPut, "/api/days/"+day.ID+"/participants", f.producer.Token,
		map[string]any{"participant_ids": []string{daniyar}})
	// Daniyar's phone has the app.
	if rec := do(t, f.h, http.MethodPost, "/api/me/devices", f.crew.Token,
		map[string]string{"token": "phone-daniyar", "platform": "android"}); rec.Code != http.StatusNoContent {
		t.Fatalf("save device: %d %s", rec.Code, rec.Body)
	}

	to := map[string]any{"shoot_date": "2026-11-04", "call_time": "08:00"}
	p := f.previewMove(t, day.ID, to)
	rec := do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token, apply(day.ID, to, p.PreviewToken))
	if rec.Code != http.StatusOK {
		t.Fatalf("apply: status %d, body %s", rec.Code, rec.Body)
	}
	got := decode[applyResponse](t, rec)

	if got.ShootingDay.ShootDate != "2026-11-04" || got.ShootingDay.CallTime != "08:00" || got.NotifiedCount != 1 {
		t.Errorf("applied = %+v", got)
	}
	if got.ChangeEvent.Actor == nil || got.ChangeEvent.EntityType != "shooting_day" ||
		*got.ChangeEvent.Diff["shoot_date"].From != "2026-11-02" {
		t.Errorf("event = %+v", got.ChangeEvent)
	}

	// The push: to Daniyar's phone, saying where to be now.
	sent := f.deps.Push.(*fakePush).wait(t)
	if strings.Join(sent.tokens, ",") != "phone-daniyar" ||
		sent.msg.Title != "Dead Air · Mon 2 Nov moved" || sent.msg.Body != "Now Wed 4 Nov, call 08:00 · Kok-Tobe" ||
		sent.msg.Data["day_id"] != day.ID {
		t.Errorf("push = %+v", sent)
	}

	// The bell: one unread for Daniyar, nothing for Madina, who made it.
	bell := decode[notificationsResponse](t, do(t, f.h, http.MethodGet, "/api/me/notifications", f.crew.Token, nil))
	if bell.UnreadCount != 1 || len(bell.Data) != 1 || bell.Data[0].Project.Name != "Dead Air" || bell.Data[0].ReadAt != nil {
		t.Fatalf("daniyar's notifications = %+v", bell)
	}
	if mine := decode[notificationsResponse](t, do(t, f.h, http.MethodGet, "/api/me/notifications", f.producer.Token, nil)); len(mine.Data) != 0 {
		t.Errorf("the producer notified herself: %+v", mine)
	}

	// Reading it; someone else cannot.
	readPath := "/api/me/notifications/" + bell.Data[0].ID + "/read"
	errorOf(t, do(t, f.h, http.MethodPost, readPath, f.producer.Token, nil), http.StatusNotFound, "notification_not_found")
	if rec := do(t, f.h, http.MethodPost, readPath, f.crew.Token, nil); rec.Code != http.StatusNoContent {
		t.Errorf("read: %d", rec.Code)
	}
	bell = decode[notificationsResponse](t, do(t, f.h, http.MethodGet, "/api/me/notifications?unread_only=true", f.crew.Token, nil))
	if bell.UnreadCount != 0 || len(bell.Data) != 0 {
		t.Errorf("after reading: %+v", bell)
	}

	// The feed shows it, newest first; so does the day's own history.
	for _, path := range []string{"/api/projects/" + f.project.ID + "/changes", "/api/projects/" + f.project.ID + "/changes?shooting_day_id=" + day.ID} {
		feed := decode[listResponse[changeEventJSON]](t, do(t, f.h, http.MethodGet, path, f.crew.Token, nil))
		if len(feed.Data) != 1 || feed.Data[0].ID != got.ChangeEvent.ID {
			t.Errorf("%s = %+v", path, feed)
		}
	}
}

func TestApplyRefusesAPreviewThatNoLongerHolds(t *testing.T) {
	f := newCrew(t)
	day := f.addDay(t, "2026-11-02", "07:30", "Kok-Tobe")
	to := map[string]any{"location": "Studio B"}
	p := f.previewMove(t, day.ID, to)

	// A different change than the one previewed.
	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token,
		apply(day.ID, map[string]any{"location": "Studio C"}, p.PreviewToken)), http.StatusConflict, "preview_stale")
	// A token that is not ours.
	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token,
		apply(day.ID, to, p.PreviewToken+"x")), http.StatusConflict, "preview_stale")

	// Someone is put on the day after the preview.
	daniyar := f.participantID(t, f.crew.Token)
	do(t, f.h, http.MethodPut, "/api/days/"+day.ID+"/participants", f.producer.Token,
		map[string]any{"participant_ids": []string{daniyar}})
	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token,
		apply(day.ID, to, p.PreviewToken)), http.StatusConflict, "preview_stale")

	// Preview again, and it goes through — once.
	p = f.previewMove(t, day.ID, to)
	if rec := do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token, apply(day.ID, to, p.PreviewToken)); rec.Code != http.StatusOK {
		t.Fatalf("apply after a fresh preview: %d %s", rec.Code, rec.Body)
	}
	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token,
		apply(day.ID, to, p.PreviewToken)), http.StatusConflict, "preview_stale")
}

func TestApplyWithAnExpiredPreview(t *testing.T) {
	f := newCrew(t)
	day := f.addDay(t, "2026-11-02", "07:30", "Kok-Tobe")
	// Signed with the server's key, but already past its time.
	old := auth.NewPreviews([]byte("test-secret-test-secret-test-secret"), -time.Minute)
	token, _ := old.Sign(auth.PreviewClaims{Kind: "move_shooting_day", DayID: day.ID})

	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token,
		apply(day.ID, map[string]any{"location": "x"}, token)), http.StatusConflict, "preview_expired")
}

func TestApplyRules(t *testing.T) {
	f := newCrew(t)
	day := f.addDay(t, "2026-11-02", "07:30", "Kok-Tobe")
	to := map[string]any{"location": "Studio B"}

	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.crew.Token, apply(day.ID, to, "t")), http.StatusForbidden, "forbidden")
	errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.stranger.Token, apply(day.ID, to, "t")), http.StatusNotFound, "day_not_found")
	e := errorOf(t, do(t, f.h, http.MethodPost, "/api/changes/apply", f.producer.Token, preview(day.ID, to)),
		http.StatusUnprocessableEntity, "validation_failed")
	if e.Error.Fields["preview_token"] == "" {
		t.Errorf("fields = %v", e.Error.Fields)
	}
	errorOf(t, do(t, f.h, http.MethodGet, "/api/projects/"+f.project.ID+"/changes?shooting_day_id=x", f.crew.Token, nil),
		http.StatusUnprocessableEntity, "validation_failed")
	errorOf(t, do(t, f.h, http.MethodGet, "/api/projects/"+f.project.ID+"/changes", f.stranger.Token, nil),
		http.StatusNotFound, "project_not_found")
}

// --- US-09: the bell and the phone ---

func TestDevicesAndReadAll(t *testing.T) {
	f := newCrew(t)
	notes := f.deps.Notifications.(*fakeNotifications)

	e := errorOf(t, do(t, f.h, http.MethodPost, "/api/me/devices", f.crew.Token,
		map[string]string{"token": " ", "platform": "ios"}), http.StatusUnprocessableEntity, "validation_failed")
	if e.Error.Fields["token"] == "" || e.Error.Fields["platform"] == "" {
		t.Errorf("fields = %v", e.Error.Fields)
	}

	do(t, f.h, http.MethodPost, "/api/me/devices", f.crew.Token, map[string]string{"token": "abc:def", "platform": "android"})
	// Someone else cannot unregister Daniyar's phone.
	do(t, f.h, http.MethodDelete, "/api/me/devices/abc:def", f.producer.Token, nil)
	if len(notes.devices) != 1 {
		t.Errorf("devices = %v", notes.devices)
	}
	if rec := do(t, f.h, http.MethodDelete, "/api/me/devices/abc:def", f.crew.Token, nil); rec.Code != http.StatusNoContent || len(notes.devices) != 0 {
		t.Errorf("logout: %d, devices %v", rec.Code, notes.devices)
	}

	if rec := do(t, f.h, http.MethodPost, "/api/me/notifications/read-all", f.crew.Token, nil); rec.Code != http.StatusNoContent {
		t.Errorf("read-all: %d", rec.Code)
	}
	errorOf(t, do(t, f.h, http.MethodGet, "/api/me/notifications?unread_only=yes", f.crew.Token, nil),
		http.StatusUnprocessableEntity, "validation_failed")
}
