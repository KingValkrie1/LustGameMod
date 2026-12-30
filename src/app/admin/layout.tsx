import "./admin.css";
import { requireAdminPermission } from "@/lib/supabase/server";
import { AdminNav } from "@/components/admin/admin-nav";
export default async function AdminLayout({ children }: { children: React.ReactNode }) { const profile=await requireAdminPermission("dashboard.view"); return <div className="admin-shell min-h-screen px-3 pb-10 sm:px-5"><div className="mx-auto grid max-w-[1800px] gap-3 lg:grid-cols-[250px_minmax(0,1fr)] lg:gap-5"><AdminNav profile={profile}/><div className="min-w-0">{children}</div></div></div>; }
