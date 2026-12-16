// Procedural 3D Nannos built with three.js. Browser only.
// Used by the website (hero, customizer, dashboard) and by /embed/nannos,
// which the Flutter app shows in a WebView.

import * as THREE from "three";
import { RoundedBoxGeometry } from "three/examples/jsm/geometries/RoundedBoxGeometry.js";
import { OrbitControls } from "three/examples/jsm/controls/OrbitControls.js";
import {
  BODY_COLORS,
  EYE_COLORS,
  FABRIC_COLORS,
  HAIR_COLORS,
  hexOf,
  type NannosConfig,
} from "./nannos-config";
import { drawFace, type Expression } from "./nannos-face";

const mat = (hex: string, rough = 0.55, extra: Partial<THREE.MeshStandardMaterialParameters> = {}) =>
  new THREE.MeshStandardMaterial({ color: new THREE.Color(hex), roughness: rough, metalness: 0, ...extra });

const shade = (hex: string, amount: number) => {
  const c = new THREE.Color(hex);
  const hsl = { h: 0, s: 0, l: 0 };
  c.getHSL(hsl);
  c.setHSL(hsl.h, hsl.s, Math.max(0, Math.min(1, hsl.l + amount)));
  return "#" + c.getHexString();
};

function mesh(geo: THREE.BufferGeometry, m: THREE.Material, pos?: [number, number, number], rot?: [number, number, number], scale?: [number, number, number]) {
  const o = new THREE.Mesh(geo, m);
  o.castShadow = true;
  o.receiveShadow = true;
  if (pos) o.position.set(...pos);
  if (rot) o.rotation.set(...rot);
  if (scale) o.scale.set(...scale);
  return o;
}

const HEAD_Y = 1.42;
const HEAD = { w: 1.5, h: 1.2, d: 1.15 };

export class NannosModel {
  root = new THREE.Group();
  head = new THREE.Group();
  private faceCanvas: HTMLCanvasElement;
  private faceCtx: CanvasRenderingContext2D;
  private faceTex: THREE.CanvasTexture;
  private parts = new THREE.Group(); // everything that depends on the config
  private config!: NannosConfig;
  expression: Expression = "idle";
  lookX = 0;
  lookY = 0;
  blink = 0;

  constructor(config: NannosConfig) {
    this.faceCanvas = document.createElement("canvas");
    this.faceCanvas.width = this.faceCanvas.height = 512;
    this.faceCtx = this.faceCanvas.getContext("2d")!;
    this.faceTex = new THREE.CanvasTexture(this.faceCanvas);
    this.faceTex.colorSpace = THREE.SRGBColorSpace;
    this.faceTex.anisotropy = 4;
    this.root.add(this.parts);
    this.setConfig(config);
  }

  setConfig(c: NannosConfig) {
    this.config = c;
    this.parts.traverse((o) => {
      if (o instanceof THREE.Mesh) {
        o.geometry.dispose();
        (Array.isArray(o.material) ? o.material : [o.material]).forEach((m) => m.dispose());
      }
    });
    this.parts.clear();
    this.head = new THREE.Group();
    this.head.position.y = HEAD_Y;
    this.build(c);
    this.parts.add(this.head);
    this.redrawFace();
  }

  redrawFace() {
    drawFace(this.faceCtx, 512, {
      style: this.config.eyes,
      color: hexOf(EYE_COLORS, this.config.eyeColor),
      expression: this.expression,
      lookX: this.lookX,
      lookY: this.lookY,
      blink: this.blink,
    });
    this.faceTex.needsUpdate = true;
  }

