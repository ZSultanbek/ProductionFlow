package store

import (
	"context"
	"errors"
	"testing"

	"github.com/ZSultanbek/ProductionFlow/backend/internal/domain"
)

// See store_test.go for how to run these: they need TEST_DATABASE_URL.

func str(s string) *string { return &s }

// previewOf is what the preview handler would have put in the token.
func previewOf(t *testing.T, p production, day domain.ShootingDay) (int64, string) {
	t.Helper()
	ctx := context.Background()
	db := p.db
	fresh, _, err := db.DayForUser(ctx, p.madina.ID, day.ID)
	if err != nil {
		t.Fatal(err)
	}
	in, err := db.ImpactInput(ctx, fresh)
	if err != nil {
		t.Fatal(err)
	}
	return fresh.UpdatedAt.UnixMicro(), domain.ComputeImpact(fresh, in).Fingerprint()
}

func TestApplyDayMoveMovesLogsAndNotifies(t *testing.T) {
	p := newProduction(t)
	ctx := context.Background()
	pid := p.m.Project.ID
	day := newDay(t, p.db, pid, "2026-11-02", "07:30", "Kok-Tobe")
	ruslan, _ := p.db.CreateParticipant(ctx, pid, domain.ParticipantInput{DisplayName: "Ruslan", Role: domain.RoleCrew})
	newScene(t, p.db, pid, day.ID, "12A", p.aisha.ID, ruslan.ID, p.m.ParticipantID)
	putOnSetAllDay(t, p.db, day.ID, p.daniyar.ID)

	seenAt, seenImpact := previewOf(t, p, day)
	got, err := p.db.ApplyDayMove(ctx, DayMoveRequest{
		DayID: day.ID, ActorParticipantID: p.m.ParticipantID,
		Move:          domain.DayMove{ShootDate: str("2026-11-04"), CallTime: str("08:00")},
		SeenUpdatedAt: seenAt, SeenImpact: seenImpact,
	})
	if err != nil {
		t.Fatal(err)
	}

	if got.Day.ShootDate != "2026-11-04" || got.Day.CallTime != "08:00" || got.Day.Location != "Kok-Tobe" {
		t.Errorf("day = %+v", got.Day)
	}
	if got.Event.ActorName != "madina" || got.Event.EntityType != "shooting_day" || len(got.Event.Diff) != 2 {
		t.Errorf("event = %+v", got.Event)
	}
	// Daniyar and Aisha. Not Ruslan (no account), not Madina (she did it).
	if len(got.Recipients) != 2 {
		t.Errorf("recipients = %v", got.Recipients)
	}

	// The feed has it, and the day's own history has it.
	for _, dayID := range []string{"", day.ID} {
		feed, err := p.db.ChangesForProject(ctx, pid, dayID, nil, 10)
		if err != nil {
			t.Fatal(err)
		}
		if len(feed) != 1 || feed[0].ID != got.Event.ID || feed[0].EntityLabel != "2026-11-04" ||
			*feed[0].Diff["shoot_date"].From != "2026-11-02" {
			t.Errorf("feed (day %q) = %+v", dayID, feed)
		}
	}

	// Aisha has one unread notification about it.
	aishaUser := userOf(t, p.db, p.aisha)
	list, err := p.db.NotificationsForUser(ctx, aishaUser, false, nil, 10)
	if err != nil {
		t.Fatal(err)
	}
	if len(list) != 1 || list[0].Event.ID != got.Event.ID || list[0].ProjectName != "Dead Air" || list[0].ReadAt != nil {
		t.Fatalf("aisha's notifications = %+v", list)
	}
	if n, _ := p.db.UnreadCount(ctx, aishaUser); n != 1 {
		t.Errorf("unread = %d", n)
	}
	if err := p.db.MarkNotificationRead(ctx, aishaUser, list[0].ID); err != nil {
		t.Fatal(err)
	}
	if n, _ := p.db.UnreadCount(ctx, aishaUser); n != 0 {
		t.Errorf("unread after read = %d", n)
	}
	// Madina cannot mark Aisha's notification, and gets none herself.
	if err := p.db.MarkNotificationRead(ctx, p.madina.ID, list[0].ID); !errors.Is(err, ErrNotFound) {
		t.Errorf("someone else's notification: err = %v", err)
	}
	if mine, _ := p.db.NotificationsForUser(ctx, p.madina.ID, false, nil, 10); len(mine) != 0 {
		t.Errorf("the actor was notified: %+v", mine)
	}
}

