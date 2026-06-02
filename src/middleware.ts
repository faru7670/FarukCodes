import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";

export async function middleware(request: NextRequest) {
  const { pathname, origin } = request.nextUrl;

  // Paths requiring active sessions (protected paths)
  const isProtectedRoute = pathname.startsWith("/dashboard") ||
                           pathname.startsWith("/exams") ||
                           pathname.startsWith("/tests") ||
                           pathname.startsWith("/resources") ||
                           pathname.startsWith("/pyqs") ||
                           pathname.startsWith("/coding") ||
                           pathname.startsWith("/placement") ||
                           pathname.startsWith("/admin");

  const isAuthRoute = pathname.startsWith("/login") ||
                      pathname.startsWith("/register") ||
                      pathname.startsWith("/forgot-password") ||
                      pathname.startsWith("/reset-password");

  // Create response
  let response = NextResponse.next({
    request,
  });

  const supabase = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() {
          return request.cookies.getAll();
        },
        setAll(cookiesToSet) {
          cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value));
          response = NextResponse.next({
            request,
          });
          cookiesToSet.forEach(({ name, value, options }) =>
            response.cookies.set(name, value, options)
          );
        },
      },
    }
  );

  // Refresh cookie session
  const { data: { session } } = await supabase.auth.getSession();

  if (isProtectedRoute) {
    if (!session) {
      // Direct redirect to login if no session is present
      return NextResponse.redirect(`${origin}/login`);
    }

    // Enforce SINGLE ACTIVE SESSION check
    // Query device_tracking for this session ID
    const { data: tracking, error } = await supabase
      .from("device_tracking")
      .select("is_active")
      .eq("session_id", session.id)
      .single();

    if (error || !tracking || !tracking.is_active) {
      // This device session was invalidated by a new login!
      // Invalidate cookies & signout
      const redirectResponse = NextResponse.redirect(`${origin}/login?reason=multi_device`);
      
      // Invalidate cookie states
      const projId = process.env.NEXT_PUBLIC_SUPABASE_URL!.split("//")[1].split(".")[0];
      redirectResponse.cookies.delete(`sb-${projId}-auth-token`);
      redirectResponse.cookies.delete("sb-access-token");
      redirectResponse.cookies.delete("sb-refresh-token");

      return redirectResponse;
    }
  }

  if (isAuthRoute && session) {
    // If logged in, redirect to dashboard
    return NextResponse.redirect(`${origin}/dashboard`);
  }

  return response;
}

export const config = {
  matcher: [
    "/((?!_next/static|_next/image|favicon.ico|icons|offline|manifest.json|api/auth/callback).*)",
  ],
};
