-- Blocks + soft-delete marker for account deletion (idempotent-ish for D1 remote).
-- Run: npx wrangler d1 execute game-match-db --remote --file=./migrations/004_blocks_account.sql
--
-- Account delete policy (app DELETE /auth/account):
--   users: anonymize PII, set deleted_at, zero points / clear premium
--   listings: close host's open/in_game rows (keep row + FK)
--   memberships / ratings / reports / purchases / point_ledger: keep for audit (user id stays, display is anonymized)
--   blocks: delete rows involving the user

ALTER TABLE users ADD COLUMN deleted_at TEXT;

CREATE TABLE IF NOT EXISTS blocks (
  blocker_id TEXT NOT NULL,
  blocked_id TEXT NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (blocker_id, blocked_id),
  FOREIGN KEY (blocker_id) REFERENCES users(id),
  FOREIGN KEY (blocked_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_blocks_blocker ON blocks(blocker_id);
CREATE INDEX IF NOT EXISTS idx_blocks_blocked ON blocks(blocked_id);
