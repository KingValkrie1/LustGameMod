import { notFound } from "next/navigation";
import { DiscoveryPage } from "@/components/discovery-page";
import { VideoPlayer } from "@/components/video-player";
import { VideoActions } from "@/components/video-actions";
import { CommentForm } from "@/components/comment-form";
import { CommentList } from "@/components/comment-list";
import { getVideoBySlug } from "@/features/videos/queries";
import { getVideoActivity,getComments } from "@/features/comments/queries";
import { getCurrentProfile } from "@/lib/supabase/server";
export default async function VideoPage({params,searchParams}:{params:Promise<{slug:string}>;searchParams:Promise<{commentsPage?:string}>}){const [{slug},query]=await Promise.all([params,searchParams]);const result=await getVideoBySlug(slug);if(!result.video&&!result.error)notFound();const video=result.video;if(!video)return <DiscoveryPage title="Video unavailable" demo={false}><p role="alert">{result.error}</p></DiscoveryPage>;const [activity,comments,profile]=video.id?await Promise.all([getVideoActivity(video.id),getComments(video.id,Number(query.commentsPage)||1),getCurrentProfile()]):[{likes:0,liked:false,saved:false},{items:[],page:1},null];return <DiscoveryPage title={video.title} demo={result.demo}><article className="watch-page"><VideoPlayer videoId={video.id} src={(video as typeof video & {sourceUrl?:string}).sourceUrl} poster={video.image} demo={result.demo}/><p className="watch-category">{video.category} · {video.views} views · {video.duration}</p><h1>{video.title}</h1><VideoActions videoId={video.id} {...activity}/><section id="comments" className="comments-section"><h2>Comments</h2>{video.id&&profile?<CommentForm videoId={video.id}/>:<p><a href="/login">Sign in</a> to join the conversation.</p>}<CommentList comments={comments.items as any} viewerId={profile?.id} page={comments.page} hasMore={comments.hasMore} error={comments.error}/></section></article></DiscoveryPage>}
