import { z } from "zod";
const uuid = z.string().uuid();
export const videoActivitySchema = z.object({ videoId: uuid, active: z.boolean().default(true) });
export const progressSchema = z.object({ videoId: uuid, seconds: z.number().int().min(0).max(86400), duration: z.number().int().min(0).max(86400) });
export const commentSchema = z.object({ videoId: uuid, body: z.string().trim().min(1).max(10000) });
export const commentIdSchema = z.object({ commentId: uuid });
export const pageSchema = z.object({ page: z.number().int().min(1).max(10000).default(1) });
export const reportSchema = z.object({ commentId: uuid.optional(), videoId: uuid.optional(), reason: z.enum(["Spam", "Harassment", "Illegal content", "Other"]), details: z.string().trim().max(1000).optional() }).refine((v) => !!v.commentId || !!v.videoId);
