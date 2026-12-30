"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { profileSchema } from "./schema";
import { validateHttpUrl } from "@/lib/supabase/validation";
import { createSupabaseServerClient, getCurrentProfile } from "@/lib/supabase/server";

export type ProfileActionState = { error?: string; fieldErrors?: Record<string, string[]>; success?: string };

export async function updateProfileAction(_previous: ProfileActionState, formData: FormData): Promise<ProfileActionState> {
  const profile = await getCurrentProfile();
  if (!profile) redirect("/login?next=%2Fsettings");
  const parsed = profileSchema.safeParse({
    username: String(formData.get("username") ?? ""),
    avatarUrl: String(formData.get("avatarUrl") ?? ""),
    bio: String(formData.get("bio") ?? ""),
  });
  if (!parsed.success) return { fieldErrors: parsed.error.flatten().fieldErrors };
  let avatarUrl: string | null = null;
  if (parsed.data.avatarUrl) {
    try { avatarUrl = validateHttpUrl(parsed.data.avatarUrl); }
    catch (error) { return { fieldErrors: { avatarUrl: [error instanceof Error ? error.message : "Enter a valid HTTP or HTTPS URL."] } }; }
  }
  const supabase = await createSupabaseServerClient();
  if (!supabase) return { error: "Profile updates are unavailable right now." };
  const { error } = await supabase.from("profiles").update({
    username: parsed.data.username,
    avatar_url: avatarUrl,
    bio: parsed.data.bio || null,
  }).eq("id", profile.id);
  if (error?.code === "23505") return { fieldErrors: { username: ["That username is already taken."] } };
  if (error) return { error: "Your profile could not be saved. Please try again." };
  revalidatePath("/settings");
  revalidatePath(`/profile/${parsed.data.username}`);
  return { success: "Profile saved." };
}
