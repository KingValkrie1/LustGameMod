"use client";

import { createBrowserClient } from "@supabase/ssr";
import type { Database } from "../database.types";
import { getSupabasePublicEnv } from "./env";

/** Browser session client; no server-only credentials are read in this module. */
export function createSupabaseBrowserClient(): ReturnType<typeof createBrowserClient<Database>> | null {
  const env = getSupabasePublicEnv();
  return env ? createBrowserClient<Database>(env.url, env.anonKey) : null;
}
