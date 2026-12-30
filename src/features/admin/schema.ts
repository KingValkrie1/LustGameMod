import { z } from "zod";
import { validateHttpUrl } from "@/lib/supabase/validation";

const text = (max = 3000) => z.string().trim().max(max);
const url = z.string().trim().max(2048).refine((value) => { try { validateHttpUrl(value); return true; } catch { return false; } }, "Enter a valid HTTP or HTTPS URL.");
const optionalUrl = z.union([z.literal(""), url]).optional().transform((v) => v || null);
const optionalText = (max=300) => z.union([z.literal(""), text(max)]).optional().transform((v) => v || null);
const id = z.string().uuid();
export const contentSchema = z.object({ id: z.union([z.literal(""), id]).optional(), kind: z.enum(["video", "game"]), title: text(180).min(1), slug: z.string().trim().min(1).max(120).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), description: optionalText(), categoryId: z.union([z.literal(""), id]).optional().transform(v=>v||null), status: z.enum(["draft","published","hidden"]), mediaUrl: url, thumbnailUrl: optionalUrl, duration: z.union([z.literal(""),z.coerce.number().int().min(0).max(86400)]).optional(), downloadUrl: optionalUrl, screenshots: z.array(z.string()).max(4).optional(), version: optionalText(80), fileSize: optionalText(80), developer: optionalText(160), publisher: optionalText(160), releaseDate: z.union([z.literal(""),z.string().date()]).optional().transform(v=>v||null), genre: optionalText(100), platform: optionalText(100), gameIdentifier: optionalText(120), supportsPersonalLicense: z.preprocess(v=>v===undefined?true:v==="on"||v==="true",z.boolean()), supportsUniversalLicense: z.preprocess(v=>v===undefined?true:v==="on"||v==="true",z.boolean()) });
export const categorySchema=z.object({id:z.union([z.literal(""),id]).optional(),name:text(80).min(1),slug:z.string().trim().min(1).max(100).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/),kind:z.enum(["video","game","both"]),isActive:z.enum(["true","false"]).transform(v=>v==="true")});
export const profileAccessSchema=z.object({userId:id,role:z.enum(["user","moderator","admin","super_admin"]),status:z.enum(["active","suspended","banned"])});
export const reportStatusSchema=z.object({reportId:id,status:z.enum(["open","reviewed","dismissed"])});
