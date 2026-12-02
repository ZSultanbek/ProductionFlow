// Package push sends phone notifications through Firebase Cloud Messaging.
//
// It is deliberately small: one message shape, Android only, and no Firebase
// SDK. The Admin SDK would pull in dozens of Google packages for what is two
// HTTPS calls — exchange a signed JWT for an access token, then POST each
// message — and golang-jwt, already a dependency, signs the JWT.
//
// Pushes are best effort. The in-app notification row is the record; a push
// that fails is logged and forgotten.
package push

import "context"

// Message is one notification, the same for every phone it goes to.
type Message struct {
	Title string
	Body  string
	// Data travels with the notification so tapping it can open the right
	// screen: project_id, day_id.
	Data map[string]string
}

// Sender delivers a message to phones. It returns the tokens Firebase says
// are gone for good (the app was uninstalled), so the caller can forget them.
type Sender interface {
	Send(ctx context.Context, tokens []string, msg Message) (dead []string)
}

// Disabled is the Sender used when no Firebase credentials are configured —
// local development, tests, and any deploy that has not set them up yet.
type Disabled struct{}

func (Disabled) Send(context.Context, []string, Message) []string { return nil }
