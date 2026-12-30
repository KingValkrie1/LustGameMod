"use client";
import { useState } from "react";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";

export function AdminMfa({ destination }: { destination: string }) {
  const [code, setCode] = useState(""); const [recovery, setRecovery] = useState(false); const [codes, setCodes] = useState<string[]>([]); const [qr, setQr] = useState(""); const [factor, setFactor] = useState(""); const [error, setError] = useState(""); const [busy, setBusy] = useState(false);
  async function verify(e: React.FormEvent) {
    e.preventDefault(); setBusy(true); setError(""); const db = createSupabaseBrowserClient(); if (!db) { setError("Authentication is unavailable."); setBusy(false); return; }
    try {
      if (recovery) { const { data, error: err } = await db.rpc("consume_admin_recovery_code", { recovery_code: code }); if (err || !data) throw new Error("Recovery code is invalid or already used."); }
      else {
        const { data: factors, error: listError } = await db.auth.mfa.listFactors(); if (listError) throw listError;
        let totp = factors.totp.find((f) => f.status === "verified");
        if (!totp) { const { data: enrolled, error: enrollError } = await db.auth.mfa.enroll({ factorType: "totp", friendlyName: "LustGameMod Admin" }); if (enrollError) throw enrollError; setFactor(enrolled.id); setQr(enrolled.totp.qr_code); setError("Scan the QR code with an authenticator app, then enter its 6-digit code."); setBusy(false); return; }
        const { data: challenge, error: challengeError } = await db.auth.mfa.challenge({ factorId: totp.id }); if (challengeError) throw challengeError;
        const { error: verifyError } = await db.auth.mfa.verify({ factorId: totp.id, challengeId: challenge.id, code }); if (verifyError) throw verifyError;
      }
      window.location.assign(destination);
    } catch (err) { setError(err instanceof Error ? err.message : "Verification failed."); } finally { setBusy(false); }
  }
  async function finishEnrollment(e: React.FormEvent) { e.preventDefault(); setBusy(true); setError(""); const db=createSupabaseBrowserClient(); try { if(!db||!factor) throw new Error("MFA setup expired."); const {data:challenge,error:ce}=await db.auth.mfa.challenge({factorId:factor}); if(ce)throw ce; const {error:ve}=await db.auth.mfa.verify({factorId:factor,challengeId:challenge.id,code}); if(ve)throw ve; const {data:generated,error:ge}=await db.rpc("generate_admin_recovery_codes"); if(ge)throw ge; setCodes(generated??[]); } catch(err){setError(err instanceof Error?err.message:"Could not enable MFA.");} finally{setBusy(false);} }
  return <section className="admin-glass w-full rounded-3xl p-7 sm:p-9"><p className="text-xs font-semibold uppercase tracking-[.22em] text-pink-300">Account security</p><h1 className="mt-3 text-2xl font-semibold">Verify administrator access</h1><p className="mt-2 text-sm text-white/60">Use an authenticator code or a one-time recovery code.</p>{qr&&!codes.length&&<div className="mt-5 rounded-xl bg-white p-3 text-center"><img className="mx-auto max-h-48" src={qr} alt="Authenticator setup QR code"/><p className="mt-2 text-xs text-black">Scan with your authenticator app.</p></div>}{codes.length>0?<><p className="mt-5 text-sm text-white/70">Save these recovery codes now. Each code works once.</p><pre className="mt-3 whitespace-pre-wrap rounded-xl bg-black/40 p-4 text-sm text-pink-100">{codes.join("\n")}</pre><button onClick={()=>window.location.assign(destination)} className="mt-5 rounded-xl bg-pink-500 px-5 py-3 font-semibold text-black">Continue</button></>:<form onSubmit={qr?finishEnrollment:verify} className="mt-6 grid gap-3"><label className="text-sm text-white/70" htmlFor="mfa-code">{recovery?"Recovery code":"Authenticator code"}</label><input id="mfa-code" value={code} onChange={e=>setCode(e.target.value)} autoComplete="one-time-code" inputMode="text" className="rounded-xl border border-white/15 bg-black/30 px-4 py-3 text-lg tracking-widest" required/><button disabled={busy} className="rounded-xl bg-pink-500 px-5 py-3 font-semibold text-black disabled:opacity-50">{busy?"Verifying…":qr?"Enable MFA":"Verify and continue"}</button><button type="button" onClick={()=>setRecovery(!recovery)} className="text-sm text-white/60 hover:text-white">Use {recovery?"authenticator":"recovery"} code</button>{error&&<p role="alert" className="text-sm text-rose-300">{error}</p>}</form>}</section>;
}
