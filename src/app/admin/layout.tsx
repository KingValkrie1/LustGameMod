import "./admin.css";
import { requireAdminPermission } from "@/lib/supabase/server";
import { AdminNav } from "@/components/admin/admin-nav";
export default async function AdminLayout({ children }: { children: React.ReactNode }) { const profile=await requireAdminPermission("dashboard.view"); return <div className="admin-shell min-h-screen px-3 pb-10 sm:px-5"><AdminNav profile={profile}/>{children}</div>; }
