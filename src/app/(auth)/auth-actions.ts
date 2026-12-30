"use server";

import { redirect } from "next/navigation";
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
  const { error } = await supabase.auth.signInWithPassword(parsed.data);
  if (error) return { error: "Email or password is incorrect." };
  redirect(safeDestination(formData));
}

export async function signupAction(_previous: AuthState, formData: FormData): Promise<AuthState> {
  const parsed = signupSchema.safeParse({ email: value(formData, "email"), password: value(formData, "password"), username: value(formData, "username") });
  if (!parsed.success) return { fieldErrors: parsed.error.flatten().fieldErrors };
  const supabase = await createSupabaseServerClient();
  if (!supabase) return { error: "Sign-up is unavailable right now." };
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
