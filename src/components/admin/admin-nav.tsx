"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import {
  Bell,
  ChartNoAxesCombined,
  ChevronRight,
  FolderOpen,
  Gamepad2,
  LayoutDashboard,
  Menu,
  MessageSquareWarning,
  ShieldCheck,
  Settings2,
  Users,
  Video,
  X,
  KeyRound,
  ScrollText,
} from "lucide-react";
import type { Profile } from "@/lib/supabase/server";

const groups = [
  {
    title: "Workspace",
    items: [
      { label: "Overview", href: "/admin", permission: "dashboard.view", icon: LayoutDashboard },
      { label: "Statistics", href: "/admin/statistics", permission: "statistics.view", icon: ChartNoAxesCombined },
    ],
  },
  {
    title: "Content",
    items: [
      { label: "Videos", href: "/admin/videos", permission: "content.view", icon: Video },
      { label: "Games", href: "/admin/games", permission: "content.view", icon: Gamepad2 },
      { label: "Categories", href: "/admin/categories", permission: "content.view", icon: FolderOpen },
      { label: "Comments & reports", href: "/admin/comments", permission: "comments.view", icon: MessageSquareWarning },
    ],
  },
  {
    title: "Accounts & access",
    items: [
      { label: "Users", href: "/admin/users", permission: "users.view", icon: Users },
      { label: "Licenses", href: "/admin/licenses", permission: "licenses.view", icon: KeyRound },
      { label: "Administrators", href: "/admin/admins", permission: "admins.view", icon: ShieldCheck },
    ],
  },
  {
    title: "Trust & system",
    items: [
      { label: "Security", href: "/admin/security", permission: "security.view", icon: ShieldCheck },
      { label: "Audit log", href: "/admin/audit", permission: "audit.view", icon: ScrollText },
      { label: "Notifications", href: "/admin/notifications", permission: "notifications.view", icon: Bell },
      { label: "Settings", href: "/admin/settings", permission: "settings.view", icon: Settings2 },
    ],
  },
] as const;

const moderatorPermissions = new Set([
  "dashboard.view",
  "users.view",
  "content.view",
  "comments.view",
  "notifications.view",
]);

function isCurrent(pathname: string, href: string) {
  return href === "/admin" ? pathname === href : pathname === href || pathname.startsWith(`${href}/`);
}

