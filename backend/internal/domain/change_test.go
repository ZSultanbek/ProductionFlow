package domain

import (
	"reflect"
	"testing"
)

func TestRecipientsAreAffectedPeopleWithAccountsExceptTheActor(t *testing.T) {
	in := ImpactInput{DayLinks: []string{"p-madina", "p-daniyar", "p-ruslan", "p-aisha"}, Participants: everyone}
	got := ComputeImpact(monday, in).Recipients("p-madina")
	// Ruslan has no account; Madina is making the change.
	if want := []string{"p-daniyar", "p-aisha"}; !reflect.DeepEqual(got, want) {
		t.Errorf("recipients = %v, want %v", got, want)
	}
	if got := ComputeImpact(monday, ImpactInput{}).Recipients("p-madina"); got == nil || len(got) != 0 {
		t.Errorf("empty day: %#v, want []", got)
	}
}

func TestShortDate(t *testing.T) {
	for in, want := range map[string]string{
		"2026-11-04": "Wed 4 Nov",
		"2026-11-02": "Mon 2 Nov",
		"2027-01-31": "Sun 31 Jan",
		"not a date": "not a date",
	} {
		if got := ShortDate(in); got != want {
			t.Errorf("ShortDate(%q) = %q, want %q", in, got, want)
		}
	}
}

func TestDescribeDayMove(t *testing.T) {
	now := ShootingDay{ShootDate: "2026-11-04", CallTime: "08:00", Location: "Studio B"}
	diff := Diff{"shoot_date": {From: s("2026-11-02"), To: s("2026-11-04")}}

	title, body := DescribeDayMove("Dead Air", diff, now)
	if title != "Dead Air · Mon 2 Nov moved" || body != "Now Wed 4 Nov, call 08:00 · Studio B" {
		t.Errorf("got %q / %q", title, body)
	}

	// Only the call time changed: the title still names the day.
	now.Location = ""
	title, body = DescribeDayMove("Dead Air", Diff{"call_time": {From: s("07:30"), To: s("08:00")}}, now)
	if title != "Dead Air · Wed 4 Nov moved" || body != "Now Wed 4 Nov, call 08:00" {
		t.Errorf("got %q / %q", title, body)
	}
}
