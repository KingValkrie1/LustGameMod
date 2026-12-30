import { z } from "zod";

export const credentialsSchema = z.object({
  email: z.email("Enter a valid email address.").max(254),
  password: z.string().min(8, "Use at least 8 characters.").max(128),
});

export const signupSchema = credentialsSchema.extend({
  username: z.string().trim().toLowerCase().min(3).max(24).regex(/^[a-z0-9_]+$/, "Use letters, numbers, and underscores."),
});

export const profileSchema = z.object({
  username: z.string().trim().toLowerCase().min(3).max(24).regex(/^[a-z0-9_]+$/, "Use letters, numbers, and underscores."),
  avatarUrl: z.union([z.literal(""), z.url().max(2048)]),
  bio: z.string().trim().max(280, "Bio must be 280 characters or fewer."),
});
