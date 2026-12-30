import "server-only";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { demoVideos } from "@/data/demo-content";
import type { VideoContent } from "@/components/video-card";

export type PageResult<T> = { items: T[]; page: number; pageSize: number; total: number; error?: string; demo: boolean };
const pageSizeCap = 24;
const imageFallback = demoVideos[0].image;
export async function getVideos(options: { page?: number; pageSize?: number; category?: string; sort?: "latest" | "popular" | "trending"; query?: string } = {}): Promise<PageResult<VideoContent>> {
  const page = Math.max(1, Math.floor(options.page ?? 1));
  const pageSize = Math.max(1, Math.min(pageSizeCap, Math.floor(options.pageSize ?? 12)));
  const client = await createSupabaseServerClient();
  if (!client) {
    let items = [...demoVideos];
    if (options.category) items = items.filter((video) => video.category.toLowerCase() === options.category!.toLowerCase());
    if (options.query) items = items.filter((video) => `${video.title} ${video.category}`.toLowerCase().includes(options.query!.toLowerCase()));
    return { items: items.slice((page - 1) * pageSize, page * pageSize), page, pageSize, total: items.length, demo: true };
  }
  let query = client.from("videos").select("id,title,slug,thumbnail_url,duration_seconds,published_at,category_id,categories(name)", { count: "exact" }).eq("status", "published");
  if (options.category) { const term=options.category.trim().slice(0,80); const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(term); const { data: cats } = await client.from("categories").select("id").eq(uuid?"id":"slug",term).limit(1); const selected=cats?.[0]??(uuid?null:(await client.from("categories").select("id").ilike("name",term).limit(1)).data?.[0]); if (!selected) return { items: [], page, pageSize, total: 0, demo: false }; query = query.eq("category_id", selected.id); }
  if (options.query) query = query.ilike("title", `%${options.query.replace(/[\\%_]/g, " ").slice(0,100)}%`);
  query = query.order("published_at", { ascending: false }).range((page - 1) * pageSize, page * pageSize - 1);
  const { data, count, error } = await query;
  if (error) return { items: [], page, pageSize, total: 0, error: "Videos could not be loaded. Please try again.", demo: false };
  const rows = data ?? [];
  const {data:metrics}=rows.length?await client.rpc("get_video_card_metrics",{video_ids:rows.map(row=>row.id)}):{data:[]}; const metricMap=new Map((metrics??[]).map(metric=>[metric.video_id,metric.views]));
  const items = rows.map((row) => ({ slug: row.slug, title: row.title, category: (row.categories as { name?: string } | null)?.name ?? "Video", duration: formatDuration(row.duration_seconds), views: formatViews(metricMap.get(row.id)??0), uploadedAt: row.published_at ?? undefined, image: row.thumbnail_url ?? imageFallback }));
  return { items, page, pageSize, total: count ?? 0, demo: false };
}
function formatViews(views:number){return views>=1_000_000?`${(views/1_000_000).toFixed(1)}M`:views>=1_000?`${(views/1_000).toFixed(1)}K`:String(views)}
function formatDuration(seconds: number | null) { if (seconds == null) return ""; return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`; }

export async function getVideoBySlug(slug: string): Promise<{ video: VideoContent | null; demo: boolean; error?: string }> {
 const safeSlug=slug.trim().slice(0,100); const client=await createSupabaseServerClient();
 if(!client) return {video:demoVideos.find(v=>v.slug===safeSlug)??null,demo:true};
 const {data,error}=await client.from("videos").select("id,title,slug,video_url,thumbnail_url,duration_seconds,published_at,category_id,categories(name)").eq("status","published").eq("slug",safeSlug).maybeSingle();
 if(error)return {video:null,demo:false,error:"This video could not be loaded. Please try again."}; if(!data)return {video:null,demo:false};
 const {data:metrics}=await client.rpc("get_video_card_metrics",{video_ids:[data.id]});
 return {video:{id:data.id,slug:data.slug,title:data.title,category:(data.categories as {name?:string}|null)?.name??"Video",duration:formatDuration(data.duration_seconds),views:formatViews(metrics?.[0]?.views??0),uploadedAt:data.published_at??undefined,image:data.thumbnail_url??imageFallback,sourceUrl:data.video_url},demo:false};
}
