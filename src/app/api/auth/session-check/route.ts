import { createClient } from "@/lib/supabase/server";
import { NextResponse } from "next/server";

export async function GET() {
  const supabase = createClient();
  const { data: { session } } = await supabase.auth.getSession();

  if (!session) {
    return NextResponse.json({ active: false }, { status: 401 });
  }

  // Check if this session is marked active inside device_tracking
  const { data, error } = await supabase
    .from("device_tracking")
    .select("is_active")
    .eq("session_id", session.id)
    .single();

  if (error || !data || !data.is_active) {
    // Session is deleted/invalidated
    await supabase.auth.signOut();
    return NextResponse.json({ active: false }, { status: 401 });
  }

  return NextResponse.json({ active: true });
}