func TestApplyDayMoveIsStaleAfterSomeoneIsAttached(t *testing.T) {
	p := newProduction(t)
	ctx := context.Background()
	day := newDay(t, p.db, p.m.Project.ID, "2026-11-02", "07:30", "Kok-Tobe")
	seenAt, seenImpact := previewOf(t, p, day)

	// After the preview, Aisha is put on set for the day.
	if _, err := p.db.SetDayParticipants(ctx, day.ID, []string{p.aisha.ID}); err != nil {
		t.Fatal(err)
	}

	_, err := p.db.ApplyDayMove(ctx, DayMoveRequest{
		DayID: day.ID, ActorParticipantID: p.m.ParticipantID,
		Move: domain.DayMove{Location: str("Studio B")}, SeenUpdatedAt: seenAt, SeenImpact: seenImpact,
	})
	if !errors.Is(err, ErrPreviewStale) {
		t.Fatalf("err = %v, want ErrPreviewStale", err)
	}
	sheet, _ := p.db.CallSheetForUser(ctx, p.madina.ID, day.ID)
	if sheet.Day.Location != "Kok-Tobe" {
		t.Error("a stale apply wrote anyway")
	}
}

func TestApplyDayMoveTwiceWithOnePreviewIsStale(t *testing.T) {
	p := newProduction(t)
	ctx := context.Background()
	day := newDay(t, p.db, p.m.Project.ID, "2026-11-02", "07:30", "Kok-Tobe")
	seenAt, seenImpact := previewOf(t, p, day)
	req := DayMoveRequest{
		DayID: day.ID, ActorParticipantID: p.m.ParticipantID,
		Move: domain.DayMove{Location: str("Studio B")}, SeenUpdatedAt: seenAt, SeenImpact: seenImpact,
	}

	if _, err := p.db.ApplyDayMove(ctx, req); err != nil {
		t.Fatal(err)
	}
	// The second confirm of the same preview — a double tap, or a second
	// producer — sees updated_at moved on.
	if _, err := p.db.ApplyDayMove(ctx, req); !errors.Is(err, ErrPreviewStale) {
		t.Errorf("second apply: err = %v, want ErrPreviewStale", err)
	}
}

func TestDayHistoryIncludesScenesMovedOnAndOff(t *testing.T) {
	p := newProduction(t)
	ctx := context.Background()
	pid := p.m.Project.ID
	day := newDay(t, p.db, pid, "2026-11-02", "07:30", "Kok-Tobe")
	other := newDay(t, p.db, pid, "2026-11-03", "07:30", "Tram stop")
	sc, _ := p.db.CreateScene(ctx, pid, domain.SceneInput{Number: "14"})

	move := func(dayID string) {
		if _, err := p.db.UpdateScene(ctx, p.m.ParticipantID, sc.ID, domain.ScenePatch{SetDay: true, ShootingDayID: dayID}); err != nil {
			t.Fatal(err)
		}
	}
	move(day.ID)   // onto the day
	move(other.ID) // off it, onto the other
	move("")       // off every day

	history, err := p.db.ChangesForProject(ctx, pid, day.ID, nil, 10)
	if err != nil {
		t.Fatal(err)
	}
	if len(history) != 2 || history[0].EntityLabel != "14" {
		t.Errorf("history of the day = %+v, want the two moves that touched it", history)
	}
	all, _ := p.db.ChangesForProject(ctx, pid, "", nil, 2)
	if len(all) != 2 {
		t.Errorf("limit 2 gave %d", len(all))
	}
	rest, _ := p.db.ChangesForProject(ctx, pid, "", &Keyset{CreatedAt: all[1].CreatedAt, ID: all[1].ID}, 10)
	if len(rest) != 1 {
		t.Errorf("second page = %d events, want 1", len(rest))
	}
}

func TestDeviceTokensFollowWhoeverLoggedInLast(t *testing.T) {
	p := newProduction(t)
	ctx := context.Background()
	aisha, daniyar := userOf(t, p.db, p.aisha), userOf(t, p.db, p.daniyar)
	token := "fcm-" + randomEmail(t, "token")

	if err := p.db.SaveDeviceToken(ctx, aisha, token, "android"); err != nil {
		t.Fatal(err)
	}
	if got, _ := p.db.DeviceTokensFor(ctx, []string{p.aisha.ID}); len(got) != 1 {
		t.Errorf("aisha's tokens = %v", got)
	}

	// Daniyar logs in on the same phone.
	if err := p.db.SaveDeviceToken(ctx, daniyar, token, "android"); err != nil {
		t.Fatal(err)
	}
	if got, _ := p.db.DeviceTokensFor(ctx, []string{p.aisha.ID}); len(got) != 0 {
		t.Errorf("aisha still gets pushes on Daniyar's phone: %v", got)
	}

	// Aisha cannot delete it any more; Firebase saying it is dead can.
	_ = p.db.DeleteDeviceToken(ctx, aisha, token)
	if got, _ := p.db.DeviceTokensFor(ctx, []string{p.daniyar.ID}); len(got) != 1 {
		t.Errorf("someone else deleted Daniyar's token")
	}
	if err := p.db.ForgetDeviceTokens(ctx, []string{token}); err != nil {
		t.Fatal(err)
	}
	if got, _ := p.db.DeviceTokensFor(ctx, []string{p.daniyar.ID}); len(got) != 0 {
		t.Errorf("dead token kept: %v", got)
	}
}

func userOf(t *testing.T, db *DB, p domain.Participant) string {
	t.Helper()
	if p.UserID == "" {
		t.Fatal("participant has no account")
	}
	return p.UserID
}
