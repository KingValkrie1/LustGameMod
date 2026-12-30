export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[];

type Relationship<Name extends string, Columns extends string[], Relation extends string, Referenced extends string[]> = {
  foreignKeyName: Name;
  columns: Columns;
  isOneToOne: false;
  referencedRelation: Relation;
  referencedColumns: Referenced;
};
type Table<Row, Required extends keyof Row, Defaulted extends keyof Row = never, Relations extends Relationship<string, string[], string, string[]>[] = []> = {
  Row: Row;
  Insert: Pick<Row, Required> & Partial<Omit<Row, Required>>;
  Update: Partial<Row>;
  Relationships: Relations;
};
type Timestamps = { created_at: string; updated_at: string };
type ActivityTimestamp = { created_at: string };
type ContentStatus = "draft" | "published" | "hidden";
type ProfileRole = "user" | "moderator" | "admin" | "super_admin";
type ProfileStatus = "active" | "suspended" | "banned";
type VideoFK = Relationship<"videos_author_id_fkey", ["author_id"], "profiles", ["id"]> | Relationship<"videos_category_id_fkey", ["category_id"], "categories", ["id"]>;
type GameFK = Relationship<"games_author_id_fkey", ["author_id"], "profiles", ["id"]> | Relationship<"games_category_id_fkey", ["category_id"], "categories", ["id"]>;

