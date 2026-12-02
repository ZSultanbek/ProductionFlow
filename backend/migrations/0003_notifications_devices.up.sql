-- 0003: what US-08 and US-09 need. See docs/architecture.md §3.
--
--   notification   in-app notice to one participant about one change event
--   device_token   phones that want a push for those notices (Firebase)

BEGIN;

CREATE TABLE notification (
    id                       uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_participant_id uuid        NOT NULL REFERENCES participant (id) ON DELETE CASCADE,
    change_event_id          uuid        NOT NULL REFERENCES change_event (id) ON DELETE CASCADE,
    created_at               timestamptz NOT NULL DEFAULT now(),
    read_at                  timestamptz,
    -- One notice per person per change, however many reasons they had.
    UNIQUE (recipient_participant_id, change_event_id)
);

-- The bell asks "my unread ones, newest first" on every screen.
CREATE INDEX notification_recipient_unread_idx
    ON notification (recipient_participant_id, created_at DESC)
    WHERE read_at IS NULL;

CREATE INDEX notification_recipient_created_idx
    ON notification (recipient_participant_id, created_at DESC, id DESC);

-- A Firebase registration token belongs to one app install. The token is the
-- key, not (user, token): when a second person logs in on the same phone, the
-- token moves to them, so the first one stops getting pushes there.
CREATE TABLE device_token (
    token      text        PRIMARY KEY CHECK (length(token) BETWEEN 1 AND 4096),
    user_id    uuid        NOT NULL REFERENCES app_user (id) ON DELETE CASCADE,
    platform   text        NOT NULL CHECK (platform IN ('android')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX device_token_user_idx ON device_token (user_id);

COMMIT;
