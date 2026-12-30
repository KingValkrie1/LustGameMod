import { AdminDashboard, type AdminDashboardData } from "@/components/admin/admin-dashboard";
import { AdminNav } from "@/components/admin/admin-nav";

const sampleOverview: AdminDashboardData = {
  users: 1248,
  activeUsers: 1191,
  bannedUsers: 57,
  licenses: 642,
  activeLicenses: 581,
  revokedLicenses: 61,
  personalKeys: 412,
  universalKeys: 230,
  admins: 4,
  videos: 84,
  games: 19,
  views: 127439,
  likes: 7261,
  comments: 1820,
  downloads: 9602,
  systemStatus: "operational",
  topVideos: [
    { title: "Moonlit Run · Episode 04", views: 18420 },
    { title: "Behind the Crimson Gate", views: 15302 },
    { title: "The Last Save Point", views: 12118 },
    { title: "A Quiet Room in Neon City", views: 9804 },
    { title: "Dungeons After Dark", views: 8751 },
  ],
};

export default function AdminPreviewPage() {
  return (
    <div className="admin-shell min-h-screen px-3 pb-8 sm:px-5">
      <div className="mx-auto grid max-w-[1800px] gap-3 lg:grid-cols-[250px_minmax(0,1fr)] lg:gap-5">
        <AdminNav profile={{ role: "super_admin" }} />
        <AdminDashboard data={sampleOverview} preview />
      </div>
    </div>
  );
}
