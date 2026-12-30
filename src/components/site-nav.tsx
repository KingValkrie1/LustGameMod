"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { Compass, Gamepad2, House, Trophy, Video, UserRound } from "lucide-react";

const items = [
  { href: "/", label: "Home", icon: House },
  { href: "/videos", label: "Videos", icon: Video },
  { href: "/games", label: "Games", icon: Gamepad2 },
  { href: "/top", label: "Top", icon: Trophy },
  { href: "/discover", label: "Discover", icon: Compass },
];

export function SiteNav() {
  const pathname = usePathname();
  const links = [...items, { href: "/settings", label: "Account", icon: UserRound }];

  return (
    <nav aria-label="Main navigation" className="site-nav">
      {links.map(({ href, label, icon: Icon }) => {
        const active = href === "/" ? pathname === "/" : pathname === href || pathname.startsWith(`${href}/`);
        return <Link aria-current={active ? "page" : undefined} className={`nav-link ${active ? "nav-link-active" : ""}`} href={href} key={label}>
          <Icon aria-hidden="true" size={17} strokeWidth={1.8} />
          <span>{label}</span>
        </Link>
      })}
    </nav>
  );
}
