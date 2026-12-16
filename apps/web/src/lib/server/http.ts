export class HttpError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

export const json = (data: unknown, init?: number | ResponseInit) =>
  Response.json(data, typeof init === "number" ? { status: init } : init);

/** Wrap a route handler: HttpError -> JSON error response; anything else -> 500. */
export function handle<A extends unknown[]>(fn: (...args: A) => Promise<Response>) {
  return async (...args: A): Promise<Response> => {
    try {
      return await fn(...args);
    } catch (e) {
      if (e instanceof HttpError) return json({ error: e.message }, e.status);
      console.error(e);
      return json({ error: "Something went wrong" }, 500);
    }
  };
}

export async function body<T = Record<string, unknown>>(req: Request): Promise<T> {
  try {
    return (await req.json()) as T;
  } catch {
    throw new HttpError(400, "Invalid JSON body");
  }
}

export function str(v: unknown, field: string, { min = 1, max = 200, optional = false } = {}): string {
  if (v === undefined || v === null || v === "") {
    if (optional) return "";
    throw new HttpError(400, `${field} is required`);
  }
  if (typeof v !== "string") throw new HttpError(400, `${field} must be text`);
  const s = v.trim();
  if (s.length < min) throw new HttpError(400, `${field} is too short`);
  if (s.length > max) throw new HttpError(400, `${field} is too long`);
  return s;
}

export function email(v: unknown): string {
  const s = str(v, "Email", { max: 254 }).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(s)) throw new HttpError(400, "Email looks invalid");
  return s;
}

export function password(v: unknown): string {
  if (typeof v !== "string" || v.length < 8) throw new HttpError(400, "Password must be at least 8 characters");
  if (v.length > 200) throw new HttpError(400, "Password is too long");
  return v;
}
