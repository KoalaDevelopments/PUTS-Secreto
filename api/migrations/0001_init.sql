CREATE TABLE events (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  code TEXT NOT NULL UNIQUE,
  event_date TEXT,
  suggested_value_cents INTEGER,
  currency TEXT NOT NULL DEFAULT 'BRL',
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'drawn')),
  created_at TEXT NOT NULL,
  drawn_at TEXT
);

CREATE TABLE participants (
  id TEXT PRIMARY KEY,
  event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  name_key TEXT NOT NULL,
  token_hash TEXT NOT NULL UNIQUE,
  joined_at TEXT NOT NULL,
  UNIQUE (event_id, name_key)
);
CREATE INDEX idx_participants_event ON participants(event_id);

CREATE TABLE wishlist_items (
  id TEXT PRIMARY KEY,
  participant_id TEXT NOT NULL REFERENCES participants(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  url TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE INDEX idx_wishlist_participant ON wishlist_items(participant_id);

CREATE TABLE exclusions (
  id TEXT PRIMARY KEY,
  event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  giver_id TEXT NOT NULL REFERENCES participants(id) ON DELETE CASCADE,
  receiver_id TEXT NOT NULL REFERENCES participants(id) ON DELETE CASCADE,
  UNIQUE (giver_id, receiver_id),
  CHECK (giver_id <> receiver_id)
);
CREATE INDEX idx_exclusions_event ON exclusions(event_id);

CREATE TABLE assignments (
  event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  giver_id TEXT PRIMARY KEY REFERENCES participants(id) ON DELETE CASCADE,
  receiver_id TEXT NOT NULL UNIQUE REFERENCES participants(id) ON DELETE CASCADE
);
CREATE INDEX idx_assignments_event ON assignments(event_id);
