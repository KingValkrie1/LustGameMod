import { getGames } from "@/features/games/queries";
import { GameCard } from "@/components/game-card";
import { DiscoveryPage } from "@/components/discovery-page";
import { Pagination } from "@/components/pagination";
export default async function GamesPage({searchParams}:{searchParams:Promise<Record<string,string|string[]|undefined>>}) { const params=await searchParams; const page=Math.max(1,Math.min(1000,Number(params.page)||1)); const data=await getGames({page,genre:typeof params.genre==="string"?params.genre.slice(0,40):undefined,platform:typeof params.platform==="string"?params.platform.slice(0,40):undefined}); return <DiscoveryPage title="Games" demo={data.demo}>{data.error?<p role="alert">{data.error}</p>:!data.items.length?<p className="empty-state">No games found.</p>:<><div className="games-grid">{data.items.map(game=><GameCard key={game.slug} game={game}/>)}</div><Pagination page={page} total={data.total} pageSize={data.pageSize} base="/games"/></>}</DiscoveryPage> }
