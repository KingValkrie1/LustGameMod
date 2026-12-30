import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";
import type { Database } from "@/lib/database.types";

export async function middleware(request: NextRequest) {
  const response = NextResponse.next({ request });
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !anonKey) return response;
  const supabase = createServerClient<Database>(url, anonKey, {
    cookies: {
      getAll: () => request.cookies.getAll(),
      setAll: (cookies) => cookies.forEach(({ name, value, options }) => {
        request.cookies.set(name, value);
        response.cookies.set(name, value, options);
      }),
    },
  });
  const { data: { user } } = await supabase.auth.getUser();
  const { data: maintenance } = await supabase.rpc("public_maintenance_mode");
  const pathname = request.nextUrl.pathname;
  const allowedDuringMaintenance = pathname === "/maintenance" || pathname.startsWith("/auth/") || pathname === "/login" || pathname === "/signup" || pathname === "/admin-verify";
  if (maintenance && !allowedDuringMaintenance) {
    let admin = false;
    if (user) {
      const { data } = await supabase.rpc("has_admin_permission", { permission_code: "dashboard.view" });
      admin = Boolean(data);
    }
    if (!admin) return NextResponse.redirect(new URL("/maintenance", request.url));
  }
  return response;
}

export const config = {
  runtime: "nodejs",
  matcher: ["/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)"],
};
