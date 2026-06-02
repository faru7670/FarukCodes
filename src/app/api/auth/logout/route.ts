import { createClient } from "@/lib/supabase/server";
import { NextResponse } from "next/server";

export async function POST(request: Request) {
  const supabase = createClient();
  const { data: { session } } = await supabase.auth.getSession();

  if (session) {
    // Mark current session as inactive in device_tracking
    await supabase
      .from("device_tracking")
      .update({ is_active: false })
      .eq("session_id", session.id);

    // Call Supabase signOut
    await supabase.auth.signOut();
  }

  const { origin } = new URL(request.url);
  return NextResponse.redirect(`${origin}/login`, { status: 303 });
}
