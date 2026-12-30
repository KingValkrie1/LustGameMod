import Link from "next/link";
const links=[["Overview","/admin"],["Videos","/admin/videos"],["Games","/admin/games"],["Categories","/admin/categories"],["Users","/admin/users"],["Comments & reports","/admin/comments"],["Statistics","/admin/statistics"]];
export function AdminNav(){return <nav aria-label="Admin navigation" className="flex gap-2 overflow-x-auto border-b border-white/10 py-3">{links.map(([label,href])=><Link key={href} className="whitespace-nowrap rounded-lg px-3 py-2 text-sm text-white/75 hover:bg-white/10 hover:text-white" href={href}>{label}</Link>)}</nav>}
