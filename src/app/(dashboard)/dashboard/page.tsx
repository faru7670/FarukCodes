"use client";

import { createClient } from "@/lib/supabase/client";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { motion } from "framer-motion";
import { Shield, LogOut, Laptop, CheckCircle2, User, Key } from "lucide-react";

export default function DashboardPage() {
  const router = useRouter();
  const supabase = createClient();
  const [user, setUser] = useState<any>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function fetchUser() {
      const { data: { user } } = await supabase.auth.getUser();
      setUser(user);
      setLoading(false);
    }
    fetchUser();
  }, [supabase]);

  const handleSignOut = async () => {
    // We send a POST request to our secure logout handler
    const res = await fetch("/api/auth/logout", {
      method: "POST",
    });
    if (res.ok || res.redirected) {
      router.push("/login");
      router.refresh();
    }
  };

  if (loading) {
    return (
      <div className="min-h-screen bg-[#09090b] flex items-center justify-center">
        <span className="w-8 h-8 border-4 border-indigo-500/30 border-t-indigo-500 rounded-full animate-spin" />
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-[#09090b] py-8 px-4 sm:px-6 lg:px-8 relative">
      <div className="absolute inset-0 radial-glow pointer-events-none z-0" />

      <div className="max-w-4xl mx-auto relative z-10 space-y-6">
        {/* Header */}
        <header className="flex justify-between items-center pb-6 border-b border-white/5">
          <div>
            <h1 className="text-3xl font-extrabold tracking-tight text-white">
              FarukCodes
            </h1>
            <p className="text-sm text-muted-foreground mt-0.5">
              Secure Session Control Panel
            </p>
          </div>
          <button
            onClick={handleSignOut}
            className="py-2.5 px-4 rounded-lg bg-white/[0.04] hover:bg-white/[0.08] border border-white/10 hover:border-white/20 transition-all text-xs font-semibold text-white flex items-center gap-2"
          >
            <LogOut className="w-3.5 h-3.5" />
            <span>Sign Out</span>
          </button>
        </header>

        {/* Info Grid */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {/* Card 1: User Profile */}
          <motion.div
            initial={{ opacity: 0, y: 15 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.4 }}
            className="glass-card rounded-xl p-6 flex flex-col justify-between"
          >
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-lg bg-indigo-500/10 text-indigo-400">
                <User className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-sm font-semibold text-white">Profile</h3>
                <p className="text-xs text-muted-foreground">Account Owner</p>
              </div>
            </div>
            <div className="mt-4 pt-4 border-t border-white/5 space-y-1">
              <span className="text-xs text-muted-foreground">Email Address</span>
              <p className="text-sm font-medium text-white truncate">
                {user?.email}
              </p>
            </div>
          </motion.div>

          {/* Card 2: Security Credentials */}
          <motion.div
            initial={{ opacity: 0, y: 15 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.4, delay: 0.1 }}
            className="glass-card rounded-xl p-6 flex flex-col justify-between"
          >
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-lg bg-emerald-500/10 text-emerald-400">
                <Shield className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-sm font-semibold text-white">Security</h3>
                <p className="text-xs text-muted-foreground">Role Permissions</p>
              </div>
            </div>
            <div className="mt-4 pt-4 border-t border-white/5 space-y-1">
              <span className="text-xs text-muted-foreground">System Level</span>
              <p className="text-sm font-medium text-emerald-400 flex items-center gap-1.5">
                <CheckCircle2 className="w-4 h-4" />
                <span>Student Level Access</span>
              </p>
            </div>
          </motion.div>

          {/* Card 3: Session Tracking */}
          <motion.div
            initial={{ opacity: 0, y: 15 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.4, delay: 0.2 }}
            className="glass-card rounded-xl p-6 flex flex-col justify-between"
          >
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-lg bg-indigo-500/10 text-indigo-400">
                <Laptop className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-sm font-semibold text-white">Active Device</h3>
                <p className="text-xs text-muted-foreground">Concurrency Gate</p>
              </div>
            </div>
            <div className="mt-4 pt-4 border-t border-white/5 space-y-1">
              <span className="text-xs text-muted-foreground">Active Session</span>
              <p className="text-sm font-medium text-white flex items-center gap-1.5">
                <span className="relative flex h-2 w-2">
                  <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                  <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
                </span>
                <span>Single Device Connected</span>
              </p>
            </div>
          </motion.div>
        </div>

        {/* Welcome Dashboard Notification Banner */}
        <motion.div
          initial={{ opacity: 0, scale: 0.98 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ duration: 0.5, delay: 0.3 }}
          className="glass-card rounded-2xl p-8 border border-indigo-500/10 text-center relative overflow-hidden"
        >
          <div className="absolute top-0 right-0 w-64 h-64 bg-indigo-500/5 rounded-full blur-3xl pointer-events-none" />
          <h2 className="text-2xl font-bold text-white mb-2">
            Secure Endpoint Accessed Successfully
          </h2>
          <p className="text-sm text-muted-foreground max-w-lg mx-auto mb-6">
            FarukCodes is locked by active session verification constraints. Try opening this page inside another web browser window or incognito session to verify that this session is automatically invalidated and logged out instantly!
          </p>

          <div className="flex justify-center gap-4">
            <div className="px-4 py-2 rounded-lg bg-white/[0.02] border border-white/5 text-xs text-muted-foreground flex items-center gap-2">
              <Key className="w-3.5 h-3.5" />
              <span>Token: supabase.auth.jwt</span>
            </div>
            <div className="px-4 py-2 rounded-lg bg-white/[0.02] border border-white/5 text-xs text-muted-foreground flex items-center gap-2">
              <Shield className="w-3.5 h-3.5" />
              <span>Policies: RLS enabled</span>
            </div>
          </div>
        </motion.div>
      </div>
    </div>
  );
}
