"use client";

import { Bot, LayoutDashboard, Package, Palette, Settings } from "lucide-react";
import { DashShell, type NavItem } from "@/components/dash/shell";

const nav: NavItem[] = [
  { href: "/account", label: "Overview", icon: LayoutDashboard, exact: true },
  { href: "/account/orders", label: "Orders", icon: Package },
  { href: "/account/devices", label: "My Nannos", icon: Bot },
  { href: "/account/designs", label: "Saved designs", icon: Palette },
  { href: "/account/settings", label: "Settings", icon: Settings },
];

export default function AccountLayout({ children }: { children: React.ReactNode }) {
  return (
    <DashShell nav={nav} role="customer" title="Account">
      {children}
    </DashShell>
  );
}
