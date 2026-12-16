// Draws Nannos' screen face on a 2D canvas. Used by the 3D model (as a texture)
// and by flat UI. The firmware renders the same expressions on the AMOLED.

export type Expression =
  | "idle"
  | "happy"
  | "sad"
  | "surprised"
  | "thinking"
  | "smug"
  | "angry"
  | "sleepy"
  | "love"
  | "wink"
  | "lookDown";

export const EXPRESSIONS: Expression[] = [
  "idle",
  "happy",
  "sad",
  "surprised",
  "thinking",
  "smug",
  "angry",
  "sleepy",
  "love",
  "wink",
  "lookDown",
];

export type FaceState = {
  style: string; // round | pill | pixel | sleepy | star | heart
  color: string; // hex
  expression: Expression;
  lookX: number; // -1..1
  lookY: number; // -1..1
  blink: number; // 0 open .. 1 closed
};

function heart(ctx: CanvasRenderingContext2D, x: number, y: number, s: number) {
  ctx.beginPath();
  ctx.moveTo(x, y + s * 0.35);
  ctx.bezierCurveTo(x - s * 1.1, y - s * 0.35, x - s * 0.45, y - s * 1.05, x, y - s * 0.45);
  ctx.bezierCurveTo(x + s * 0.45, y - s * 1.05, x + s * 1.1, y - s * 0.35, x, y + s * 0.35);
  ctx.fill();
}

function star(ctx: CanvasRenderingContext2D, x: number, y: number, r: number) {
  ctx.beginPath();
  for (let i = 0; i < 10; i++) {
    const a = (Math.PI / 5) * i - Math.PI / 2;
    const rr = i % 2 ? r * 0.45 : r;
    ctx.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr);
  }
  ctx.closePath();
  ctx.fill();
}

function roundRect(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  const rr = Math.max(0, Math.min(r, w / 2, h / 2));
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, rr);
  ctx.fill();
}

