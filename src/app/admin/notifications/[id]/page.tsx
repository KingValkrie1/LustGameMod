import Link from "next/link";
import { notFound } from "next/navigation";
import { adminAnnouncements } from "@/features/admin/queries";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { AnnouncementForm } from "@/components/admin/announcement-form";
export default async function EditAnnouncementPage({params}:{params:Promise<{id:string}>}){const {id}=await params;const rows=await adminAnnouncements();const item=rows.find(x=>x.id===id);if(!item)notFound();const db=await createSupabaseServerClient();const {data:recipientIds}=db?await db.rpc("admin_announcement_recipients",{target_id:id}):{data:[]};return <main className="mx-auto max-w-4xl px-2 py-8 sm:px-4"><Link href="/admin/notifications" className="text-sm text-pink-300">← Notifications</Link><h1 className="mb-5 mt-3 text-3xl font-semibold">Edit announcement</h1><AnnouncementForm item={{...item,recipientIds:recipientIds??[]}}/></main>}
