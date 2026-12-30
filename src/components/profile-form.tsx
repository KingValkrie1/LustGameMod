"use client";

import { useActionState } from "react";
import { updateProfileAction, type ProfileActionState } from "@/features/profiles/actions";

type EditableProfile = { username: string; avatar_url: string | null; bio: string | null };

export function ProfileForm({ profile }: { profile: EditableProfile }) {
  const [state, formAction, pending] = useActionState(updateProfileAction, {} as ProfileActionState);
  return <form action={formAction} className="profile-form" noValidate>
    <label>Username<input name="username" defaultValue={profile.username} minLength={3} maxLength={24} required aria-describedby={state.fieldErrors?.username ? "profile-username-error" : undefined} />{state.fieldErrors?.username && <span id="profile-username-error" className="field-error">{state.fieldErrors.username[0]}</span>}</label>
    <label>Avatar URL<input name="avatarUrl" type="url" defaultValue={profile.avatar_url ?? ""} placeholder="https://…" aria-describedby={state.fieldErrors?.avatarUrl ? "avatar-error" : "avatar-hint"} />{state.fieldErrors?.avatarUrl ? <span id="avatar-error" className="field-error">{state.fieldErrors.avatarUrl[0]}</span> : <span id="avatar-hint" className="form-hint">Use an HTTP or HTTPS image URL.</span>}</label>
    <label>Bio<textarea name="bio" defaultValue={profile.bio ?? ""} maxLength={280} rows={4} aria-describedby="bio-hint" /><span id="bio-hint" className="form-hint">Up to 280 characters.</span></label>
    {state.error && <p role="alert" className="field-error">{state.error}</p>}{state.success && <p role="status" className="form-message">{state.success}</p>}
    <button className="join-button auth-submit" disabled={pending}>{pending ? "Saving…" : "Save profile"}</button>
  </form>;
}
