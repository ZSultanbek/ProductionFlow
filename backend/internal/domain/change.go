package domain

import (
	"strings"
	"time"
)

// Entity types a change event can be about (change_event.entity_type).
const (
	EntityShootingDay = "shooting_day"
	EntityScene       = "scene"
)

// ChangeEvent is one entry of a project's change feed: who changed what, and
// each field's value before and after. Append-only — never edited.
type ChangeEvent struct {
	ID        string
	ProjectID string
	// ActorParticipantID and ActorName are "" when the person was removed
	// from the project later; the event outlives them.
	ActorParticipantID string
	ActorName          string
	EntityType         string
	EntityID           string
	// EntityLabel names the thing for a reader: a scene's number, or a day's
	// current date. "" if it no longer exists.
	EntityLabel string
	Diff        Diff
	CreatedAt   time.Time
}

// Notification is a change event as delivered to one person.
type Notification struct {
	ID          string
	ProjectID   string
	ProjectName string
	Event       ChangeEvent
	CreatedAt   time.Time
	ReadAt      *time.Time // nil while unread
}

// Recipients are the participants a change should notify: everyone affected
// who has an account, except the person who made it.
func (i Impact) Recipients(actorParticipantID string) []string {
	ids := []string{}
	for _, p := range i.Participants {
		if p.HasAccount && p.ID != actorParticipantID {
			ids = append(ids, p.ID)
		}
	}
	return ids
}

var (
	weekdays = []string{"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"}
	months   = []string{"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}
)

// ShortDate writes "2026-11-04" the way the app does: "Wed 4 Nov". Anything
// that is not a date comes back unchanged.
func ShortDate(date string) string {
	t, err := time.Parse("2006-01-02", date)
	if err != nil || !IsDate(date) {
		return date
	}
	return weekdays[t.Weekday()] + " " + t.Format("2") + " " + months[t.Month()-1]
}

// DescribeDayMove is the text of the push notification for a moved day:
//
//	Dead Air · Mon 2 Nov moved
//	Now Wed 4 Nov, call 08:00 · Studio B
//
// The title names the day as people knew it; the body says where to be now,
// which is the one thing someone glancing at a phone needs.
func DescribeDayMove(projectName string, diff Diff, now ShootingDay) (title, body string) {
	before := now.ShootDate
	if c, ok := diff["shoot_date"]; ok && c.From != nil {
		before = *c.From
	}
	title = projectName + " · " + ShortDate(before) + " moved"

	parts := []string{"Now " + ShortDate(now.ShootDate) + ", call " + now.CallTime}
	if now.Location != "" {
		parts = append(parts, now.Location)
	}
	body = strings.Join(parts, " · ")
	return title, body
}
