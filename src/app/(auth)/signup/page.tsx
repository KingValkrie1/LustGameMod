import { redirect } from "next/navigation";
import { AuthForm } from "@/components/auth-form";
import { getCurrentProfile } from "@/lib/supabase/server";

export default async function SignupPage() {
  if (await getCurrentProfile()) redirect("/");
  return <AuthForm mode="signup" />;
}
