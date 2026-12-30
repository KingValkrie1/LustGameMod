import Link from "next/link";
import { Activity, ArrowUpRight, Gamepad2, KeyRound, ShieldCheck, Users, Video } from "lucide-react";
import type { adminOverview } from "@/features/admin/queries";

export type AdminDashboardData = Awaited<ReturnType<typeof adminOverview>>;
type Overview = AdminDashboardData;
type MetricKey = keyof Overview;

const metricGroups: {
  title: string;
  description: string;
  icon: typeof Users;
  metrics: { label: string; key: MetricKey; note: string }[];
}[] = [
  {
    title: "Users",
    description: "Account health and staff access",
    icon: Users,
    metrics: [
      { label: "Total users", key: "users", note: "All registered accounts" },
      { label: "Active", key: "activeUsers", note: "Accounts in good standing" },
      { label: "Banned", key: "bannedUsers", note: "Restricted accounts" },
      { label: "Administrators", key: "admins", note: "Staff accounts" },
    ],
  },
  {
    title: "Licenses",
    description: "Access keys and current state",
    icon: KeyRound,
    metrics: [
      { label: "Total licenses", key: "licenses", note: "All issued keys" },
      { label: "Active", key: "activeLicenses", note: "Current access" },
      { label: "Revoked", key: "revokedLicenses", note: "Access removed" },
      { label: "Personal keys", key: "personalKeys", note: "Single game access" },
      { label: "Universal keys", key: "universalKeys", note: "All supported games" },
    ],
  },
  {
    title: "Catalog",
    description: "Published content available on the platform",
    icon: Video,
    metrics: [
      { label: "Videos", key: "videos", note: "Video catalog" },
      { label: "Supported games", key: "games", note: "Game catalog" },
    ],
  },
  {
    title: "Activity",
    description: "All time engagement totals",
    icon: Activity,
    metrics: [
      { label: "Views", key: "views", note: "Video views" },
      { label: "Likes", key: "likes", note: "Video likes" },
      { label: "Comments", key: "comments", note: "Video comments" },
      { label: "Downloads", key: "downloads", note: "Game downloads" },
    ],
  },
];

const quickActions = [
  { label: "Review users", href: "/admin/users", icon: Users, detail: "Accounts and access" },
  { label: "Manage games", href: "/admin/games", icon: Gamepad2, detail: "Catalog and availability" },
  { label: "Moderate comments", href: "/admin/comments", icon: ShieldCheck, detail: "Comments and reports" },
  { label: "Manage notifications", href: "/admin/notifications", icon: Video, detail: "Announcements and messages" },
];

function formatMetric(value: unknown) {
  const number = Number(value ?? 0);
  return Number.isFinite(number) ? number.toLocaleString() : "—";
}

