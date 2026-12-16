"use client";

import { Activity, Bot, LayoutDashboard, Package, ShieldCheck, Users } from "lucide-react";
import { DashShell, type NavItem } from "@/components/dash/shell";

const nav: NavItem[] = [
  { href: "/admin", label: "Dashboard", icon: LayoutDashboard, exact: true },
  { href: "/admin/orders", label: "Orders", icon: Package },
  { href: "/admin/users", label: "Customers", icon: Users },
  { href: "/admin/devices", label: "Devices", icon: Bot },
  { href: "/admin/admins", label: "Admins", icon: ShieldCheck },
  { href: "/admin/activity", label: "Activity log", icon: Activity },
];

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  return (
    <DashShell nav={nav} role="admin" title="Admin">
      {children}
    </DashShell>
  );
}
