export type ShowStatus = "draft" | "scheduled" | "live" | "unpublished";
export type Show = {
  id: string;
  title: string;
  slug: string;
  synopsis: string;
  language_tag: string;
  genres: string[];
  content_warnings: string[];
  age_rating: string;
  poster_url: string | null;
  banner_url: string | null;
  status: ShowStatus;
  release_at: string | null;
  default_free_count: number;
  featured_rank: number | null;
  trending_rank: number | null;
  created_at: string;
  updated_at: string;
};
export type Episode = {
  id: string;
  show_id: string;
  number: number;
  title: string | null;
  video_asset_id: string | null;
  video_upload_id: string | null;
  playback_id: string | null;
  thumbnail_url: string | null;
  duration_sec: number | null;
  is_locked: boolean;
  coin_price: number;
  status: "uploading" | "processing" | "ready" | "error";
  release_at: string | null;
  created_at: string;
};
export type HomeRow = { id: string; kind: "continue" | "featured" | "new" | "trending" | "genre"; title: string; genre: string | null; position: number; enabled: boolean };
export type Ticket = { id: number; user_id: string; message: string; contact: string | null; status: "open" | "answered" | "closed"; reply: string | null; created_at: string; updated_at: string };
export type Order = {
  id: string; ref: string; user_id: string; plan_code: string; days: number; amount_inr: number;
  status: "created" | "submitted" | "failed" | "cancelled" | "paid" | "revoked";
  app_reported: string | null; upi_txn_id: string | null; utr: string | null; admin_note: string | null;
  created_at: string; updated_at: string; paid_at: string | null;
};
export type ConfigRow = { key: string; value: unknown; description: string | null; updated_at: string };

export const AGE_RATINGS = ["U", "U/A 7+", "U/A 13+", "U/A 16+", "A"];
export const GENRES = ["Romance", "Revenge", "Family", "Thriller", "Mystery", "Comedy", "CEO", "Village", "Crime", "Fantasy", "Horror", "Drama"];