export function AdminDashboard({ data, preview = false }: { data: AdminDashboardData; preview?: boolean }) {
  const status = data.systemStatus;
  const statusStyle = status === "operational"
    ? "border-emerald-300/15 bg-emerald-300/[.07] text-emerald-200"
    : status === "degraded"
      ? "border-amber-300/15 bg-amber-300/[.07] text-amber-200"
      : "border-white/10 bg-white/[.04] text-white/60";
  const statusMessage = status === "operational"
    ? "Core overview and ranking queries are responding."
    : status === "degraded"
      ? "Some dashboard data could not be loaded. Check the affected modules."
      : "The database connection is unavailable. Dashboard totals may be empty.";

  return (
    <main className="mx-auto max-w-[1500px] px-3 py-6 sm:px-5 sm:py-8">
      {preview && <section aria-label="Data status" className="mb-5 flex flex-wrap items-center gap-2 rounded-xl border border-white/10 bg-white/[.03] px-4 py-3 text-xs leading-5 text-white/65"><span className="rounded-full border border-white/10 px-2 py-0.5 font-semibold uppercase tracking-wide text-white/70">No database</span><span>Counts stay at 0 until Supabase is connected. No sample account or activity numbers are shown.</span></section>}
      <header className="mb-6 flex flex-col gap-4 sm:mb-8 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <p className="text-[11px] font-semibold uppercase tracking-[.22em] text-pink-300">Platform overview</p>
          <h1 className="mt-2 text-3xl font-semibold tracking-tight sm:text-4xl">Dashboard</h1>
          <p className="mt-2 max-w-2xl text-sm leading-6 text-white/55">A clear view of account health, licenses, catalog size, and platform activity.</p>
        </div>
        {preview ? (
          <span aria-disabled="true" className="admin-nav-link inline-flex min-h-11 w-fit items-center gap-2 rounded-xl px-4 text-sm text-white/45">
            <Activity aria-hidden="true" size={16} />
            Statistics after setup
          </span>
        ) : (
          <Link href="/admin/statistics" className="admin-nav-link inline-flex min-h-11 w-fit items-center gap-2 rounded-xl px-4 text-sm text-white/80">
            <Activity aria-hidden="true" size={16} />
            View statistics
            <ArrowUpRight aria-hidden="true" size={15} className="text-pink-300" />
          </Link>
        )}
      </header>

      <section aria-label="System health" className="admin-glass flex flex-col gap-3 rounded-2xl p-4 sm:flex-row sm:items-center sm:justify-between sm:px-5">
        <div className="flex items-start gap-3">
          <span className={`mt-0.5 grid h-9 w-9 shrink-0 place-items-center rounded-xl border ${statusStyle}`}>
            <ShieldCheck aria-hidden="true" size={17} />
          </span>
          <div>
            <h2 className="text-sm font-medium text-white/85">Database & API health</h2>
            <p className="mt-1 text-xs leading-5 text-white/45">{statusMessage}</p>
          </div>
        </div>
        <span className={`w-fit rounded-full border px-3 py-1.5 text-xs font-semibold capitalize ${statusStyle}`}>
          {status}
        </span>
      </section>

      <div className="mt-7 grid gap-6 2xl:grid-cols-2">
        {metricGroups.map(({ title, description, icon: Icon, metrics }) => (
          <section key={title} aria-labelledby={`metric-group-${title.toLowerCase()}`}>
            <div className="mb-3 flex items-center gap-3">
              <span className="grid h-9 w-9 place-items-center rounded-xl border border-pink-300/10 bg-pink-300/[.06] text-pink-200">
                <Icon aria-hidden="true" size={17} />
              </span>
              <div>
                <h2 id={`metric-group-${title.toLowerCase()}`} className="text-base font-semibold">{title}</h2>
                <p className="mt-0.5 text-xs text-white/40">{description}</p>
              </div>
            </div>
            <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-2 sm:gap-3">
              {metrics.map(({ label, key, note }) => (
                <article key={key} className="admin-glass min-h-[118px] rounded-2xl p-4 sm:p-5">
                  <p className="text-xs font-medium text-white/55 sm:text-sm">{label}</p>
                  <p className="mt-3 text-2xl font-semibold tabular-nums tracking-tight sm:text-3xl">{formatMetric(data[key])}</p>
                  <p className="mt-1.5 text-[11px] leading-4 text-white/35">{note}</p>
                </article>
              ))}
            </div>
          </section>
        ))}
      </div>

      <div className="mt-8 grid gap-4 2xl:grid-cols-[1.3fr_.7fr]">
        <section className="admin-glass min-w-0 rounded-2xl p-4 sm:p-5" aria-labelledby="top-videos-heading">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2 id="top-videos-heading" className="text-lg font-semibold">Top videos</h2>
              <p className="mt-1 text-sm text-white/45">Most viewed content across all time</p>
            </div>
            {preview ? <span className="text-xs text-white/35">Available after setup</span> : <Link className="text-sm font-medium text-pink-300 hover:text-pink-200" href="/admin/statistics">View statistics <span aria-hidden="true">→</span></Link>}
          </div>
          {data.topVideos.length ? (
            <ol className="mt-4 grid gap-2">
              {data.topVideos.map((video, index) => (
                <li key={`${video.title}-${index}`} className="flex min-w-0 items-center gap-3 rounded-xl border border-white/[.06] bg-white/[.025] p-3 sm:gap-4">
                  <span className="w-7 shrink-0 font-mono text-xs text-pink-200/70">{String(index + 1).padStart(2, "0")}</span>
                  <span className="min-w-0 flex-1 truncate text-sm text-white/80">{video.title}</span>
                  <span className="shrink-0 text-xs tabular-nums text-white/45 sm:text-sm">{formatMetric(video.views)} <span className="hidden sm:inline">views</span><span className="sm:hidden">v</span></span>
                </li>
              ))}
            </ol>
          ) : (
            <div className="mt-4 rounded-xl border border-dashed border-white/10 bg-white/[.02] px-4 py-6 text-center">
              <p className="text-sm text-white/65">No video activity yet</p>
              <p className="mt-1 text-xs text-white/40">Published videos will appear here when they receive views.</p>
            </div>
          )}
        </section>

        <section className="admin-glass rounded-2xl p-4 sm:p-5" aria-labelledby="quick-actions-heading">
          <div>
            <h2 id="quick-actions-heading" className="text-lg font-semibold">Quick actions</h2>
            <p className="mt-1 text-sm text-white/45">Jump to a common admin task</p>
          </div>
          <div className="mt-4 grid gap-2">
            {quickActions.map(({ label, href, icon: Icon, detail }) => {
              const item = <><span className="grid h-9 w-9 shrink-0 place-items-center rounded-lg bg-white/[.04] text-pink-200"><Icon aria-hidden="true" size={16} /></span><span className="min-w-0 flex-1"><span className="block text-sm font-medium text-white/80">{label}</span><span className="mt-0.5 block truncate text-xs text-white/40">{preview ? "Available after Supabase setup" : detail}</span></span>{preview ? <span className="shrink-0 rounded-full border border-white/10 px-2 py-1 text-[10px] text-white/35">Locked</span> : <ArrowUpRight aria-hidden="true" size={15} className="shrink-0 text-pink-300/70 transition-transform group-hover:translate-x-0.5 group-hover:-translate-y-0.5" />}</>;
              return preview ? (
                <div key={href} aria-disabled="true" className="admin-nav-link flex min-h-14 cursor-not-allowed items-center gap-3 rounded-xl px-3 py-2.5 opacity-60 sm:px-4">{item}</div>
              ) : (
                <Link key={href} href={href} className="admin-nav-link group flex min-h-14 items-center gap-3 rounded-xl px-3 py-2.5 sm:px-4">{item}</Link>
              );
            })}
          </div>
        </section>
      </div>
    </main>
  );
}
