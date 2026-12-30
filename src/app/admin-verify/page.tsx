import { getCurrentProfile } from "@/lib/supabase/server";
import { redirect } from "next/navigation";
import { AdminMfa } from "@/components/admin/admin-mfa";

export default async function AdminVerifyPage({ searchParams }: { searchParams: Promise<{ next?: string }> }) {
  const profile = await getCurrentProfile();
  if (!profile || profile.status !== "active" || !["moderator", "admin", "super_admin"].includes(profile.role)) redirect("/login?next=%2Fadmin");
  const { next } = await searchParams;
  const destination = next?.startsWith("/") && !next.startsWith("//") ? next : "/admin";
  return <main className="mx-auto grid min-h-[75vh] max-w-xl place-items-center px-5"><AdminMfa destination={destination}/></main>;
}
