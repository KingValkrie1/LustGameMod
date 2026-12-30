"use server";

import { redirect } from "next/navigation";
import { headers } from "next/headers";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { credentialsSchema, signupSchema } from "@/features/profiles/schema";

export type AuthState = { error?: string; fieldErrors?: Record<string, string[]>; message?: string };
const value = (formData: FormData, key: string) => String(formData.get(key) ?? "");
const safeDestination = (formData: FormData) => {
  const next = value(formData, "next");
  return next.startsWith("/") && !next.startsWith("//") ? next : "/";
};

export async function loginAction(_previous: AuthState, formData: FormData): Promise<AuthState> {
  const parsed = credentialsSchema.safeParse({ email: value(formData, "email"), password: value(formData, "password") });
  if (!parsed.success) return { fieldErrors: parsed.error.flatten().fieldErrors };
  const supabase = await createSupabaseServerClient();
  if (!supabase) return { error: "Sign-in is unavailable right now." };
  const requestHeaders = await headers();
  const clientIp = (requestHeaders.get("x-real-ip") || requestHeaders.get("x-forwarded-for")?.split(",").at(-1) || "unknown").slice(0, 128);
  const { data: allowed, error: limitError } = await supabase.rpc("check_login_rate_limit", { identifier: parsed.data.email, client_ip: clientIp });
  if (limitError || !allowed) {
    await supabase.rpc("record_auth_security_event", { event_name: "rate_limited", identifier: parsed.data.email, client_ip: clientIp });
    return { error: "Too many sign-in attempts. Please wait and try again." };
  }
  const { error } = await supabase.auth.signInWithPassword(parsed.data);
  if (error) {
    await supabase.rpc("record_auth_security_event", { event_name: "login_failed", identifier: parsed.data.email, client_ip: clientIp });
    return { error: "Email or password is incorrect." };
  }
  await supabase.rpc("record_auth_security_event", { event_name: "login_success", identifier: parsed.data.email, client_ip: clientIp });
  redirect(safeDestination(formData));
}

export async function signupAction(_previous: AuthState, formData: FormData): Promise<AuthState> {
  const parsed = signupSchema.safeParse({ email: value(formData, "email"), password: value(formData, "password"), username: value(formData, "username") });
  if (!parsed.success) return { fieldErrors: parsed.error.flatten().fieldErrors };
  const supabase = await createSupabaseServerClient();
  if (!supabase) return { error: "Sign-up is unavailable right now." };
  const { data: registrationEnabled, error: settingError } = await supabase.rpc("public_registration_enabled");
  if (settingError || !registrationEnabled) return { error: "New account registration is currently disabled." };
  const siteUrl = process.env.NEXT_PUBLIC_SITE_URL;
  if (!siteUrl) return { error: "Sign-up is unavailable until the site URL is configured." };
  let origin: URL;
  try {
    origin = new URL(siteUrl);
    if (!new Set(["http:", "https:"]).has(origin.protocol) || origin.username || origin.password) throw new Error("Invalid site URL");
  } catch {
    return { error: "Sign-up is unavailable because the configured site URL is invalid." };
  }
  const { data, error } = await supabase.auth.signUp({
    email: parsed.data.email,
    password: parsed.data.password,
    options: { data: { username: parsed.data.username }, emailRedirectTo: new URL("/auth/callback?next=%2F", origin).toString() },
  });
  if (error) return { error: error.message };
  if (!data.session) return { message: "Check your email to confirm your account. Your profile is ready once you confirm." };
  redirect("/");
}

export async function logoutAction() {
  const supabase = await createSupabaseServerClient();
  await supabase?.auth.signOut();
  redirect("/");
}
