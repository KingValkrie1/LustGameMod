export function getRecommendations<T extends { category?: string | null; genre?: string | null; slug: string }>(items: T[], interests: string[], limit = 12): T[] {
  const wanted = new Set(interests.map((value) => value.trim().toLowerCase()).filter(Boolean));
  return [...items].sort((a, b) => Number(wanted.has((b.category ?? b.genre ?? "").toLowerCase())) - Number(wanted.has((a.category ?? a.genre ?? "").toLowerCase()))).slice(0, Math.max(1, Math.min(limit, 48)));
}
