import "server-only";
import { requireAdmin, createSupabaseServerClient } from "@/lib/supabase/server";

export async function adminList(table: "videos"|"games"|"categories"|"profiles"|"video_comments"|"reports", limit=100) {
  await requireAdmin(); const db=await createSupabaseServerClient(); if(!db)return [];
  const order = table === "video_comments" || table === "reports" ? "created_at" : "created_at";
  const {data}=await db.from(table).select("*").order(order,{ascending:false}).limit(Math.min(Math.max(limit,1),100));
  return data ?? [];
}
export async function adminOverview() {
  await requireAdmin(); const db=await createSupabaseServerClient();
  const empty={users:0,videos:0,games:0,views:0,likes:0,comments:0,downloads:0,topVideos:[] as {title:string;views:number}[]}; if(!db)return empty;
  const [users,videos,games,views,likes,comments,downloads,top]=await Promise.all([
    db.from("profiles").select("id",{count:"exact",head:true}),db.from("videos").select("id",{count:"exact",head:true}),db.from("games").select("id",{count:"exact",head:true}),
    db.from("video_views").select("id",{count:"exact",head:true}),db.from("video_likes").select("id",{count:"exact",head:true}),db.from("video_comments").select("id",{count:"exact",head:true}),db.from("downloads").select("id",{count:"exact",head:true}),
    db.rpc("get_discovery_ranking",{content_kind:"video",ranking_metric:"views",ranking_period:"all",result_limit:8})
  ]);
  return {users:users.count??0,videos:videos.count??0,games:games.count??0,views:views.count??0,likes:likes.count??0,comments:comments.count??0,downloads:downloads.count??0,topVideos:(top.data??[]).map((x:any)=>({title:x.title,views:x.views}))};
}
export async function adminStats(period:"7"|"30"|"90"|"all") {
  await requireAdmin(); const db=await createSupabaseServerClient(); if(!db)return [];
  const days=period==="all"?null:Number(period); const since=days?new Date(Date.now()-days*86400000).toISOString():null;
  const [views,downloads,users,likes,comments]=await Promise.all([
    db.from("video_views").select("viewed_at").gte("viewed_at",since??"1970-01-01T00:00:00Z").order("viewed_at",{ascending:false}).limit(5000),
    db.from("downloads").select("created_at").gte("created_at",since??"1970-01-01T00:00:00Z").order("created_at",{ascending:false}).limit(5000),
    db.from("profiles").select("created_at").gte("created_at",since??"1970-01-01T00:00:00Z").order("created_at",{ascending:false}).limit(5000),
    db.from("video_likes").select("created_at").gte("created_at",since??"1970-01-01T00:00:00Z").order("created_at",{ascending:false}).limit(5000),
    db.from("video_comments").select("created_at").gte("created_at",since??"1970-01-01T00:00:00Z").order("created_at",{ascending:false}).limit(5000)
  ]);
  const buckets=new Map<string,{day:string;views:number;downloads:number;users:number;likes:number;comments:number}>();
  for(let i=days??90;i>=0;i--){const d=new Date(Date.now()-i*86400000).toISOString().slice(0,10);buckets.set(d,{day:d,views:0,downloads:0,users:0,likes:0,comments:0});}
  for(const [rows,key,col] of [[views.data,"views","viewed_at"],[downloads.data,"downloads","created_at"],[users.data,"users","created_at"],[likes.data,"likes","created_at"],[comments.data,"comments","created_at"]] as const){for(const row of rows??[]){const d=(row as any)[col].slice(0,10);const b=buckets.get(d);if(b)b[key]++;}}
  return [...buckets.values()];
}
