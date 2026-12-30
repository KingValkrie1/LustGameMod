import { redirect } from "next/navigation";
import { AuthForm } from "@/components/auth-form";
import { getCurrentProfile } from "@/lib/supabase/server";

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ next?: string }> }) {
  if (await getCurrentProfile()) redirect("/");
  const { next } = await searchParams;
  return <AuthForm mode="login" next={next} />;
}
