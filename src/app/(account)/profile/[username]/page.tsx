import Image from "next/image";
import { notFound } from "next/navigation";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export default async function PublicProfilePage({ params }: { params: Promise<{ username: string }> }) {
  const { username } = await params;
  const supabase = await createSupabaseServerClient();
  if (!supabase) notFound();
  const { data: profiles } = await supabase.rpc("get_public_profile", { profile_username: username });
  const profile = profiles?.[0];
  if (!profile) notFound();
  return <main className="account-page public-profile">
    <section className="profile-hero">{profile.avatar_url ? <Image className="profile-avatar" src={profile.avatar_url} alt="" width={88} height={88} unoptimized /> : <div className="profile-avatar profile-avatar-empty" aria-hidden="true">{profile.username.slice(0, 1).toUpperCase()}</div>}
      <div><p className="eyebrow">MEMBER PROFILE</p><h1>@{profile.username}</h1><p className="profile-bio">{profile.bio || "No bio yet."}</p><p className="form-hint">Member since {new Intl.DateTimeFormat("en", { month: "long", year: "numeric" }).format(new Date(profile.created_at))}</p></div>
    </section>
  </main>;
}
