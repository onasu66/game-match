export type UserRow = {
  id: string;
  email: string;
  password_hash: string;
  display_name: string;
  birth_date: string;
  favorite_games: string;
  created_at: string;
  premium_until?: string | null;
  stripe_customer_id?: string | null;
  points_balance?: number | null;
};

export type PointLedgerRow = {
  id: string;
  user_id: string;
  delta: number;
  balance_after: number;
  reason: string;
  ref_id: string | null;
  created_at: string;
};

export type PurchaseRow = {
  id: string;
  user_id: string;
  provider: string;
  provider_ref: string;
  product: string;
  amount_jpy: number | null;
  status: string;
  created_at: string;
};

/** Listing lifecycle: open (matching) → in_game (playing) → closed. */
export const LISTING_STATUSES = ["open", "in_game", "closed"] as const;
export type ListingStatus = (typeof LISTING_STATUSES)[number];

export function isListingStatus(value: string): value is ListingStatus {
  return (LISTING_STATUSES as readonly string[]).includes(value);
}

/** Statuses that still appear in the public list / allow join & call. */
export const ACTIVE_LISTING_STATUSES: readonly ListingStatus[] = [
  "open",
  "in_game",
];

export type ListingRow = {
  id: string;
  host_id: string;
  game: string;
  rank_note: string;
  slots: number;
  description: string;
  voice_optional: number;
  status: string;
  created_at: string;
};

export type MembershipRow = {
  listing_id: string;
  user_id: string;
  joined_at: string;
};

export type RatingRow = {
  id: string;
  listing_id: string;
  from_user_id: string;
  to_user_id: string;
  score: number;
  created_at: string;
};

export type ReportRow = {
  id: string;
  listing_id: string | null;
  reporter_id: string;
  reported_user_id: string;
  reason: string;
  comment: string;
  created_at: string;
};

export type LiveStreamRow = {
  id: string;
  host_id: string;
  title: string;
  status: string;
  created_at: string;
  ended_at: string | null;
};

/** Fixed report reasons (client + server share labels via API). */
export const REPORT_REASONS = [
  "harassment",
  "cheating",
  "spam",
  "inappropriate",
  "other",
] as const;

export type ReportReason = (typeof REPORT_REASONS)[number];

export function isValidReportReason(value: string): value is ReportReason {
  return (REPORT_REASONS as readonly string[]).includes(value);
}

export type DbExecResult = {
  success: boolean;
  meta?: { changes?: number; last_row_id?: number };
};

export interface MatchDb {
  first<T>(sql: string, ...params: unknown[]): Promise<T | null>;
  all<T>(sql: string, ...params: unknown[]): Promise<T[]>;
  run(sql: string, ...params: unknown[]): Promise<DbExecResult>;
}