  private build(c: NannosConfig) {
    const body = hexOf(BODY_COLORS, c.body);
    const bodyDark = shade(body, -0.12);
    const shell = mat(body, 0.6);
    const shellDark = mat(bodyDark, 0.6);
    const fabric = mat(hexOf(FABRIC_COLORS, c.outfitColor), 0.92);
    const hatFabric = mat(hexOf(FABRIC_COLORS, c.headwearColor), 0.9);
    const accFabric = mat(hexOf(FABRIC_COLORS, c.accessoryColor), 0.85);
    const hairMat = mat(hexOf(HAIR_COLORS, c.hairColor), 0.7);
    const P = this.parts;
    const H = this.head;

    // ---- Base shape -------------------------------------------------------
    for (const x of [-0.28, 0.28]) {
      P.add(mesh(new THREE.SphereGeometry(0.16, 24, 16), shellDark, [x, 0.08, 0.06], undefined, [1.1, 0.5, 1.45]));
    }
    P.add(mesh(new RoundedBoxGeometry(0.95, 0.72, 0.75, 6, 0.24), shell, [0, 0.5, 0]));
    // Belly button light
    P.add(mesh(new THREE.CircleGeometry(0.045, 24), new THREE.MeshBasicMaterial({ color: hexOf(EYE_COLORS, c.eyeColor) }), [0, 0.42, 0.376]));
    const armGeo = new THREE.CapsuleGeometry(0.085, 0.26, 6, 16);
    for (const side of [-1, 1]) {
      P.add(mesh(armGeo, shell, [side * 0.55, 0.47, 0.02], [0, 0, side * 0.38]));
    }

    // Head
    H.add(mesh(new RoundedBoxGeometry(HEAD.w, HEAD.h, HEAD.d, 8, 0.26), shell));
    // Screen bezel + face
    H.add(mesh(new THREE.CylinderGeometry(0.5, 0.5, 0.06, 64), mat("#141219", 0.25), [0, -0.02, HEAD.d / 2 - 0.005], [Math.PI / 2, 0, 0]));
    const face = new THREE.Mesh(new THREE.CircleGeometry(0.45, 64), new THREE.MeshBasicMaterial({ map: this.faceTex, toneMapped: false }));
    face.position.set(0, -0.02, HEAD.d / 2 + 0.027);
    H.add(face);
    // Glass shine
    const glass = new THREE.Mesh(
      new THREE.CircleGeometry(0.45, 64),
      new THREE.MeshPhysicalMaterial({ color: "#ffffff", transparent: true, opacity: 0.06, roughness: 0.05, clearcoat: 1 }),
    );
    glass.position.set(0, -0.02, HEAD.d / 2 + 0.03);
    H.add(glass);
    // Side ear pods (hidden by headphones)
    if (c.headwear !== "headphones") {
      for (const side of [-1, 1]) {
        H.add(mesh(new THREE.CylinderGeometry(0.17, 0.17, 0.1, 32), shellDark, [side * (HEAD.w / 2 + 0.03), 0, 0], [0, 0, Math.PI / 2]));
      }
    }

    // ---- Outfit ------------------------------------------------------------
    const sleeve = (long: boolean) => {
      for (const side of [-1, 1]) {
        const len = long ? 0.3 : 0.1;
        const s = mesh(new THREE.CapsuleGeometry(0.105, len, 6, 16), fabric, [0, 0, 0]);
        // Place along the arm, starting at the shoulder.
        const g = new THREE.Group();
        g.position.set(side * 0.55, 0.47, 0.02);
        g.rotation.z = side * 0.38;
        s.position.y = long ? 0.0 : 0.11;
        g.add(s);
        P.add(g);
      }
    };
    switch (c.outfit) {
      case "tshirt":
        P.add(mesh(new RoundedBoxGeometry(1.0, 0.55, 0.8, 6, 0.24), fabric, [0, 0.6, 0]));
        sleeve(false);
        break;
      case "hoodie": {
        P.add(mesh(new RoundedBoxGeometry(1.01, 0.7, 0.81, 6, 0.25), fabric, [0, 0.51, 0]));
        sleeve(true);
        // Hood resting behind the neck
        P.add(mesh(new THREE.TorusGeometry(0.42, 0.15, 16, 48), fabric, [0, 0.86, -0.12], [Math.PI / 2.3, 0, 0], [1.15, 1, 1]));
        // Pocket and strings
        P.add(mesh(new RoundedBoxGeometry(0.5, 0.18, 0.04, 3, 0.02), mat(shade(hexOf(FABRIC_COLORS, c.outfitColor), -0.08), 0.95), [0, 0.36, 0.405]));
        for (const x of [-0.12, 0.12]) P.add(mesh(new THREE.CylinderGeometry(0.014, 0.014, 0.22, 8), mat("#f4f1ea", 0.8), [x, 0.72, 0.415]));
        break;
      }
      case "scarf":
        P.add(mesh(new THREE.TorusGeometry(0.4, 0.1, 16, 48), fabric, [0, 0.83, 0], [Math.PI / 2, 0, 0], [1.15, 1, 1]));
        P.add(mesh(new RoundedBoxGeometry(0.16, 0.36, 0.06, 3, 0.03), fabric, [0.22, 0.64, 0.41], [0.05, 0, 0.12]));
        break;
      case "overalls":
        P.add(mesh(new RoundedBoxGeometry(1.0, 0.42, 0.8, 6, 0.2), fabric, [0, 0.36, 0]));
        P.add(mesh(new RoundedBoxGeometry(0.46, 0.3, 0.05, 3, 0.03), fabric, [0, 0.62, 0.385]));
        for (const x of [-0.2, 0.2]) {
          P.add(mesh(new THREE.BoxGeometry(0.07, 0.3, 0.03), fabric, [x, 0.78, 0.37]));
          P.add(mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.02, 16), mat("#e7c25b", 0.3, { metalness: 0.6 }), [x, 0.72, 0.41], [Math.PI / 2, 0, 0]));
        }
        break;
    }

    // ---- Hair (head-local, top of head at y = 0.6) ---------------------------
    const top = HEAD.h / 2;
    switch (c.hair) {
      case "tuft":
        [[-0.06, 0.18, -0.25], [0.04, 0.24, 0], [0.12, 0.17, 0.3]].forEach(([x, h, rz]) =>
          H.add(mesh(new THREE.ConeGeometry(0.07, h, 16), hairMat, [x, top + h / 2 - 0.02, 0.05], [0, 0, rz])),
        );
        break;
      case "swoop":
        H.add(mesh(new THREE.SphereGeometry(0.34, 24, 16), hairMat, [0.15, top - 0.02, 0.18], [0.2, 0, -0.35], [1.4, 0.45, 1.0]));
        break;
      case "spiky":
        for (let i = 0; i < 7; i++) {
          const a = (i / 7) * Math.PI * 2;
          H.add(mesh(new THREE.ConeGeometry(0.08, 0.24, 12), hairMat, [Math.cos(a) * 0.3, top + 0.08, Math.sin(a) * 0.25], [Math.sin(a) * 0.5, 0, -Math.cos(a) * 0.5]));
        }
        H.add(mesh(new THREE.ConeGeometry(0.09, 0.3, 12), hairMat, [0, top + 0.12, 0]));
        break;
      case "bun":
        H.add(mesh(new THREE.SphereGeometry(0.2, 24, 16), hairMat, [0, top + 0.16, -0.08]));
        H.add(mesh(new THREE.TorusGeometry(0.13, 0.03, 8, 24), mat(hexOf(FABRIC_COLORS, c.headwearColor), 0.8), [0, top + 0.03, -0.08], [Math.PI / 2, 0, 0]));
        break;
    }

    // ---- Headwear ------------------------------------------------------------
    switch (c.headwear) {
      case "headband":
        H.add(mesh(new RoundedBoxGeometry(HEAD.w + 0.04, 0.13, HEAD.d + 0.04, 4, 0.06), hatFabric, [0, top - 0.16, 0]));
        H.add(mesh(new THREE.SphereGeometry(0.1, 16, 12), hatFabric, [0.62, top - 0.06, 0.4], undefined, [1, 0.6, 0.6]));
        break;
      case "beanie":
        H.add(mesh(new THREE.SphereGeometry(0.66, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), hatFabric, [0, top - 0.12, 0], undefined, [1.18, 0.62, 0.92]));
        H.add(mesh(new RoundedBoxGeometry(HEAD.w + 0.06, 0.17, HEAD.d + 0.06, 4, 0.08), mat(shade(hexOf(FABRIC_COLORS, c.headwearColor), -0.08), 0.95), [0, top - 0.12, 0]));
        H.add(mesh(new THREE.IcosahedronGeometry(0.13, 2), mat("#f7f4ee", 1), [0, top + 0.33, 0]));
        break;
      case "cap":
        H.add(mesh(new THREE.SphereGeometry(0.66, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), hatFabric, [0, top - 0.08, -0.02], undefined, [1.16, 0.5, 0.9]));
        H.add(mesh(new THREE.CylinderGeometry(0.42, 0.42, 0.03, 32, 1, false, -Math.PI / 2, Math.PI), hatFabric, [0, top - 0.06, 0.42], [0.12, 0, 0], [1.2, 1, 0.9]));
        H.add(mesh(new THREE.SphereGeometry(0.05, 12, 8), hatFabric, [0, top + 0.25, -0.02]));
        break;
      case "headphones": {
        const band = mesh(new THREE.TorusGeometry(0.82, 0.05, 12, 48, Math.PI), hatFabric, [0, 0.0, 0]);
        band.scale.set(1, 0.85, 1);
        H.add(band);
        for (const side of [-1, 1]) {
          H.add(mesh(new THREE.CylinderGeometry(0.24, 0.24, 0.14, 32), hatFabric, [side * 0.82, 0, 0], [0, 0, Math.PI / 2]));
          H.add(mesh(new THREE.CylinderGeometry(0.15, 0.15, 0.02, 32), mat(hexOf(EYE_COLORS, c.eyeColor), 0.4, { emissive: hexOf(EYE_COLORS, c.eyeColor), emissiveIntensity: 0.4 }), [side * 0.9, 0, 0], [0, 0, Math.PI / 2]));
        }
        break;
      }
      case "antenna":
        H.add(mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.32, 12), mat("#2b2833", 0.4), [0.25, top + 0.16, 0]));
        H.add(mesh(new THREE.SphereGeometry(0.075, 16, 12), new THREE.MeshStandardMaterial({ color: hexOf(EYE_COLORS, c.eyeColor), emissive: hexOf(EYE_COLORS, c.eyeColor), emissiveIntensity: 1.2 }), [0.25, top + 0.36, 0]));
        break;
      case "catears":
        for (const side of [-1, 1]) {
          H.add(mesh(new THREE.ConeGeometry(0.19, 0.3, 4), hatFabric, [side * 0.45, top + 0.1, 0], [0, Math.PI / 4, side * -0.25]));
          H.add(mesh(new THREE.ConeGeometry(0.1, 0.18, 4), mat("#f7b2c8", 0.8), [side * 0.45, top + 0.08, 0.09], [0, Math.PI / 4, side * -0.25]));
        }
        break;
      case "sprout": {
        const leaf = mat("#59b36a", 0.6);
        H.add(mesh(new THREE.CylinderGeometry(0.022, 0.03, 0.24, 10), mat("#4a8f55", 0.6), [0, top + 0.12, 0]));
        H.add(mesh(new THREE.SphereGeometry(0.14, 16, 12), leaf, [-0.14, top + 0.25, 0], [0, 0, 0.6], [1.3, 0.35, 0.8]));
        H.add(mesh(new THREE.SphereGeometry(0.14, 16, 12), leaf, [0.14, top + 0.27, 0], [0, 0, -0.6], [1.3, 0.35, 0.8]));
        break;
      }
    }

    // ---- Accessories ---------------------------------------------------------
    switch (c.accessory) {
      case "backpack":
        P.add(mesh(new RoundedBoxGeometry(0.7, 0.6, 0.3, 5, 0.12), accFabric, [0, 0.55, -0.5]));
        P.add(mesh(new RoundedBoxGeometry(0.5, 0.22, 0.1, 3, 0.05), mat(shade(hexOf(FABRIC_COLORS, c.accessoryColor), -0.1), 0.9), [0, 0.42, -0.68]));
        for (const x of [-0.3, 0.3]) P.add(mesh(new THREE.BoxGeometry(0.08, 0.55, 0.06), accFabric, [x, 0.56, 0.39]));
        break;
      case "bowtie":
        for (const side of [-1, 1])
          P.add(mesh(new THREE.ConeGeometry(0.09, 0.16, 4), accFabric, [side * 0.08, 0.8, 0.4], [0, 0, side * Math.PI / 2]));
        P.add(mesh(new THREE.SphereGeometry(0.04, 12, 8), accFabric, [0, 0.8, 0.41]));
        break;
      case "glasses": {
        const frame = mat("#1e1b26", 0.3);
        for (const x of [-0.19, 0.19]) H.add(mesh(new THREE.TorusGeometry(0.15, 0.022, 10, 32), frame, [x, 0.0, HEAD.d / 2 + 0.07]));
        H.add(mesh(new THREE.CylinderGeometry(0.015, 0.015, 0.1, 8), frame, [0, 0.02, HEAD.d / 2 + 0.07], [0, 0, Math.PI / 2]));
        break;
      }
      case "cape": {
        const cape = new THREE.CylinderGeometry(0.45, 0.62, 0.8, 32, 1, true, Math.PI * 0.62, Math.PI * 0.76);
        const m = mat(hexOf(FABRIC_COLORS, c.accessoryColor), 0.85, { side: THREE.DoubleSide });
        P.add(mesh(cape, m, [0, 0.46, -0.02]));
        P.add(mesh(new THREE.TorusGeometry(0.38, 0.04, 8, 32), m, [0, 0.86, 0], [Math.PI / 2, 0, 0], [1.15, 1, 1]));
        break;
      }
    }
  }

  dispose() {
    this.parts.traverse((o) => {
      if (o instanceof THREE.Mesh) {
        o.geometry.dispose();
        (Array.isArray(o.material) ? o.material : [o.material]).forEach((m) => m.dispose());
      }
    });
    this.faceTex.dispose();
  }
}

