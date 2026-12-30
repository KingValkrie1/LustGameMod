import Link from "next/link";
import { ArrowUpRight, Download } from "lucide-react";
import { Badge } from "./ui/badge";
import { Card } from "./ui/card";

export type GameContent = {
  slug: string;
  title: string;
  genre: string;
  platform: string;
  image: string;
  downloads: string;
  statLabel?: string;
  statIcon?: boolean;
};

export function GameCard({ game }: { game: GameContent }) {
  return (
    <Card className="game-card">
      <Link aria-label={`View demo game: ${game.title}`} className="media-art game-art" href={`/games/${game.slug}`} style={{ backgroundImage: `url(${game.image})` }}>
        <span className="demo-label">DEMO</span><span className="game-arrow"><ArrowUpRight size={17} /></span>
      </Link>
      <div className="game-copy"><Badge>{game.genre}</Badge><Link className="media-title" href={`/games/${game.slug}`}>{game.title}</Link>
        <div className="game-details"><span>{game.platform}</span><span>{game.statIcon === false ? null : <Download size={13} />} {game.downloads} {game.statLabel ?? "downloads"}</span></div>
      </div>
    </Card>
  );
}
