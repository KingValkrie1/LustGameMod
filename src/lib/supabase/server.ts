import "server-only";

import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import type { Database } from "../database.types";
import { getSupabasePublicEnv } from "./env";

export type Profile = Database["public"]["Tables"]["profiles"]["Row"];

/** Request-scoped client using only the public anon key and the request session. */
export async function createSupabaseServerClient(): Promise<ReturnType<typeof createServerClient<Database>> | null> {
  const env = getSupabasePublicEnv();
  if (!env) return null;
  const cookieStore = await cookies();
  return createServerClient<Database>(env.url, env.anonKey, {
    cookies: {
      getAll: () => cookieStore.getAll(),
      setAll: (values: { name: string; value: string; options: Record<string, unknown> }[]) => {
        try {
          values.forEach(({ name, value, options }) => cookieStore.set(name, value, options));
        } catch {
          // Server components cannot write cookies; middleware/actions can refresh them.
        }
      },
    },
  });
}

export async function getCurrentProfile(): Promise<Profile | null> {
  const supabase = await createSupabaseServerClient();
  if (!supabase) return null;
  const { data: { user }, error } = await supabase.auth.getUser();
  if (error || !user) return null;
  const { data } = await supabase.from("profiles").select("*").eq("id", user.id).maybeSingle();
  return data;
}

export async function requireAdmin(): Promise<Profile> {
  const profile = await getCurrentProfile();
  if (!profile || profile.status !== "active" || !["moderator", "admin", "super_admin"].includes(profile.role)) redirect("/login?next=%2Fadmin");
  const supabase = await createSupabaseServerClient();
  const { error } = await supabase!.rpc("touch_admin_session");
  if (error) redirect(`/admin-verify?next=${encodeURIComponent("/admin")}`);
  return profile;
}

export async function requireAdminPermission(permission: string): Promise<Profile> {
  const profile = await requireAdmin();
  const supabase = await createSupabaseServerClient();
  const { data, error } = await supabase!.rpc("has_admin_permission", { permission_code: permission });
  if (error || !data) { await supabase!.rpc("record_auth_security_event", { event_name: "unauthorized_access" }); redirect("/admin?error=Permission%20denied"); }
  return profile;
}
