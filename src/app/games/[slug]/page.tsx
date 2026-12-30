import { notFound } from "next/navigation";
import { DiscoveryPage } from "@/components/discovery-page";
import { GameDetailView } from "@/components/game-detail";
import { getGameBySlug, getRecommendedGames } from "@/features/games/queries";
import { getCurrentProfile } from "@/lib/supabase/server";
export default async function GamePage({params,searchParams}:{params:Promise<{slug:string}>;searchParams:Promise<{download?:string}>}) {
 const [{slug},query]=await Promise.all([params,searchParams]);
 const result=await getGameBySlug(slug);
 if(!result.game&&!result.error) notFound();
 if(!result.game) return <DiscoveryPage title="Game unavailable" demo={false}><p role="alert">{result.error??"This game could not be loaded."}</p></DiscoveryPage>;
 const [recommendationItems,profile]=await Promise.all([getRecommendedGames(result.game,3),getCurrentProfile()]);
 const recommendations=recommendationItems.map(x=>({...x,id:undefined,description:"",version:"—",fileSize:"—",developer:"—",publisher:"—",releaseDate:"—",screenshots:[],views:0,downloadCount:Number(x.downloads)||0,downloadAvailable:false,licensedForViewer:false,licenseRequired:false}));
 return <DiscoveryPage title={result.game.title} demo={result.demo}><GameDetailView game={result.game} recommendations={recommendations} downloadState={query.download} signedIn={profile?.status==="active"}/></DiscoveryPage>;
}
