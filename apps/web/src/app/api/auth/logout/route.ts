import { destroySession } from "@/lib/server/auth";
import { handle, json } from "@/lib/server/http";

export const POST = handle(async (req: Request) => {
  await destroySession(req);
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