export type ViewerOptions = {
  controls?: boolean; // orbit with mouse/touch
  autoRotate?: boolean;
  followPointer?: boolean; // eyes and head follow the cursor
  zoom?: boolean;
  cameraDistance?: number;
};

/** Self-contained renderer: mount into a div, call dispose() on unmount. */
export class NannosViewer {
  readonly model: NannosModel;
  private renderer: THREE.WebGLRenderer;
  private scene = new THREE.Scene();
  private camera: THREE.PerspectiveCamera;
  private controls?: OrbitControls;
  private raf = 0;
  private ro: ResizeObserver;
  private clock = new THREE.Clock();
  private nextBlink = 2;
  private targetLook = new THREE.Vector2();
  private reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  private visible = true;
  private io: IntersectionObserver;
  private onPointer = (e: PointerEvent) => {
    const r = this.el.getBoundingClientRect();
    const x = ((e.clientX - (r.left + r.width / 2)) / (window.innerWidth / 2));
    const y = ((e.clientY - (r.top + r.height * 0.35)) / (window.innerHeight / 2));
    this.targetLook.set(Math.max(-1, Math.min(1, x)), Math.max(-1, Math.min(1, y)));
  };
  private bounce = 0;

  constructor(private el: HTMLElement, config: NannosConfig, private opts: ViewerOptions = {}) {
    this.renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, powerPreference: "high-performance" });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.05;
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.domElement.style.display = "block";
    this.renderer.domElement.style.touchAction = opts.controls ? "none" : "auto";
    el.appendChild(this.renderer.domElement);

    this.camera = new THREE.PerspectiveCamera(30, 1, 0.1, 50);
    const d = opts.cameraDistance ?? 6.4;
    this.camera.position.set(d * 0.35, 1.7, d);

    // Lighting: soft studio setup
    this.scene.add(new THREE.HemisphereLight("#fff6ec", "#b9a8d6", 1.6));
    const key = new THREE.DirectionalLight("#ffffff", 2.4);
    key.position.set(3, 5, 4);
    key.castShadow = true;
    key.shadow.mapSize.set(1024, 1024);
    key.shadow.camera.left = key.shadow.camera.bottom = -2;
    key.shadow.camera.right = key.shadow.camera.top = 2;
    key.shadow.radius = 6;
    key.shadow.bias = -0.0005;
    this.scene.add(key);
    const rim = new THREE.DirectionalLight("#9fd8ff", 1.4);
    rim.position.set(-4, 3, -3);
    this.scene.add(rim);

    const ground = new THREE.Mesh(new THREE.CircleGeometry(3, 48), new THREE.ShadowMaterial({ opacity: 0.16 }));
    ground.rotation.x = -Math.PI / 2;
    ground.receiveShadow = true;
    this.scene.add(ground);

    this.model = new NannosModel(config);
    this.scene.add(this.model.root);

    const target = new THREE.Vector3(0, 1.0, 0);
    this.camera.lookAt(target);
    if (opts.controls) {
      this.controls = new OrbitControls(this.camera, this.renderer.domElement);
      this.controls.target.copy(target);
      this.controls.enableDamping = true;
      this.controls.enablePan = false;
      this.controls.enableZoom = opts.zoom ?? true;
      this.controls.minDistance = 3.5;
      this.controls.maxDistance = 9;
      this.controls.minPolarAngle = Math.PI * 0.2;
      this.controls.maxPolarAngle = Math.PI * 0.55;
      this.controls.autoRotate = !!opts.autoRotate && !this.reduced;
      this.controls.autoRotateSpeed = 1.2;
      this.controls.update();
    }

    this.ro = new ResizeObserver(() => this.resize());
    this.ro.observe(el);
    this.io = new IntersectionObserver(([e]) => {
      this.visible = e.isIntersecting;
      if (this.visible && !this.raf) this.loop();
    });
    this.io.observe(el);
    if (opts.followPointer) window.addEventListener("pointermove", this.onPointer, { passive: true });
    this.renderer.domElement.addEventListener("pointerdown", () => this.poke());
    this.resize();
    this.loop();
  }

  setConfig(c: NannosConfig) {
    this.model.setConfig(c);
  }

  setExpression(e: Expression, holdMs?: number) {
    this.model.expression = e;
    this.model.redrawFace();
    if (holdMs) {
      window.setTimeout(() => {
        if (this.model.expression === e) {
          this.model.expression = "idle";
          this.model.redrawFace();
        }
      }, holdMs);
    }
  }

  /** Little hop + happy face when tapped. */
  poke() {
    this.bounce = 1;
    this.setExpression("happy", 1400);
  }

  snapshot(): string {
    this.renderer.render(this.scene, this.camera);
    return this.renderer.domElement.toDataURL("image/png");
  }

  private resize() {
    const { clientWidth: w, clientHeight: h } = this.el;
    if (!w || !h) return;
    this.renderer.setSize(w, h, false);
    this.renderer.domElement.style.width = w + "px";
    this.renderer.domElement.style.height = h + "px";
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
  }

  private loop = () => {
    if (!this.visible) {
      this.raf = 0;
      return;
    }
    this.raf = requestAnimationFrame(this.loop);
    const dt = Math.min(this.clock.getDelta(), 0.05);
    const t = this.clock.elapsedTime;
    const m = this.model;

    // Blink
    this.nextBlink -= dt;
    let faceDirty = false;
    if (this.nextBlink < 0) {
      const p = -this.nextBlink / 0.16;
      m.blink = p < 0.5 ? p * 2 : Math.max(0, 2 - p * 2);
      faceDirty = true;
      if (p >= 1) {
        m.blink = 0;
        this.nextBlink = 2 + Math.random() * 3.5;
      }
    }
    // Eye look easing
    if (this.opts.followPointer) {
      const nx = m.lookX + (this.targetLook.x - m.lookX) * Math.min(1, dt * 6);
      const ny = m.lookY + (this.targetLook.y - m.lookY) * Math.min(1, dt * 6);
      if (Math.abs(nx - m.lookX) + Math.abs(ny - m.lookY) > 0.002) faceDirty = true;
      m.lookX = nx;
      m.lookY = ny;
      m.head.rotation.y = m.lookX * 0.25;
      m.head.rotation.x = m.lookY * 0.12;
    }
    if (faceDirty) m.redrawFace();

    if (!this.reduced) {
      m.root.position.y = Math.sin(t * 1.6) * 0.025;
      m.head.rotation.z = Math.sin(t * 0.9) * 0.025;
      if (this.bounce > 0) {
        this.bounce = Math.max(0, this.bounce - dt * 2.2);
        m.root.position.y += Math.sin((1 - this.bounce) * Math.PI) * 0.25;
      }
    }
    this.controls?.update();
    this.renderer.render(this.scene, this.camera);
  };

  dispose() {
    cancelAnimationFrame(this.raf);
    this.ro.disconnect();
    this.io.disconnect();
    window.removeEventListener("pointermove", this.onPointer);
    this.controls?.dispose();
    this.model.dispose();
    this.renderer.dispose();
    this.renderer.domElement.remove();
  }
}