/** Draw one eye at (x, y). `side` is -1 for left, 1 for right. */
function eye(ctx: CanvasRenderingContext2D, f: FaceState, x: number, y: number, s: number, side: number) {
  const e = f.expression;
  const open = 1 - f.blink;
  ctx.lineCap = "round";
  ctx.lineWidth = s * 0.28;
  ctx.strokeStyle = f.color;

  // Expressions that replace the eye shape entirely.
  if (e === "happy" || (e === "wink" && side === 1)) {
    ctx.beginPath();
    ctx.arc(x, y + s * 0.25, s * 0.6, Math.PI * 1.15, Math.PI * 1.85);
    ctx.stroke();
    return;
  }
  if (e === "love") return heart(ctx, x, y + s * 0.1, s * 1.05);
  if (e === "sleepy" || (f.style === "sleepy" && e === "idle" && open < 0.95)) {
    ctx.beginPath();
    ctx.moveTo(x - s * 0.55, y + s * 0.1);
    ctx.quadraticCurveTo(x, y + s * 0.45, x + s * 0.55, y + s * 0.1);
    ctx.stroke();
    return;
  }

  let w = s * 1.0;
  let h = s * 1.25;
  if (e === "surprised") {
    w *= 1.2;
    h *= 1.25;
  }
  h *= Math.max(0.08, open);

  ctx.save();
  if (e === "angry" || e === "sad") {
    // Slanted lid cut by clipping a triangle off the top.
    ctx.beginPath();
    const tilt = (e === "angry" ? 1 : -1) * side;
    ctx.moveTo(x - w, y - h + tilt * s * 0.55);
    ctx.lineTo(x + w, y - h - tilt * s * 0.55);
    ctx.lineTo(x + w, y + h * 2);
    ctx.lineTo(x - w, y + h * 2);
    ctx.closePath();
    ctx.clip();
  }
  if (e === "smug") {
    ctx.beginPath();
    ctx.rect(x - w, y - h * 0.1, w * 2, h * 2);
    ctx.clip();
  }

  switch (f.style) {
    case "pill":
      roundRect(ctx, x - w * 0.42, y - h * 0.55, w * 0.84, h * 1.1, w * 0.42);
      break;
    case "pixel": {
      const p = s * 0.28;
      const cols = 3;
      const rows = Math.max(1, Math.round(4 * open));
      for (let i = 0; i < cols; i++)
        for (let j = 0; j < rows; j++)
          ctx.fillRect(x - p * 1.5 + i * p + 1, y - (rows * p) / 2 + j * p + 1, p - 2, p - 2);
      break;
    }
    case "star":
      if (open > 0.5) star(ctx, x, y, s * 0.75);
      else roundRect(ctx, x - w / 2, y - h / 2, w, h, w / 2);
      break;
    case "heart":
      if (open > 0.5) heart(ctx, x, y + s * 0.15, s * 0.95);
      else roundRect(ctx, x - w / 2, y - h / 2, w, h, w / 2);
      break;
    default:
      ctx.beginPath();
      ctx.ellipse(x, y, w * 0.5, h * 0.5, 0, 0, Math.PI * 2);
      ctx.fill();
  }
  ctx.restore();

  // Little highlight sparkle for a cute look.
  if (open > 0.6 && (f.style === "round" || f.style === "pill") && e !== "smug") {
    ctx.save();
    ctx.globalAlpha = 0.85;
    ctx.fillStyle = "#ffffff";
    ctx.shadowBlur = 0;
    ctx.beginPath();
    ctx.arc(x - s * 0.18, y - s * 0.25, s * 0.13, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }
}

export function drawFace(ctx: CanvasRenderingContext2D, size: number, f: FaceState) {
  const c = size / 2;
  ctx.clearRect(0, 0, size, size);
  // AMOLED black disc
  const g = ctx.createRadialGradient(c, c * 0.8, size * 0.05, c, c, c);
  g.addColorStop(0, "#15131c");
  g.addColorStop(1, "#050408");
  ctx.fillStyle = g;
  ctx.beginPath();
  ctx.arc(c, c, c, 0, Math.PI * 2);
  ctx.fill();

  let lx = f.lookX;
  let ly = f.lookY;
  if (f.expression === "thinking") {
    lx = 0.55;
    ly = -0.55;
  }
  if (f.expression === "lookDown") ly = 0.75;

  const s = size * 0.11;
  const gap = size * 0.19;
  const ex = c + lx * size * 0.09;
  const ey = c - size * 0.02 + ly * size * 0.09;

  ctx.fillStyle = f.color;
  ctx.shadowColor = f.color;
  ctx.shadowBlur = size * 0.05;
  eye(ctx, f, ex - gap, ey, s, -1);
  eye(ctx, f, ex + gap, ey, s, 1);

  // Mouth / extras
  ctx.lineWidth = s * 0.18;
  ctx.lineCap = "round";
  const my = ey + size * 0.2;
  ctx.beginPath();
  switch (f.expression) {
    case "happy":
    case "love":
    case "wink":
      ctx.arc(ex, my - s * 0.35, s * 0.5, Math.PI * 0.15, Math.PI * 0.85);
      ctx.stroke();
      break;
    case "sad":
      ctx.arc(ex, my + s * 0.3, s * 0.4, Math.PI * 1.2, Math.PI * 1.8);
      ctx.stroke();
      break;
    case "surprised":
      ctx.ellipse(ex, my, s * 0.22, s * 0.3, 0, 0, Math.PI * 2);
      ctx.stroke();
      break;
    case "smug":
      ctx.moveTo(ex - s * 0.35, my);
      ctx.quadraticCurveTo(ex + s * 0.1, my + s * 0.2, ex + s * 0.45, my - s * 0.2);
      ctx.stroke();
      break;
    case "angry":
      ctx.moveTo(ex - s * 0.35, my + s * 0.1);
      ctx.lineTo(ex + s * 0.35, my + s * 0.1);
      ctx.stroke();
      break;
    case "thinking":
      for (let i = 0; i < 3; i++) {
        ctx.beginPath();
        ctx.arc(ex + size * 0.22 + i * s * 0.45, ey - size * 0.22 - i * s * 0.35, s * (0.1 + i * 0.05), 0, Math.PI * 2);
        ctx.fill();
      }
      break;
    case "sleepy":
      ctx.font = `bold ${s * 0.8}px sans-serif`;
      ctx.fillText("z", ex + size * 0.24, ey - size * 0.2);
      ctx.font = `bold ${s * 0.55}px sans-serif`;
      ctx.fillText("z", ex + size * 0.31, ey - size * 0.28);
      break;
    default:
      break;
  }
  // Blush for happy states
  if (["happy", "love", "wink"].includes(f.expression)) {
    ctx.shadowBlur = 0;
    ctx.globalAlpha = 0.35;
    ctx.fillStyle = "#ff6b8a";
    ctx.beginPath();
    ctx.ellipse(ex - gap - s * 0.3, ey + s * 1.1, s * 0.45, s * 0.22, 0, 0, Math.PI * 2);
    ctx.ellipse(ex + gap + s * 0.3, ey + s * 1.1, s * 0.45, s * 0.22, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.globalAlpha = 1;
  }
  ctx.shadowBlur = 0;
}
