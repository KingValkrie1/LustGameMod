import { requireAdmin } from "@/lib/supabase/server";
import { AdminNav } from "@/components/admin/admin-nav";
export default async function AdminLayout({ children }: { children: React.ReactNode }) { await requireAdmin(); return <><div className="mx-auto max-w-7xl px-4 pt-4"><AdminNav/></div>{children}</>; }
