import { DiscoveryShell, LoadingSkeleton } from "@/components/discovery-shell";
import { SiteHeader } from "@/components/site-header";
import { SiteNav } from "@/components/site-nav";
export default function Loading(){return <><SiteHeader/><div className="app-layout"><aside className="desktop-sidebar"><SiteNav/></aside><DiscoveryShell><main className="discovery-main"><div className="skeleton-title"/><div className="category-chips"><span className="skeleton-chip"/><span className="skeleton-chip"/><span className="skeleton-chip"/></div><LoadingSkeleton/></main></DiscoveryShell></div></>}
