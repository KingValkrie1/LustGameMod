import Link from "next/link";
import { ChevronDown } from "lucide-react";
import { Profile } from "@/lib/supabase/server";

const links = [
  ["Overview", "/admin", "dashboard.view"],
  ["Videos", "/admin/videos", "content.view"],
  ["Games", "/admin/games", "content.view"],
  ["Categories", "/admin/categories", "content.view"],
  ["Users", "/admin/users", "users.view"],
  ["Licenses", "/admin/licenses", "licenses.view"],
  ["Administrators", "/admin/admins", "admins.view"],
  ["Audit", "/admin/audit", "audit.view"],
  ["Security", "/admin/security", "security.view"],
  ["Notifications", "/admin/notifications", "notifications.view"],
  ["Settings", "/admin/settings", "settings.view"],
  ["Comments & reports", "/admin/comments", "comments.view"],
  ["Statistics", "/admin/statistics", "statistics.view"],
] as const;

export function AdminNav({ profile }: { profile: Pick<Profile, "role"> }) {
  const visible = profile.role === "super_admin" || profile.role === "admin"
    ? links
    : links.filter(([, , permission]) => [
      "dashboard.view",
      "users.view",
      "content.view",
      "comments.view",
      "notifications.view",
    ].includes(permission));

  const renderLinks = () => visible.map(([label, href]) => (
    <Link key={href} className="admin-nav-link flex min-h-11 items-center rounded-xl px-3 py-2 text-sm text-white/75" href={href}>
      {label}
    </Link>
  ));

  return (
    <aside className="admin-glass relative z-20 mx-auto mt-3 flex w-full max-w-[1500px] flex-col gap-3 rounded-2xl p-3 sm:p-4 lg:sticky lg:top-4 lg:mt-4 lg:h-[calc(100vh-2rem)] lg:max-w-none lg:gap-4 lg:p-5">
      <div className="flex min-h-11 items-center justify-between gap-3">
        <Link href="/admin" className="min-w-0 shrink">
          <span className="block truncate text-[11px] font-semibold uppercase tracking-[.2em] text-pink-300 sm:tracking-[.24em]">LustGameMod</span>
          <span className="mt-1 block text-xs text-white/50">Admin Console</span>
        </Link>

        <details className="relative shrink-0 lg:hidden">
          <summary className="admin-nav-link flex min-h-11 cursor-pointer list-none items-center gap-2 rounded-xl px-3 text-sm text-white/85 [&::-webkit-details-marker]:hidden">
            Menu
            <ChevronDown aria-hidden="true" size={15} className="text-pink-300" />
          </summary>
          <nav aria-label="Admin navigation" className="admin-glass absolute right-0 top-full mt-2 grid max-h-[min(70vh,520px)] w-[min(88vw,390px)] grid-cols-2 gap-1.5 overflow-y-auto rounded-2xl p-3 shadow-2xl">
            {renderLinks()}
          </nav>
        </details>
      </div>

      <nav aria-label="Admin navigation" className="hidden gap-2 lg:flex lg:flex-1 lg:flex-col lg:overflow-y-auto">
        {renderLinks()}
      </nav>
      <span className="hidden text-xs capitalize text-white/45 lg:block">Signed in as {profile.role.replace("_", " ")}</span>
    </aside>
  );
}