export type Database = {
  public: {
    Tables: {
      profiles: Table<{ id: string; username: string; display_name: string | null; avatar_url: string | null; bio: string | null; role: ProfileRole; status: ProfileStatus; created_at: string; updated_at: string }, "id" | "username", "role" | "status" | "created_at" | "updated_at">;
      categories: Table<{ id: string; name: string; slug: string; kind: "video" | "game" | "both"; is_active: boolean; created_at: string; updated_at: string }, "name" | "slug", "id" | "kind" | "is_active" | "created_at" | "updated_at">;
      videos: Table<{ id: string; author_id: string; category_id: string | null; title: string; slug: string; description: string | null; video_url: string; thumbnail_url: string | null; duration_seconds: number | null; status: ContentStatus; published_at: string | null } & Timestamps, "author_id" | "title" | "slug" | "video_url", "id" | "category_id" | "description" | "thumbnail_url" | "duration_seconds" | "status" | "published_at" | "created_at" | "updated_at", [VideoFK]>;
      games: Table<{ id: string; author_id: string; category_id: string | null; title: string; slug: string; description: string | null; game_url: string; download_url: string | null; thumbnail_url: string | null; screenshots: string[]; version: string | null; file_size: string | null; developer: string | null; publisher: string | null; release_date: string | null; status: ContentStatus; published_at: string | null; genre: string | null; platform: string | null; platforms: string[] } & Timestamps, "author_id" | "title" | "slug" | "game_url", "id" | "category_id" | "description" | "download_url" | "thumbnail_url" | "screenshots" | "version" | "file_size" | "developer" | "publisher" | "release_date" | "status" | "published_at" | "genre" | "platform" | "platforms" | "created_at" | "updated_at", [GameFK]>;
      video_likes: Table<{ id: string; user_id: string; video_id: string } & ActivityTimestamp, "user_id" | "video_id", "id" | "created_at", [Relationship<"video_likes_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"video_likes_video_id_fkey", ["video_id"], "videos", ["id"]>]>;
      video_comments: Table<{ id: string; user_id: string; video_id: string; body: string } & Timestamps, "user_id" | "video_id" | "body", "id" | "created_at" | "updated_at", [Relationship<"video_comments_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"video_comments_video_id_fkey", ["video_id"], "videos", ["id"]>]>;
      comment_likes: Table<{ id: string; user_id: string; comment_id: string } & ActivityTimestamp, "user_id" | "comment_id", "id" | "created_at", [Relationship<"comment_likes_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"comment_likes_comment_id_fkey", ["comment_id"], "video_comments", ["id"]>]>;
      comment_replies: Table<{ id: string; user_id: string; comment_id: string; body: string } & Timestamps, "user_id" | "comment_id" | "body", "id" | "created_at" | "updated_at", [Relationship<"comment_replies_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"comment_replies_comment_id_fkey", ["comment_id"], "video_comments", ["id"]>]>;
      bookmarks: Table<{ id: string; user_id: string; video_id: string } & ActivityTimestamp, "user_id" | "video_id", "id" | "created_at", [Relationship<"bookmarks_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"bookmarks_video_id_fkey", ["video_id"], "videos", ["id"]>]>;
      watch_history: Table<{ id: string; user_id: string; video_id: string; watched_at: string; progress_seconds: number }, "user_id" | "video_id", "id" | "watched_at" | "progress_seconds", [Relationship<"watch_history_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"watch_history_video_id_fkey", ["video_id"], "videos", ["id"]>]>;
      downloads: Table<{ id: string; user_id: string; game_id: string } & ActivityTimestamp, "user_id" | "game_id", "id" | "created_at", [Relationship<"downloads_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"downloads_game_id_fkey", ["game_id"], "games", ["id"]>]>;
      video_views: Table<{ id: string; user_id: string | null; video_id: string; viewed_at: string }, "video_id", "id" | "user_id" | "viewed_at", [Relationship<"video_views_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"video_views_video_id_fkey", ["video_id"], "videos", ["id"]>]>;
      game_views: Table<{ id: string; user_id: string | null; game_id: string; viewed_at: string }, "game_id", "id" | "user_id" | "viewed_at", [Relationship<"game_views_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"game_views_game_id_fkey", ["game_id"], "games", ["id"]>] >;
      notifications: Table<{ id: string; user_id: string; actor_id: string | null; kind: string; entity_id: string | null; read_at: string | null; created_at: string }, "user_id" | "kind", "id" | "actor_id" | "entity_id" | "read_at" | "created_at", [Relationship<"notifications_user_id_fkey", ["user_id"], "profiles", ["id"]> | Relationship<"notifications_actor_id_fkey", ["actor_id"], "profiles", ["id"]>]>;
      reports: Table<{ id: string; reporter_id: string; video_id: string | null; comment_id: string | null; reason: string; details: string | null; status: "open" | "reviewed" | "dismissed" } & Timestamps, "reporter_id" | "reason", "id" | "video_id" | "comment_id" | "details" | "status" | "created_at" | "updated_at", [Relationship<"reports_reporter_id_fkey", ["reporter_id"], "profiles", ["id"]> | Relationship<"reports_video_id_fkey", ["video_id"], "videos", ["id"]> | Relationship<"reports_comment_id_fkey", ["comment_id"], "video_comments", ["id"]>]>;
    };
    Views: Record<string, never>;
    Functions: {
      get_public_profile: { Args: { profile_username: string }; Returns: { id: string; username: string; avatar_url: string | null; bio: string | null; created_at: string }[] };
      get_video_card_metrics: { Args: { video_ids: string[] }; Returns: { video_id: string; views: number }[] };
      get_video_activity_metrics: { Args: { target_video_id: string }; Returns: { likes: number }[] };
      get_comment_like_metrics: { Args: { target_comment_ids: string[] }; Returns: { comment_id: string; likes: number; liked_by_viewer: boolean }[] };
      search_categories: { Args: { search_term: string; result_limit?: number; result_offset?: number }; Returns: { id: string; name: string; slug: string }[] };
      search_discovery: { Args: { search_term: string; result_limit?: number; result_offset?: number; content_kind?: string }; Returns: { kind: string; id: string; slug: string; title: string; image_url: string | null; category: string | null; genre: string | null; platform: string | null; duration_seconds: number | null; published_at: string | null; match_rank: number }[] };
      get_discovery_ranking: { Args: { content_kind: string; ranking_metric: string; ranking_period: string; result_limit?: number }; Returns: { kind: string; id: string; slug: string; title: string; published_at: string | null; image_url: string | null; category: string | null; genre: string | null; platform: string | null; views: number; likes: number; comments: number; downloads: number; activity: number; trending_score: number }[] };
      get_game_download_count: { Args: { target_game_id: string }; Returns: number };
      get_user_discovery_interests: { Args: Record<string, never>; Returns: string[] };
      admin_set_profile_access: { Args: { target_user_id: string; new_role: ProfileRole; new_status: ProfileStatus }; Returns: undefined };
      touch_admin_session: { Args: Record<string, never>; Returns: undefined };
      has_admin_permission: { Args: { permission_code: string }; Returns: boolean };
      check_login_rate_limit: { Args: { identifier: string; client_ip: string }; Returns: boolean };
      record_auth_security_event: { Args: { event_name: string; identifier?: string | null; client_ip?: string | null }; Returns: undefined };
      consume_admin_recovery_code: { Args: { recovery_code: string }; Returns: boolean };
      generate_admin_recovery_codes: { Args: Record<string, never>; Returns: string[] };
      revoke_admin_session: { Args: { target_session_id: string }; Returns: undefined };
      admin_overview_stats: { Args: Record<string, never>; Returns: { total_users: number; active_users: number; suspended_users: number; banned_users: number; total_videos: number; total_games: number; total_licenses: number; active_licenses: number; revoked_licenses: number; personal_licenses: number; universal_licenses: number; administrator_count: number }[] };
      admin_list_user_licenses: { Args: { target_user_id: string }; Returns: { id: string; license_type: string; status: string; key_prefix: string; key_suffix: string; game_title: string | null; created_at: string; revoked_at: string | null; use_count: number; last_used_at: string | null }[] };
      admin_list_user_activity: { Args: { target_user_id: string }; Returns: { activity_type: string; summary: string; created_at: string; target_id: string }[] };
      is_http_url: { Args: { value: string }; Returns: boolean };
    };
    Enums: Record<string, never>;
    CompositeTypes: Record<string, never>;
  };
};
