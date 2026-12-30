import { SiteHeader } from "@/components/site-header";
import { SiteNav } from "@/components/site-nav";
import { DiscoveryShell } from "@/components/discovery-shell";
export function DiscoveryPage({title,children,demo=false}:{title:string;children:React.ReactNode;demo?:boolean}) { return <><SiteHeader/><div className="app-layout"><aside className="desktop-sidebar"><SiteNav/></aside><DiscoveryShell><main className="discovery-main"><h1>{title}</h1>{demo&&<p className="offline-note">Demo content · Connect Supabase to browse published site library.</p>}{children}</main></DiscoveryShell></div></> }
