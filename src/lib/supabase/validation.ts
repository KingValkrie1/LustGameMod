import "server-only";

/** Validate and normalize URLs before any server action persists content URLs. */
export function validateHttpUrl(value: string): string {
  const trimmed = value.trim();
  let parsed: URL;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error("A valid HTTP or HTTPS URL is required.");
  }

  if (
    (parsed.protocol !== "http:" && parsed.protocol !== "https:") ||
    !parsed.hostname ||
    parsed.username.length > 0 ||
    parsed.password.length > 0
  ) {
    throw new Error("A valid HTTP or HTTPS URL is required.");
  }

  return parsed.href;
}
