import Link from "next/link";
import { Clock3, Play } from "lucide-react";
import { Badge } from "./ui/badge";
import { Card } from "./ui/card";

export type VideoContent = {
  slug: string;
  title: string;
  category: string;
  duration: string;
  views: string;
  statLabel?: string;
  uploadedAt?: string;
  image: string;
  demo?: boolean;
  featured?: boolean;
  id?: string;
  sourceUrl?: string;
  progressSeconds?: number;
};

function uploadLabel(value?: string) {
  if (!value) return "Recently uploaded";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  const days = Math.max(0, Math.floor((Date.now() - date.getTime()) / 86_400_000));
  if (days === 0) return "Today";
  if (days === 1) return "1 day ago";
  if (days < 30) return `${days} days ago`;
  return new Intl.DateTimeFormat("en", { month: "short", day: "numeric", year: "numeric" }).format(date);
}

export function VideoCard({ video }: { video: VideoContent }) {
  return (
    <Card className="media-card">
      <Link aria-label={`Watch video: ${video.title}`} className="media-art video-art" href={`/videos/${video.slug}`} style={{ backgroundImage: `url(${video.image})` }}>
        {video.demo && <span className="demo-label">DEMO</span>}<span className="play-button"><Play fill="currentColor" size={16} /></span>
        {typeof video.progressSeconds === "number" && <span className="resume-progress" style={{ width: `${Math.min(100, Math.max(0, video.duration ? video.progressSeconds / (parseDuration(video.duration) || 1) * 100 : 0))}%` }} />}{video.duration && <span className="duration"><Clock3 size={12} />{video.duration}</span>}
      </Link>
      <div className="media-copy"><div className="card-meta"><Badge>{video.category}</Badge><span>{video.views} {video.statLabel ?? "views"}</span></div>
        <Link className="media-title" href={`/videos/${video.slug}`}>{video.title}</Link>
        <p className="upload-time">{uploadLabel(video.uploadedAt)}</p>
      </div>
    </Card>
  );
}

function parseDuration(value:string){const [m,s]=value.split(":").map(Number);return m*60+(s||0)}
