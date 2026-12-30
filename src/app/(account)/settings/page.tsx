import Link from "next/link";
import { redirect } from "next/navigation";
import { ProfileForm } from "@/components/profile-form";
import { logoutAction } from "@/app/(auth)/auth-actions";
import { getCurrentProfile } from "@/lib/supabase/server";

export default async function SettingsPage() {
  const profile = await getCurrentProfile();
  if (!profile || profile.status !== "active") redirect("/login?next=%2Fsettings");
  return <main className="account-page"><header className="account-heading"><p className="eyebrow">YOUR ACCOUNT</p><h1>Profile settings</h1><p>Manage how people see you on Dark Side.</p></header>
    <section className="auth-card settings-card"><ProfileForm profile={{ username: profile.username, avatar_url: profile.avatar_url, bio: profile.bio }} /><p className="profile-link"><Link href={`/profile/${encodeURIComponent(profile.username)}`}>View your public profile ↗</Link></p><form action={logoutAction}><button className="text-button">Sign out</button></form></section>
  </main>;
}
