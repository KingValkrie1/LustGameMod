import { getVideos } from "@/features/videos/queries";
import { VideoCard } from "@/components/video-card";
import { DiscoveryPage } from "@/components/discovery-page";
import { Pagination } from "@/components/pagination";
export default async function VideosPage({searchParams}:{searchParams:Promise<Record<string,string|string[]|undefined>>}) { const params=await searchParams; const page=Math.max(1,Math.min(1000,Number(params.page)||1)); const data=await getVideos({page,category:typeof params.category==="string"?params.category.slice(0,80):undefined,sort:params.sort==="popular"?"popular":"latest"}); return <DiscoveryPage title="Videos" demo={data.demo}>{data.error?<p role="alert">{data.error}</p>:!data.items.length?<p className="empty-state">No videos found.</p>:<><div className="video-grid">{data.items.map(video=><VideoCard key={video.slug} video={video}/>)}</div><Pagination page={page} total={data.total} pageSize={data.pageSize} base="/videos"/></>}</DiscoveryPage> }
