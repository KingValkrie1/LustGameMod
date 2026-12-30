"use server";
import { redirect } from "next/navigation";
import { createSupabaseServerClient, getCurrentProfile } from "@/lib/supabase/server";
import { safeExternalUrl } from "@/lib/safe-url";

/** Invoked only by an explicit form submission on the game detail page. */
export async function downloadGameAction(formData: FormData): Promise<void> {
  const rawSlug=formData.get("slug");
  if(typeof rawSlug!=="string"||!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(rawSlug)||rawSlug.length>120) redirect("/games");
  const path=`/games/${encodeURIComponent(rawSlug)}`;
  const client=await createSupabaseServerClient();
  if(!client) redirect(`${path}?download=unavailable`);
  const {data,error}=await client.from("games").select("id,download_url,supports_personal_license,supports_universal_license").eq("slug",rawSlug).eq("status","published").maybeSingle();
  const destination=!error&&data?safeExternalUrl(data.download_url):null;
  if(!data||!destination) redirect(`${path}?download=unavailable`);
  const profile=await getCurrentProfile();
  if(!profile||profile.status!=="active") redirect(`${path}?download=login`);
  if(data.supports_personal_license||data.supports_universal_license){const {data:hasLicense}=await client.rpc("has_active_game_license",{target_game_id:data.id});if(!hasLicense)redirect(`${path}?download=license`);}
  const {error:insertError}=await client.from("downloads").insert({user_id:profile.id,game_id:data.id});
  if(insertError) redirect(`${path}?download=error`);
  redirect(destination);
}
