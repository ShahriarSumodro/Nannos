import type { MetadataRoute } from "next";

const BASE = "https://nannos-web.noteeveryday.workers.dev";

export default function sitemap(): MetadataRoute.Sitemap {
  return ["", "/features", "/games", "/customize", "/app", "/specs", "/faq", "/about", "/contact"].map((p) => ({
    url: BASE + p,
    changeFrequency: "weekly",
    priority: p === "" ? 1 : 0.7,
  }));
}
