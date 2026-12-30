import Link from "next/link";
import { SearchBox } from "./search-box";
import { getCurrentProfile } from "@/lib/supabase/server";
export async function SiteHeader() { const profile=await getCurrentProfile(); return <header className="site-header"><div className="header-inner"><Link aria-label="Dark Side home" className="brand" href="/"><span className="brand-mark">D<span>S</span></span><span className="brand-name">DARK<span>SIDE</span></span></Link><SearchBox/><div className="header-actions">{profile?<Link className="sign-in" href="/settings">@{profile.username}</Link>:<Link className="sign-in" href="/login">Sign in</Link>}</div></div></header> }
