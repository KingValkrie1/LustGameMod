import Link from "next/link";
import { Plus, Settings2 } from "lucide-react";
import { adminList } from "@/features/admin/queries";
import { ContentForm } from "@/components/admin/content-form";
import { AdminTable } from "@/components/admin/admin-table";
import { deleteContent } from "@/features/admin/actions";
import { ConfirmDelete } from "@/components/admin/confirm-delete";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export default async function GamesAdmin() {
  const [rows, db] = await Promise.all([adminList("games"), createSupabaseServerClient()]);
  const [{ data: categories }, { data: canManage }] = db
    ? await Promise.all([
      db.from("categories").select("id,name").eq("is_active", true).limit(100),
      db.rpc("has_admin_permission", { permission_code: "content.manage" }),
    ])
    : [{ data: [] }, { data: false }];

  return (
    <main className="mx-auto max-w-[1500px] px-3 py-6 sm:px-5 sm:py-8">
      <header className="mb-6 flex flex-wrap items-end justify-between gap-3">
        <div>
          <p className="text-[11px] font-semibold uppercase tracking-[.2em] text-pink-300">Content library</p>
          <h1 className="mt-2 text-3xl font-semibold tracking-tight">Games</h1>
          <p className="mt-2 text-sm text-white/50">Manage game pages, compatibility, and download details.</p>
        </div>
        <span className="rounded-full border border-white/10 px-3 py-1.5 text-xs text-white/55">{rows.length.toLocaleString()} shown</span>
      </header>

      {canManage && (
        <details className="admin-glass group rounded-2xl p-4 sm:p-5" open>
          <summary className="flex min-h-11 cursor-pointer list-none items-center gap-3 [&::-webkit-details-marker]:hidden">
            <span className="grid h-9 w-9 place-items-center rounded-xl border border-pink-300/10 bg-pink-300/[.06] text-pink-200"><Plus aria-hidden="true" size={17} /></span>
            <span className="flex-1"><span className="block text-sm font-semibold">Add a game</span><span className="mt-0.5 block text-xs text-white/40">Set game links, compatibility, metadata, and screenshots.</span></span>
            <Settings2 aria-hidden="true" size={16} className="text-white/45 transition-transform group-open:rotate-45" />
          </summary>
          <div className="mt-4 border-t border-white/[.08] pt-4"><ContentForm kind="game" categories={categories ?? []} /></div>
        </details>
      )}
      {!canManage && <p className="admin-glass mt-4 rounded-xl px-4 py-3 text-sm text-white/55">Read-only access. A content manager can add or edit games.</p>}

      <section className="mt-7" aria-labelledby="game-list-heading">
        <div className="mb-3 flex items-end justify-between gap-3">
          <div><h2 id="game-list-heading" className="text-lg font-semibold">Game library</h2><p className="mt-1 text-xs text-white/40">Open a game to edit the full game page.</p></div>
        </div>

        <div className="grid gap-3 md:hidden">
          {rows.map((game: any) => (
            <article key={game.id} className="admin-glass rounded-2xl p-4">
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0"><h3 className="truncate font-semibold">{game.title}</h3><p className="mt-1 break-all font-mono text-[11px] text-white/40">{game.slug}</p></div>
                <span className="shrink-0 rounded-full border border-white/10 px-2.5 py-1 text-[11px] capitalize text-white/60">{game.status}</span>
              </div>
              <dl className="mt-4 grid grid-cols-2 gap-3 border-t border-white/[.07] pt-3 text-xs">
                <div><dt className="text-white/35">Version</dt><dd className="mt-1 text-white/70">{game.version || "—"}</dd></div>
                <div><dt className="text-white/35">Platform</dt><dd className="mt-1 text-white/70">{game.platform || "—"}</dd></div>
              </dl>
              {canManage && <div className="mt-4 flex items-center gap-4 border-t border-white/[.07] pt-3"><Link href={`/admin/games/${game.id}`} className="inline-flex min-h-10 items-center rounded-lg bg-pink-400 px-4 text-sm font-semibold text-black">Edit game</Link><ConfirmDelete action={deleteContent} id={game.id} kind="game" /></div>}
            </article>
          ))}
          {!rows.length && <p className="admin-glass rounded-2xl px-4 py-7 text-center text-sm text-white/45">No games yet.</p>}
        </div>

        <div className="hidden md:block">
          <AdminTable><thead><tr>{["Title", "Slug", "Version", "Status", "Actions"].map((label) => <th key={label} className="p-3">{label}</th>)}</tr></thead><tbody>
            {rows.map((game: any) => <tr key={game.id} className="border-t border-white/10"><td className="p-3 font-medium">{game.title}</td><td className="p-3 font-mono text-xs text-white/50">{game.slug}</td><td className="p-3">{game.version || "—"}</td><td className="p-3 capitalize">{game.status}</td><td className="p-3"><div className="flex items-center gap-4"><Link href={`/admin/games/${game.id}`} className="text-sm font-medium text-pink-300 hover:text-pink-200">Edit game</Link>{canManage && <ConfirmDelete action={deleteContent} id={game.id} kind="game" />}</div></td></tr>)}
            {!rows.length && <tr><td colSpan={5} className="p-6 text-center text-white/45">No games yet.</td></tr>}
          </tbody></AdminTable>
        </div>
      </section>
    </main>
  );
}
