import "server-only";
import { requireAdminPermission, createSupabaseServerClient } from "@/lib/supabase/server";

export async function adminList(table: "videos"|"games"|"categories"|"profiles"|"video_comments"|"reports", limit=100) {
  await requireAdminPermission(table === "profiles" ? "users.view" : table === "video_comments" || table === "reports" ? "comments.view" : "content.view"); const db=await createSupabaseServerClient(); if(!db)return [];
  const order = table === "video_comments" || table === "reports" ? "created_at" : "created_at";
  const {data}=await db.from(table).select("*").order(order,{ascending:false}).limit(Math.min(Math.max(limit,1),100));
  return data ?? [];
}
export async function adminOverview() {
  await requireAdminPermission("dashboard.view"); const db=await createSupabaseServerClient();
  const empty={users:0,activeUsers:0,bannedUsers:0,licenses:0,activeLicenses:0,revokedLicenses:0,personalKeys:0,universalKeys:0,admins:0,videos:0,games:0,views:0,likes:0,comments:0,downloads:0,topVideos:[] as {title:string;views:number}[]}; if(!db)return empty;
  const [summary,videos,views,likes,comments,downloads,top]=await Promise.all([
    db.rpc("admin_overview_stats"),
    db.from("videos").select("id",{count:"exact",head:true}),
    db.from("video_views").select("id",{count:"exact",head:true}),db.from("video_likes").select("id",{count:"exact",head:true}),db.from("video_comments").select("id",{count:"exact",head:true}),db.from("downloads").select("id",{count:"exact",head:true}),
    db.rpc("get_discovery_ranking",{content_kind:"video",ranking_metric:"views",ranking_period:"all",result_limit:8})
  ]);
  const s=summary.data?.[0]; return {users:s?.total_users??0,activeUsers:s?.active_users??0,bannedUsers:s?.banned_users??0,licenses:s?.total_licenses??0,activeLicenses:s?.active_licenses??0,revokedLicenses:s?.revoked_licenses??0,personalKeys:s?.personal_licenses??0,universalKeys:s?.universal_licenses??0,admins:s?.administrator_count??0,videos:videos.count??s?.total_videos??0,games:s?.total_games??0,views:views.count??0,likes:likes.count??0,comments:comments.count??0,downloads:downloads.count??0,topVideos:(top.data??[]).map((x:any)=>({title:x.title,views:x.views}))};
}
export async function adminStats(period:"7"|"30"|"90"|"all") {
  await requireAdminPermission("statistics.view"); const db=await createSupabaseServerClient(); if(!db)return [];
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

export async function adminUsers(options: { query?: string; status?: string; page?: number } = {}) {
  await requireAdminPermission("users.view"); const db=await createSupabaseServerClient(); if(!db)return {rows:[],total:0,page:1};
  const page=Math.max(1,Math.floor(options.page??1)), size=20;
  let q=db.from("profiles").select("id,username,display_name,role,status,created_at",{count:"exact"}).order("created_at",{ascending:false});
  if(options.query?.trim()) q=q.ilike("username",`%${options.query.trim().replace(/[\\%_]/g,"\\$&")}%`);
  if(options.status && ["active","suspended","banned"].includes(options.status)) q=q.eq("status",options.status as "active"|"suspended"|"banned");
  const {data,count}=await q.range((page-1)*size,page*size-1); return {rows:data??[],total:count??0,page};
}

export async function adminUserDetail(id: string) {
  await requireAdminPermission("users.view"); const db=await createSupabaseServerClient(); if(!db)return null;
  const [{data:user},{data:activity},{data:licenses}]=await Promise.all([
    db.from("profiles").select("id,username,display_name,bio,avatar_url,role,status,created_at,updated_at").eq("id",id).maybeSingle(),
    db.rpc("admin_list_user_activity",{target_user_id:id}),
    db.rpc("admin_list_user_licenses",{target_user_id:id})
  ]); return user?{user,activity:activity??[],licenses:licenses??[]}:null;
}
