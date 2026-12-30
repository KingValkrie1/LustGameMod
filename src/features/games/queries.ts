import "server-only";
import { createSupabaseServerClient, getCurrentProfile } from "@/lib/supabase/server";
import { demoGames } from "@/data/demo-content";
import type { GameContent } from "@/components/game-card";
import type { PageResult } from "@/features/videos/queries";
export type GameDetail = GameContent & { id?: string; description: string; version: string; fileSize: string; developer: string; publisher: string; releaseDate: string; screenshots: string[]; views: number; downloadCount: number; downloadAvailable: boolean; licensedForViewer:boolean; licenseRequired:boolean };
export async function getGames(options: { page?: number; pageSize?: number; genre?: string; platform?: string; query?: string; sort?: "latest" | "popular" } = {}): Promise<PageResult<GameContent>> {
  const page = Math.max(1, Math.floor(options.page ?? 1)); const pageSize = Math.max(1, Math.min(24, Math.floor(options.pageSize ?? 12)));
  const client = await createSupabaseServerClient();
  if (!client) { let items = [...demoGames]; if (options.genre) items = items.filter(x => x.genre.toLowerCase() === options.genre!.toLowerCase()); if (options.platform) items = items.filter(x => x.platform.toLowerCase().includes(options.platform!.toLowerCase())); return { items: items.slice((page-1)*pageSize,page*pageSize), page,pageSize,total:items.length,demo:true }; }
  let query = client.from("games").select("id,title,slug,thumbnail_url,genre,platform,platforms", { count: "exact" }).eq("status", "published");
  if (options.query) query = query.ilike("title", `%${options.query.replace(/[\\%_]/g, " ").slice(0,100)}%`); if (options.genre) query = query.eq("genre", options.genre.slice(0, 40)); if (options.platform) query = query.contains("platforms", [options.platform.slice(0,40)]);
  const { data,count,error } = await query.order("published_at", { ascending:false }).range((page-1)*pageSize,page*pageSize-1);
  if(error) return {items:[],page,pageSize,total:0,error:"Games could not be loaded. Please try again.",demo:false};
  return { items:(data??[]).map(row=>({slug:row.slug,title:row.title,genre:row.genre??"Game",platform:(row.platforms??[]).join(" · ")||row.platform||"",image:row.thumbnail_url??demoGames[0].image,downloads:"—"})),page,pageSize,total:count??0,demo:false };
}
export async function getGameBySlug(rawSlug: string): Promise<{game:GameDetail|null;demo:boolean;error?:string}> {
  const slug=rawSlug.trim().slice(0,120);
  if(!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug)) return {game:null,demo:false};
  const client=await createSupabaseServerClient();
  if(!client) { const item=demoGames.find(g=>g.slug===slug); return {game:item?{...item,description:"A sample game listing. Download links are not available in demo mode.",version:"—",fileSize:"—",developer:"—",publisher:"—",releaseDate:"—",screenshots:[],views:0,downloadCount:0,downloadAvailable:false,licensedForViewer:false,licenseRequired:false}:null,demo:true}; }
  const {data,error}=await client.from("games").select("id,title,slug,description,download_url,thumbnail_url,genre,platform,platforms,screenshots,version,file_size,developer,publisher,release_date,published_at,status,supports_personal_license,supports_universal_license").eq("slug",slug).eq("status","published").maybeSingle();
  if(error) return {game:null,demo:false,error:"This game could not be loaded. Please try again."}; if(!data)return {game:null,demo:false};
  const profile=await getCurrentProfile();const [views,downloads,access]=await Promise.all([client.from("game_views").select("id",{count:"exact",head:true}).eq("game_id",data.id),client.rpc("get_game_download_count",{target_game_id:data.id}),profile?.status==="active"?client.rpc("has_active_game_license",{target_game_id:data.id}):Promise.resolve({data:false})]);
  return {demo:false,game:{id:data.id,slug:data.slug,title:data.title,genre:data.genre??"Game",platform:(data.platforms??[]).join(" · ")||data.platform||"—",image:data.thumbnail_url??demoGames[0].image,downloads:String(downloads.data??0),description:data.description??"",version:data.version??"—",fileSize:data.file_size??"—",developer:data.developer??"—",publisher:data.publisher??"—",releaseDate:data.release_date??"—",screenshots:(data.screenshots??[]).filter(x=>/^https?:\/\//i.test(x)).slice(0,4),views:views.count??0,downloadCount:downloads.data??0,downloadAvailable:Boolean(data.download_url),licensedForViewer:Boolean(access.data),licenseRequired:Boolean(data.supports_personal_license||data.supports_universal_license)} };
}

/** Rank candidates by genre/platform fit, then the database's trending score (which includes popularity and recency). */
export async function getRecommendedGames(game: Pick<GameDetail,"slug"|"genre"|"platform">, limit=3): Promise<GameContent[]> {
  const client=await createSupabaseServerClient();
  if(!client) return demoGames.filter(item=>item.slug!==game.slug).slice(0,limit);
  const {data,error}=await client.rpc("get_discovery_ranking",{content_kind:"game",ranking_metric:"trending",ranking_period:"week",result_limit:48});
  if(error||!data) return [];
  const platformTerms=game.platform.split("·").map(value=>value.trim().toLowerCase()).filter(Boolean);
  return data.filter(row=>row.slug!==game.slug).map(row=>{
    const genreMatch=Boolean(row.genre&&row.genre.toLowerCase()===game.genre.toLowerCase());
    const candidatePlatforms=(row.platform??"").toLowerCase();
    const platformMatch=platformTerms.some(term=>candidatePlatforms.includes(term));
    const fit=(genreMatch?4:0)+(platformMatch?3:0);
    const trend=Math.log1p(Math.max(0,row.trending_score))*2+Math.log1p(Math.max(0,row.views))+Math.log1p(Math.max(0,row.downloads))*1.5;
    const ageHours=row.published_at?Math.max(0,(Date.now()-Date.parse(row.published_at))/3_600_000):24*365;
    const recency=Math.exp(-ageHours/(24*30));
    return {item:{slug:row.slug,title:row.title,genre:row.genre??"Game",platform:row.platform??"",image:row.image_url??demoGames[0].image,downloads:String(row.downloads)},fit,score:trend+recency};
  }).filter(entry=>entry.fit>0).sort((a,b)=>b.fit-a.fit||b.score-a.score).slice(0,Math.max(1,Math.min(8,limit))).map(entry=>entry.item);
}
