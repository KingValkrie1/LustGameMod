export type RankingActivity = { publishedAt: string | null; views: number; likes: number; comments: number; recentActivity: number; };
export type RankingPeriod = "today" | "week" | "month" | "all";
export function calculateTrendingScore(item: RankingActivity, now = Date.now()): number {
  const ageHours = Math.max(0, (now - new Date(item.publishedAt ?? now).getTime()) / 3_600_000);
  const decay = Math.exp(-ageHours / (24 * 9));
  return (Math.log1p(item.views) + Math.log1p(item.likes) * 2.5 + Math.log1p(item.comments) * 3 + Math.log1p(item.recentActivity) * 1.5) * decay;
}
export function periodStart(period: RankingPeriod, now = new Date()): string | null {
  const start = new Date(now);
  if (period === "all") return null;
  if (period === "today") start.setDate(start.getDate() - 1);
  else if (period === "week") start.setDate(start.getDate() - 7);
  else start.setMonth(start.getMonth() - 1);
  return start.toISOString();
}
