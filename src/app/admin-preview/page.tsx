import { AdminDashboard, type AdminDashboardData } from "@/components/admin/admin-dashboard";
import { AdminNav } from "@/components/admin/admin-nav";

const emptyOverview: AdminDashboardData = {
  users: 0,
  activeUsers: 0,
  bannedUsers: 0,
  licenses: 0,
  activeLicenses: 0,
  revokedLicenses: 0,
  personalKeys: 0,
  universalKeys: 0,
  admins: 0,
  videos: 0,
  games: 0,
  views: 0,
  likes: 0,
  comments: 0,
  downloads: 0,
  systemStatus: "unavailable",
  topVideos: [],
};

export default function AdminPreviewPage() {
  return (
    <div className="admin-shell min-h-screen px-3 pb-8 sm:px-5">
      <div className="mx-auto grid max-w-[1800px] gap-3 lg:grid-cols-[250px_minmax(0,1fr)] lg:gap-5">
        <AdminNav profile={{ role: "super_admin" }} preview />
        <AdminDashboard data={emptyOverview} preview />
      </div>
    </div>
  );
}
