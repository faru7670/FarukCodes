import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "FarukCodes - Premium Educational Ecosystem",
  description: "Complete preparation engine for competitive exams, mock tests, and placement tracks.",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="antialiased min-h-screen bg-[#09090b]">
        <div className="fixed inset-0 radial-glow pointer-events-none z-0" />
        <main className="relative z-10 min-h-screen flex flex-col justify-between">
          {children}
        </main>
      </body>
    </html>
  );
}
