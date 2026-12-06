-- Live streaming rooms (non-breaking additive schema).
CREATE TABLE IF NOT EXISTS live_streams (
  id TEXT PRIMARY KEY,
  host_id TEXT NOT NULL,
  title TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'live',
  created_at TEXT NOT NULL,
  ended_at TEXT,
  FOREIGN KEY (host_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_live_streams_status ON live_streams(status);
CREATE INDEX IF NOT EXISTS idx_live_streams_host ON live_streams(host_id);
CREATE INDEX IF NOT EXISTS idx_live_streams_created ON live_streams(created_at);
