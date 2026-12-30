import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, Gamepad2 } from "lucide-react";
import { ContentForm } from "@/components/admin/content-form";
import { adminGameDetail } from "@/features/admin/queries";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export default async function EditGamePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const [game, db] = await Promise.all([adminGameDetail(id), createSupabaseServerClient()]);
  if (!game || !db) notFound();
  const { data: categories } = await db.from("categories").select("id,name").eq("is_active", true).limit(100);

  return (
    <main className="mx-auto max-w-[1100px] px-3 py-6 sm:px-5 sm:py-8">
      <Link href="/admin/games" className="inline-flex min-h-10 items-center gap-2 rounded-lg pr-2 text-sm text-white/55 hover:text-white"><ArrowLeft aria-hidden="true" size={16} />Back to games</Link>
      <header className="mb-5 mt-5 flex items-start gap-3">
        <span className="grid h-11 w-11 shrink-0 place-items-center rounded-xl border border-pink-300/10 bg-pink-300/[.06] text-pink-200"><Gamepad2 aria-hidden="true" size={20} /></span>
        <div className="min-w-0"><p className="text-[11px] font-semibold uppercase tracking-[.19em] text-pink-300">Game editor</p><h1 className="mt-1 break-words text-2xl font-semibold tracking-tight sm:text-3xl">Edit {game.title}</h1><p className="mt-1 break-all font-mono text-xs text-white/40">/{game.slug}</p></div>
      </header>

      <section className="admin-glass rounded-2xl p-3 sm:p-5">
        <div className="mb-4 border-b border-white/[.08] pb-4"><h2 className="font-semibold">Game page details</h2><p className="mt-1 text-xs leading-5 text-white/45">Update the game page, artwork, links, license compatibility, screenshots, and metadata.</p></div>
        <ContentForm kind="game" categories={categories ?? []} item={game} />
      </section>
    </main>
  );
}
