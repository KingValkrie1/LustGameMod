import Link from "next/link";
import { redirect } from "next/navigation";
import { VideoCard } from "@/components/video-card";
import { getSavedVideos } from "@/features/comments/queries";
import { getCurrentProfile } from "@/lib/supabase/server";
export default async function SavedPage(){const profile=await getCurrentProfile();if(!profile)redirect("/login?next=%2Fsaved");const result=await getSavedVideos();return <main className="account-page"><header className="account-heading"><p className="eyebrow">YOUR LIBRARY</p><h1>Saved videos</h1></header>{result.error?<p role="alert">{result.error}</p>:result.items.length?<div className="video-grid">{result.items.filter(Boolean).map(v=><VideoCard key={v!.id} video={v!}/>)}</div>:<section className="empty-state"><h2>No saved videos yet</h2><p>Save a video to keep it close at hand.</p><Link href="/videos">Browse videos</Link></section>}</main>}
