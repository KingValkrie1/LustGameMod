import { Download, ExternalLink } from "lucide-react";
import Link from "next/link";
import { downloadGameAction } from "@/features/games/actions";
export function DownloadButton({slug,available,signedIn,licensed,licenseRequired}:{slug:string;available:boolean;signedIn:boolean;licensed:boolean;licenseRequired:boolean}) {
 if(!available) return <div className="game-unavailable" role="status">Downloads are unavailable for this game right now.</div>;
 if(!signedIn) return <div className="game-unavailable" role="status">Sign in to record and continue to this game’s download. <Link href={`/login?next=${encodeURIComponent(`/games/${slug}`)}`}>Sign in to download</Link></div>;
 if(licenseRequired&&!licensed)return <div className="game-unavailable" role="status">An active compatible license is required. <Link href="/licenses">Redeem a key</Link></div>;
 return <form action={downloadGameAction}><input type="hidden" name="slug" value={slug}/><button className="button button-primary" type="submit"><Download size={17}/> Download from source <ExternalLink size={15}/></button><p className="game-source-note">You’ll continue to the game’s external download source.</p></form>;
}
