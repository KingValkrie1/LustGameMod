import { AdminDashboard } from "@/components/admin/admin-dashboard";
import { adminOverview } from "@/features/admin/queries";

export default async function AdminPage() {
  return <AdminDashboard data={await adminOverview()} />;
}
