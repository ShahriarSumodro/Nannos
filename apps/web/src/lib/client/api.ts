"use client";

import { useCallback, useEffect, useState } from "react";

export type Me = { id: string; email: string; name: string; role: "customer" | "admin"; phone: string | null; createdAt: number };

export async function api<T = unknown>(path: string, init?: RequestInit & { json?: unknown }): Promise<T> {
  const res = await fetch(path, {
    ...init,
    headers: { "content-type": "application/json", ...(init?.headers ?? {}) },
    body: init?.json !== undefined ? JSON.stringify(init.json) : init?.body,
    credentials: "same-origin",
  });
  const data = (await res.json().catch(() => ({}))) as { error?: string };
  if (!res.ok) throw new Error(data.error ?? `Request failed (${res.status})`);
  return data as T;
}

/** Fetch JSON with loading/error state and a reload function. */
export function useApi<T>(path: string | null) {
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(!!path);
  const load = useCallback(async () => {
    if (!path) return;
    setLoading(true);
    try {
      setData(await api<T>(path));
      setError(null);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setLoading(false);
    }
  }, [path]);
  useEffect(() => {
    load();
  }, [load]);
  return { data, error, loading, reload: load, setData };
}

let meCache: Promise<Me | null> | null = null;
export function fetchMe(force = false) {
  if (!meCache || force) meCache = api<{ user: Me | null }>("/api/auth/me").then((r) => r.user).catch(() => null);
  return meCache;
}

export function useMe() {
  const [me, setMe] = useState<Me | null | undefined>(undefined);
  useEffect(() => {
    fetchMe().then(setMe);
  }, []);
  return me;
}

export async function signOut() {
  await api("/api/auth/logout", { method: "POST" }).catch(() => {});
  meCache = null;
  window.location.href = "/";
}