export function AdminNav({ profile, preview = false }: { profile: Pick<Profile, "role">; preview?: boolean }) {
  const pathname = usePathname();
  const [drawerOpen, setDrawerOpen] = useState(false);
  const menuButtonRef = useRef<HTMLButtonElement>(null);
  const closeButtonRef = useRef<HTMLButtonElement>(null);
  const visibleGroups = groups
    .map((group) => ({
      ...group,
      items: group.items.filter(({ permission }) =>
        profile.role === "admin" || profile.role === "super_admin" || moderatorPermissions.has(permission),
      ),
    }))
    .filter((group) => group.items.length > 0);

  useEffect(() => {
    if (!drawerOpen) return;
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeButtonRef.current?.focus();
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") setDrawerOpen(false);
    };
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", onKeyDown);
      menuButtonRef.current?.focus();
    };
  }, [drawerOpen]);

  function renderGroups(inDrawer = false) {
    return visibleGroups.map((group) => (
      <section key={group.title} className={inDrawer ? "mb-5" : "mb-4"} aria-label={group.title}>
        <h2 className="mb-1.5 px-3 text-[10px] font-semibold uppercase tracking-[.16em] text-white/35">{group.title}</h2>
        <div className="grid gap-1">
          {group.items.map(({ label, href, icon: Icon }) => {
            const active = isCurrent(pathname, href);
            const className = `group flex min-h-11 items-center gap-3 rounded-xl px-3 text-sm transition-colors ${active ? "border border-pink-300/15 bg-pink-300/[.09] text-pink-100" : "border border-transparent text-white/65 hover:border-white/[.06] hover:bg-white/[.04] hover:text-white"}`;
            const content = <><Icon aria-hidden="true" size={17} className={active ? "text-pink-200" : "text-white/40 group-hover:text-pink-200"} /><span className="min-w-0 flex-1">{label}</span>{active && <ChevronRight aria-hidden="true" size={14} className="text-pink-200/70" />}</>;

            if (preview) {
              return <div key={href} aria-disabled="true" className={`${className} cursor-not-allowed opacity-60`}>{content}</div>;
            }
            return <Link key={href} aria-current={active ? "page" : undefined} onClick={() => setDrawerOpen(false)} className={className} href={href}>{content}</Link>;
          })}
        </div>
      </section>
    ));
  }

  return (
    <>
      <aside className="admin-glass mx-auto mt-3 flex w-full max-w-[1500px] items-center justify-between gap-3 rounded-2xl p-3 sm:p-4 lg:sticky lg:top-4 lg:mt-4 lg:h-[calc(100vh-2rem)] lg:items-stretch lg:justify-start lg:flex-col lg:gap-4 lg:p-5">
        <Link href={preview ? "/admin-preview" : "/admin"} className="min-w-0 shrink-0 lg:pb-1">
          <span className="block truncate text-[11px] font-semibold uppercase tracking-[.19em] text-pink-300 sm:tracking-[.24em]">LustGameMod</span>
          <span className="mt-1 block text-xs text-white/50">Admin Console</span>
        </Link>

        <button
          ref={menuButtonRef}
          type="button"
          aria-label="Open admin menu"
          aria-expanded={drawerOpen}
          aria-controls="admin-mobile-drawer"
          onClick={() => setDrawerOpen(true)}
          className="admin-nav-link inline-flex min-h-11 shrink-0 items-center gap-2 rounded-xl px-3 text-sm font-medium text-white/85 lg:hidden"
        >
          <Menu aria-hidden="true" size={17} className="text-pink-200" />
          Menu
        </button>

        <nav aria-label="Admin navigation" className="hidden min-h-0 flex-1 overflow-y-auto pr-1 lg:block">
          {preview && <p className="mb-4 rounded-xl border border-white/[.07] bg-white/[.025] px-3 py-2 text-[11px] leading-4 text-white/40">Connect Supabase to activate these sections.</p>}
          {renderGroups()}
        </nav>

        <span className="hidden border-t border-white/[.07] pt-3 text-xs capitalize text-white/45 lg:block">Signed in as {profile.role.replace("_", " ")}</span>
      </aside>

      {drawerOpen && (
        <div className="fixed inset-0 z-[70] lg:hidden">
          <button type="button" aria-label="Close admin menu" onClick={() => setDrawerOpen(false)} className="absolute inset-0 bg-black/65 backdrop-blur-[2px]" />
          <section
            id="admin-mobile-drawer"
            role="dialog"
            aria-modal="true"
            aria-label="Admin navigation"
            className="admin-glass absolute inset-y-0 left-0 flex w-[min(88vw,370px)] flex-col rounded-none border-y-0 border-l-0 p-4 shadow-2xl shadow-black/40"
          >
            <header className="flex items-center justify-between border-b border-white/[.08] pb-4">
              <div>
                <p className="text-[11px] font-semibold uppercase tracking-[.2em] text-pink-300">LustGameMod</p>
                <p className="mt-1 text-xs text-white/50">Admin Console</p>
              </div>
              <button ref={closeButtonRef} type="button" onClick={() => setDrawerOpen(false)} aria-label="Close admin menu" className="admin-nav-link grid h-11 w-11 place-items-center rounded-xl text-white/70">
                <X aria-hidden="true" size={19} />
              </button>
            </header>
            {preview && <p className="mt-4 rounded-xl border border-white/[.07] bg-white/[.025] px-3 py-2 text-[11px] leading-4 text-white/45">Sections activate after Supabase is connected.</p>}
            <nav aria-label="Admin sections" className="mt-4 min-h-0 flex-1 overflow-y-auto pr-1">
              {renderGroups(true)}
            </nav>
            <footer className="border-t border-white/[.08] pt-3 text-xs capitalize text-white/45">Signed in as {profile.role.replace("_", " ")}</footer>
          </section>
        </div>
      )}
    </>
  );
}
