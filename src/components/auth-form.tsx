"use client";

import Link from "next/link";
import { useActionState } from "react";
import { loginAction, signupAction, type AuthState } from "@/app/(auth)/auth-actions";

export function AuthForm({ mode, next = "/" }: { mode: "login" | "signup"; next?: string }) {
  const action = mode === "login" ? loginAction : signupAction;
  const [state, formAction, pending] = useActionState(action, {} as AuthState);
  return <main className="auth-page"><section className="auth-card" aria-labelledby="auth-title">
    <p className="eyebrow">DARKSIDE ACCOUNT</p><h1 id="auth-title">{mode === "login" ? "Welcome back" : "Join the community"}</h1>
    {state.message ? <p role="status" className="form-message">{state.message}</p> : <form action={formAction} noValidate>
      <input type="hidden" name="next" value={next} />
      {mode === "signup" && <label>Username<input name="username" autoComplete="username" minLength={3} maxLength={24} required aria-describedby={state.fieldErrors?.username ? "username-error" : undefined} />{state.fieldErrors?.username && <span id="username-error" className="field-error">{state.fieldErrors.username[0]}</span>}</label>}
      <label>Email<input name="email" type="email" autoComplete="email" required aria-describedby={state.fieldErrors?.email ? "email-error" : undefined} />{state.fieldErrors?.email && <span id="email-error" className="field-error">{state.fieldErrors.email[0]}</span>}</label>
      <label>Password<input name="password" type="password" autoComplete={mode === "login" ? "current-password" : "new-password"} minLength={8} required aria-describedby={state.fieldErrors?.password ? "password-error" : undefined} />{state.fieldErrors?.password && <span id="password-error" className="field-error">{state.fieldErrors.password[0]}</span>}</label>
      {state.error && <p role="alert" className="field-error">{state.error}</p>}
      <button className="join-button auth-submit" type="submit" disabled={pending}>{pending ? "Please wait…" : mode === "login" ? "Sign in" : "Create account"}</button>
    </form>}
    <p className="auth-switch">{mode === "login" ? <>New here? <Link href="/signup">Create an account</Link></> : <>Already a member? <Link href="/login">Sign in</Link></>}</p>
  </section></main>;
}
