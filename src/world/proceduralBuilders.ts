import * as THREE from 'three';
import {
  BIOME_ORDER,
  BIOMES,
  DUMMY_STAGES,
  GEAR_BY_ID,
  RARITIES,
  SIZE_TIERS,
  SizeTierId,
  TROPHIES_BY_ID,
  TROPHY_VARIANTS,
  TrophyDef,
  TrophyVariantId,
} from '../config/gameConfig';

// ============================================================================
// PROCEDURAL CANVAS SIGN TEXTURES (crisp SRGB, zero external 404s)
// ============================================================================

export function makeSignTexture(
  title: string,
  subtitle: string,
  bgHex: string,
  borderHex = '#221C1A',
  textHex = '#FFFFFF'
): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 512;
  canvas.height = 192;
  const ctx = canvas.getContext('2d')!;

  // Rich glossy vertical gradient
  const grad = ctx.createLinearGradient(0, 0, 0, 192);
  grad.addColorStop(0, bgHex);
  grad.addColorStop(1, '#1E1614');
  ctx.fillStyle = bgHex;
  ctx.fillRect(0, 0, 512, 192);

  // Subtle bottom depth shade
  const shade = ctx.createLinearGradient(0, 96, 0, 192);
  shade.addColorStop(0, 'rgba(0,0,0,0)');
  shade.addColorStop(1, 'rgba(0,0,0,0.28)');
  ctx.fillStyle = shade;
  ctx.fillRect(0, 96, 512, 96);

  // Glossy top specular band
  ctx.fillStyle = 'rgba(255,255,255,0.22)';
  ctx.fillRect(14, 14, 484, 52);

  // Bold cartoon border
  ctx.strokeStyle = borderHex;
  ctx.lineWidth = 14;
  ctx.strokeRect(7, 7, 498, 178);

  // Gold inner accent trim
  ctx.strokeStyle = 'rgba(255,235,160,0.72)';
  ctx.lineWidth = 4;
  ctx.strokeRect(18, 18, 476, 156);

  // Title text
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.font = '900 46px "Fredoka", "Arial Black", sans-serif';
  ctx.lineWidth = 10;
  ctx.strokeStyle = '#1E1614';
  ctx.strokeText(title, 256, subtitle ? 76 : 98, 456);
  ctx.fillStyle = textHex;
  ctx.fillText(title, 256, subtitle ? 76 : 98, 456);

  if (subtitle) {
    ctx.font = '800 23px "Nunito", "Arial", sans-serif';
    ctx.lineWidth = 6;
    ctx.strokeStyle = '#1E1614';
    ctx.strokeText(subtitle, 256, 134, 456);
    ctx.fillStyle = '#FFF8E1';
    ctx.fillText(subtitle, 256, 134, 456);
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}

export function makeCourtTexture(): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 512;
  canvas.height = 512;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = '#245AE0';
  ctx.fillRect(0, 0, 512, 512);

  ctx.fillStyle = 'rgba(255,255,255,0.045)';
  for (let i = 0; i < 512; i += 28) {
    ctx.fillRect(0, i, 512, 14);
  }

  // Painted red key zones
  ctx.fillStyle = '#E03E3E';
  ctx.fillRect(190, 24, 132, 118);
  ctx.fillRect(190, 370, 132, 118);

  // Crisp court markings
  ctx.strokeStyle = '#FFFDF5';
  ctx.lineWidth = 6;
  ctx.strokeRect(24, 24, 464, 464);

  ctx.beginPath();
  ctx.moveTo(24, 256);
  ctx.lineTo(488, 256);
  ctx.stroke();

  // Philippine Sun center medallion
  ctx.fillStyle = '#FFD12A';
  ctx.beginPath();
  ctx.arc(256, 256, 56, 0, Math.PI * 2);
  ctx.fill();
  ctx.stroke();

  ctx.fillStyle = '#FFF8E1';
  for (let i = 0; i < 8; i++) {
    const a = (i * Math.PI) / 4;
    ctx.beginPath();
    ctx.moveTo(256 + Math.cos(a) * 22, 256 + Math.sin(a) * 22);
    ctx.lineTo(256 + Math.cos(a - 0.16) * 48, 256 + Math.sin(a - 0.16) * 48);
    ctx.lineTo(256 + Math.cos(a + 0.16) * 48, 256 + Math.sin(a + 0.16) * 48);
    ctx.closePath();
    ctx.fill();
  }

  ctx.beginPath();
  ctx.arc(256, 62, 145, 0.15 * Math.PI, 0.85 * Math.PI);
  ctx.stroke();
  ctx.beginPath();
  ctx.arc(256, 450, 145, 1.15 * Math.PI, 1.85 * Math.PI);
  ctx.stroke();

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}

// ============================================================================
// SHARED MATERIAL & GEOMETRY HELPERS
// ============================================================================

function mat(
  color: string | number,
  roughness = 0.68,
  metalness = 0.06,
  emissive?: string,
  emissiveIntensity = 0,
  opacity = 1
): THREE.MeshStandardMaterial {
  return new THREE.MeshStandardMaterial({
    color,
    roughness,
    metalness,
    emissive: emissive ? new THREE.Color(emissive) : undefined,
    emissiveIntensity,
    transparent: opacity < 1,
    opacity,
  });
}

function addBox(
  parent: THREE.Object3D,
  w: number,
  h: number,
  d: number,
  x: number,
  y: number,
  z: number,
  material: THREE.Material,
  castShadow = true
): THREE.Mesh {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), material);
  m.position.set(x, y, z);
  m.castShadow = castShadow;
  m.receiveShadow = true;
  parent.add(m);
  return m;
}

function addCyl(
  parent: THREE.Object3D,
  rt: number,
  rb: number,
  h: number,
  x: number,
  y: number,
  z: number,
  material: THREE.Material,
  segs = 12,
  castShadow = true
): THREE.Mesh {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, segs), material);
  m.position.set(x, y, z);
  m.castShadow = castShadow;
  m.receiveShadow = true;
  parent.add(m);
  return m;
}

export function buildSignBoard(
  title: string,
  subtitle: string,
  bgHex: string,
  width = 8.4,
  height = 2.8
): THREE.Group {
  const group = new THREE.Group();
  const frameMat = mat('#221C1A', 0.62, 0.12);
  const trimGold = mat('#EAB308', 0.35, 0.55);
  addBox(group, width + 0.42, height + 0.42, 0.38, 0, 0, 0, frameMat);
  // Decorative top and bottom golden trim bars
  addBox(group, width + 0.62, 0.18, 0.48, 0, height / 2 + 0.22, 0, trimGold, false);
  addBox(group, width + 0.62, 0.18, 0.48, 0, -height / 2 - 0.22, 0, trimGold, false);

  const tex = makeSignTexture(title, subtitle, bgHex);
  const faceMat = new THREE.MeshStandardMaterial({ map: tex, roughness: 0.42, metalness: 0.06 });
  const front = new THREE.Mesh(new THREE.PlaneGeometry(width, height), faceMat);
  front.position.set(0, 0, 0.21);
  group.add(front);
  const back = new THREE.Mesh(new THREE.PlaneGeometry(width, height), faceMat);
  back.position.set(0, 0, -0.21);
  back.rotation.y = Math.PI;
  group.add(back);
  return group;
}

export function buildEntryPad(colorHex: string, radius = 2.8): THREE.Group {
  const group = new THREE.Group();
  const base = addCyl(group, radius + 0.32, radius + 0.44, 0.24, 0, 0.12, 0, mat('#221C1A', 0.68, 0.12), 24, false);
  base.receiveShadow = true;
  const stoneRim = addCyl(group, radius + 0.12, radius + 0.2, 0.26, 0, 0.13, 0, mat('#E7E5E4', 0.72, 0.05), 24, false);
  stoneRim.receiveShadow = true;

  const ring = new THREE.Mesh(
    new THREE.RingGeometry(radius * 0.7, radius * 0.98, 28),
    new THREE.MeshStandardMaterial({
      color: colorHex,
      emissive: new THREE.Color(colorHex),
      emissiveIntensity: 0.52,
      roughness: 0.3,
      side: THREE.DoubleSide,
    })
  );
  ring.rotation.x = -Math.PI / 2;
  ring.position.y = 0.28;
  group.add(ring);

  const centerDisc = new THREE.Mesh(
    new THREE.CircleGeometry(radius * 0.66, 24),
    new THREE.MeshStandardMaterial({
      color: '#FFF8E1',
      roughness: 0.58,
      transparent: true,
      opacity: 0.9,
    })
  );
  centerDisc.rotation.x = -Math.PI / 2;
  centerDisc.position.y = 0.27;
  group.add(centerDisc);
  return group;
}

// ============================================================================
// STYLIZED BARANGAY PROPS: TREES, BAMBOO PLANTERS, STREET LAMPS, JEEPNEY, TRICYCLE
// ============================================================================

export function buildTropicalTree(variant: 'palm' | 'mango' = 'mango'): THREE.Group {
  const g = new THREE.Group();
  if (variant === 'palm') {
    const trunkMat = mat('#8D5B34', 0.86, 0.02);
    for (let i = 0; i < 6; i++) {
      const seg = addCyl(g, 0.42 - i * 0.03, 0.48 - i * 0.03, 1.5, i * 0.12, 0.75 + i * 1.4, 0, trunkMat, 8);
      seg.rotation.z = -0.05 * i;
    }
    const frondMat = mat('#22A447', 0.62, 0.04);
    const crownX = 0.65;
    const crownY = 8.9;
    for (let i = 0; i < 7; i++) {
      const a = (i / 7) * Math.PI * 2;
      const frond = new THREE.Mesh(new THREE.BoxGeometry(0.95, 0.16, 4.4), frondMat);
      frond.position.set(crownX + Math.sin(a) * 1.9, crownY - 0.1, Math.cos(a) * 1.9);
      frond.rotation.y = a;
      frond.rotation.x = 0.32;
      frond.castShadow = true;
      g.add(frond);
    }
    const cocoMat = mat('#6B3E1E', 0.75);
    for (let i = 0; i < 3; i++) {
      const a = (i / 3) * Math.PI * 2;
      const c = new THREE.Mesh(new THREE.SphereGeometry(0.32, 8, 8), cocoMat);
      c.position.set(crownX + Math.cos(a) * 0.45, crownY - 0.5, Math.sin(a) * 0.45);
      g.add(c);
    }
  } else {
    addCyl(g, 0.55, 0.78, 4.2, 0, 2.1, 0, mat('#7A4B2A', 0.88), 8);
    const leaf1 = mat('#1E9E49', 0.72);
    const leaf2 = mat('#2CC25E', 0.68);
    const canopyPositions: Array<[number, number, number, number]> = [
      [0, 5.4, 0, 2.7],
      [-1.5, 4.6, 0.9, 1.9],
      [1.6, 4.7, -0.7, 2.0],
      [0.4, 6.2, 0.7, 1.8],
      [-0.8, 5.1, -1.3, 1.7],
    ];
    canopyPositions.forEach(([x, y, z, r], idx) => {
      const s = new THREE.Mesh(new THREE.DodecahedronGeometry(r, 1), idx % 2 === 0 ? leaf1 : leaf2);
      s.position.set(x, y, z);
      s.castShadow = true;
      s.receiveShadow = true;
      g.add(s);
    });
  }
  return g;
}

export function buildBambooPlanter(frondsOut: THREE.Group[]): THREE.Group {
  const g = new THREE.Group();
  // Layered stone planter box with warm wood lip
  addBox(g, 2.8, 1.1, 2.8, 0, 0.55, 0, mat('#D6D3D1', 0.84, 0.04));
  addBox(g, 3.05, 0.22, 3.05, 0, 1.15, 0, mat('#A16207', 0.72, 0.08));
  addBox(g, 2.35, 0.14, 2.35, 0, 1.12, 0, mat('#5C3A21', 0.92), false);

  const stalkMat = mat('#84CC16', 0.62, 0.06);
  const leafMat = mat('#22C55E', 0.58, 0.04);
  const offsets: Array<[number, number, number]> = [
    [-0.55, -0.4, 4.2],
    [0.5, -0.5, 4.8],
    [0.05, 0.45, 3.9],
  ];
  offsets.forEach(([ox, oz, h], idx) => {
    const frondPivot = new THREE.Group();
    frondPivot.position.set(ox, 1.15, oz);
    addCyl(frondPivot, 0.11, 0.14, h, 0, h / 2, 0, stalkMat, 7);
    // Node rings
    for (let y = 1.0; y < h; y += 1.05) {
      const ring = new THREE.Mesh(new THREE.TorusGeometry(0.14, 0.03, 5, 10), mat('#4D7C0F', 0.7));
      ring.rotation.x = Math.PI / 2;
      ring.position.y = y;
      frondPivot.add(ring);
    }
    // Layered bamboo leaf blades at top
    for (let l = 0; l < 4; l++) {
      const a = (l / 4) * Math.PI * 2 + idx;
      const blade = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.06, 1.35), leafMat);
      blade.position.set(Math.sin(a) * 0.55, h - 0.15 - (l % 2) * 0.35, Math.cos(a) * 0.55);
      blade.rotation.y = a;
      blade.rotation.x = 0.38;
      frondPivot.add(blade);
    }
    g.add(frondPivot);
    frondsOut.push(frondPivot);
  });
  return g;
}

export function buildStreetLamp(): THREE.Group {
  const g = new THREE.Group();
  const iron = mat('#27272A', 0.45, 0.72);
  const gold = mat('#EAB308', 0.32, 0.62);
  // Layered stone plinth + wrought iron pole
  addCyl(g, 0.55, 0.68, 0.65, 0, 0.325, 0, mat('#A8A29E', 0.85), 8);
  addCyl(g, 0.16, 0.24, 6.4, 0, 3.8, 0, iron, 8);
  addCyl(g, 0.24, 0.24, 0.22, 0, 6.6, 0, gold, 10);
  // Curved arm & hanging warm fiesta lantern (low-glare warm amber)
  addBox(g, 1.65, 0.14, 0.14, 0.75, 6.9, 0, iron);
  const cap = new THREE.Mesh(new THREE.ConeGeometry(0.62, 0.36, 8), iron);
  cap.position.set(1.48, 6.62, 0);
  g.add(cap);
  const globe = new THREE.Mesh(
    new THREE.SphereGeometry(0.42, 10, 10),
    mat('#FEF08A', 0.25, 0.05, '#F59E0B', 0.42)
  );
  globe.position.set(1.48, 6.22, 0);
  g.add(globe);
  return g;
}

export function buildPhilippineJeepney(): THREE.Group {
  const g = new THREE.Group();
  const chrome = mat('#E2E8F0', 0.18, 0.88);
  const tireMat = mat('#18181B', 0.85, 0.08);
  const bodyRed = mat('#DC2626', 0.38, 0.18);
  const stripeGold = mat('#FACC15', 0.32, 0.32);
  const stripeBlue = mat('#2563EB', 0.38, 0.18);
  const roofCream = mat('#FFFBEB', 0.5, 0.1);

  // Chassis & 4 wheels with chrome hubcaps
  addBox(g, 3.8, 0.55, 8.6, 0, 1.0, 0, mat('#334155', 0.7, 0.3));
  for (const [wx, wz] of [[-1.95, 2.7], [1.95, 2.7], [-1.95, -2.6], [1.95, -2.6]]) {
    const wheel = addCyl(g, 0.78, 0.78, 0.52, wx, 0.78, wz, tireMat, 14);
    wheel.rotation.z = Math.PI / 2;
    const hub = addCyl(g, 0.42, 0.42, 0.56, wx, 0.78, wz, chrome, 10, false);
    hub.rotation.z = Math.PI / 2;
  }

  // Iconic long stainless hood & grille
  addBox(g, 3.3, 1.45, 2.7, 0, 1.95, 2.95, chrome);
  addBox(g, 3.65, 0.32, 0.42, 0, 1.15, 4.42, chrome); // front chrome bumper
  // Headlights (warm low-glare)
  addCyl(g, 0.28, 0.28, 0.2, -1.15, 1.88, 4.34, mat('#FEF08A', 0.2, 0.1, '#FDE047', 0.45), 10, false).rotation.x = Math.PI / 2;
  addCyl(g, 0.28, 0.28, 0.2, 1.15, 1.88, 4.34, mat('#FEF08A', 0.2, 0.1, '#FDE047', 0.45), 10, false).rotation.x = Math.PI / 2;
  // Twin hood horse ornaments
  addBox(g, 0.16, 0.48, 0.42, -0.7, 2.92, 3.7, chrome);
  addBox(g, 0.16, 0.48, 0.42, 0.7, 2.92, 3.7, chrome);

  // Colorful passenger body with fiesta stripes
  addBox(g, 3.9, 1.75, 5.7, 0, 2.1, -1.25, bodyRed);
  addBox(g, 4.0, 0.34, 5.75, 0, 2.15, -1.25, stripeGold, false);
  addBox(g, 4.0, 0.26, 5.75, 0, 1.65, -1.25, stripeBlue, false);

  // Windshield & cabin pillars
  addBox(g, 3.5, 1.15, 0.18, 0, 3.3, 1.55, mat('#BAE6FD', 0.18, 0.22, '#E0F2FE', 0.12, 0.78));
  for (const sx of [-1.85, 1.85]) {
    for (const sz of [1.5, -0.5, -2.5, -4.0]) {
      addBox(g, 0.18, 1.35, 0.18, sx, 3.45, sz, chrome);
    }
  }
  // Curved roof + luggage rack
  addBox(g, 4.05, 0.28, 6.2, 0, 4.18, -1.15, roofCream);
  addBox(g, 3.4, 0.14, 4.8, 0, 4.5, -1.35, chrome);
  // Route signboard on windshield
  const routeSign = buildSignBoard('BARANGAY EXPRESS', 'FIESTA PLAZA', '#2563EB', 2.4, 0.65);
  routeSign.position.set(0, 4.55, 1.95);
  g.add(routeSign);

  return g;
}

export function buildBarangayTricycle(): THREE.Group {
  const g = new THREE.Group();
  const tireMat = mat('#18181B', 0.85, 0.08);
  const bikeBlue = mat('#0284C7', 0.38, 0.25);
  const cabYellow = mat('#FACC15', 0.42, 0.15);
  const chrome = mat('#E2E8F0', 0.2, 0.85);

  // Motorcycle frame + 2 inline wheels
  for (const wz of [1.35, -1.25]) {
    const w = addCyl(g, 0.56, 0.56, 0.32, -0.95, 0.56, wz, tireMat, 12);
    w.rotation.z = Math.PI / 2;
  }
  addBox(g, 0.45, 0.72, 2.4, -0.95, 1.15, 0.05, bikeBlue);
  addBox(g, 1.1, 0.12, 0.12, -0.95, 1.82, 1.05, chrome); // handlebars

  // Sidecar cabin + 3rd wheel
  const sideWheel = addCyl(g, 0.52, 0.52, 0.3, 1.55, 0.52, -0.35, tireMat, 12);
  sideWheel.rotation.z = Math.PI / 2;
  addBox(g, 1.95, 1.1, 2.35, 0.55, 1.18, -0.1, cabYellow);
  addBox(g, 1.85, 0.9, 0.14, 0.55, 2.1, 1.05, mat('#BAE6FD', 0.2, 0.2, undefined, 0, 0.75));
  // Sidecar roof canopy
  addBox(g, 2.2, 0.18, 2.65, 0.55, 2.68, -0.1, mat('#EF4444', 0.55));
  for (const [px, pz] of [[-0.4, 1.05], [1.45, 1.05], [-0.4, -1.2], [1.45, -1.2]]) {
    addCyl(g, 0.06, 0.06, 1.15, px, 2.12, pz, chrome, 6);
  }
  return g;
}

export function buildBanderitasString(start: THREE.Vector3, end: THREE.Vector3, sag = 1.6, count = 12): THREE.Group {
  const g = new THREE.Group();
  const palette = ['#EF4444', '#FFD12A', '#38BDF8', '#22C55E', '#EC4899', '#A855F7', '#F97316'];
  const points: THREE.Vector3[] = [];
  for (let i = 0; i <= count; i++) {
    const t = i / count;
    const p = new THREE.Vector3().lerpVectors(start, end, t);
    p.y -= Math.sin(t * Math.PI) * sag;
    points.push(p);
  }
  const curve = new THREE.CatmullRomCurve3(points);
  const rope = new THREE.Mesh(new THREE.TubeGeometry(curve, 18, 0.045, 5, false), mat('#3A2F2A', 0.9, 0));
  g.add(rope);

  const flagGeo = new THREE.ConeGeometry(0.46, 0.92, 3);
  flagGeo.rotateX(Math.PI);
  for (let i = 1; i < count; i++) {
    const p = points[i];
    const flag = new THREE.Mesh(flagGeo, mat(palette[i % palette.length], 0.52, 0.06));
    flag.position.set(p.x, p.y - 0.45, p.z);
    g.add(flag);
  }
  return g;
}

export function buildParolLantern(colorHex = '#FFD12A'): THREE.Group {
  const g = new THREE.Group();
  const starMat = new THREE.MeshStandardMaterial({
    color: colorHex,
    emissive: new THREE.Color(colorHex),
    emissiveIntensity: 0.48,
    roughness: 0.3,
  });
  const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.85, 0), starMat);
  g.add(core);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(1.06, 0.09, 8, 20), mat('#FFF8E1', 0.42, 0.2));
  g.add(ring);
  addBox(g, 0.18, 1.15, 0.08, -0.35, -1.32, 0, mat('#EF4444', 0.58), false);
  addBox(g, 0.18, 1.15, 0.08, 0.35, -1.32, 0, mat('#38BDF8', 0.58), false);
  return g;
}

// ============================================================================
// PLAYER AVATAR + MULTI-LAYERED 6-ARCHETYPE LAUNCHER BUILDER
// ============================================================================

export interface PlayerAvatarRig {
  group: THREE.Group;
  leftLeg: THREE.Mesh;
  rightLeg: THREE.Mesh;
  leftArm: THREE.Mesh;
  rightArm: THREE.Mesh;
  head: THREE.Group;
  cosmeticGroup: THREE.Group;
  auraRing: THREE.Mesh;
  haloGroup: THREE.Group;
  salakotGroup: THREE.Group;
  leftShoe: THREE.Mesh;
  rightShoe: THREE.Mesh;
  launcherGroup: THREE.Group;
}

export function buildPlayerAvatar(): PlayerAvatarRig {
  const group = new THREE.Group();
  const skin = mat('#E8B48A', 0.66, 0.02);
  const shirt = mat('#2563EB', 0.56, 0.06);
  const shorts = mat('#1E293B', 0.72, 0.05);
  const shoeMat = mat('#EF4444', 0.52, 0.08);

  const leftLeg = new THREE.Mesh(new THREE.BoxGeometry(0.46, 1.0, 0.48), shorts);
  leftLeg.position.set(-0.26, 0.55, 0);
  leftLeg.castShadow = true;
  group.add(leftLeg);

  const rightLeg = new THREE.Mesh(new THREE.BoxGeometry(0.46, 1.0, 0.48), shorts);
  rightLeg.position.set(0.26, 0.55, 0);
  rightLeg.castShadow = true;
  group.add(rightLeg);

  const leftShoe = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.24, 0.64), shoeMat.clone());
  leftShoe.position.set(0, -0.44, 0.06);
  leftLeg.add(leftShoe);

  const rightShoe = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.24, 0.64), shoeMat.clone());
  rightShoe.position.set(0, -0.44, 0.06);
  rightLeg.add(rightShoe);

  // Layered fiesta jersey with sun crest
  addBox(group, 1.08, 1.16, 0.6, 0, 1.62, 0, shirt);
  addBox(group, 1.12, 0.24, 0.64, 0, 1.65, 0, mat('#FFD12A', 0.42, 0.16));
  addBox(group, 0.34, 0.34, 0.08, 0, 1.66, 0.32, mat('#EF4444', 0.45), false);

  const leftArm = new THREE.Mesh(new THREE.BoxGeometry(0.38, 1.0, 0.4), skin);
  leftArm.position.set(-0.76, 1.65, 0);
  leftArm.castShadow = true;
  group.add(leftArm);

  const rightArm = new THREE.Mesh(new THREE.BoxGeometry(0.38, 1.0, 0.4), skin);
  rightArm.position.set(0.76, 1.65, 0);
  rightArm.castShadow = true;
  group.add(rightArm);

  const launcherGroup = new THREE.Group();
  launcherGroup.position.set(0, -0.35, 0.45);
  rightArm.add(launcherGroup);

  const head = new THREE.Group();
  head.position.set(0, 2.58, 0);
  addBox(head, 0.84, 0.84, 0.84, 0, 0, 0, skin);
  addBox(head, 0.88, 0.28, 0.88, 0, 0.36, -0.02, mat('#1E1B18', 0.8));
  const eyeMat = mat('#111111', 0.25);
  addBox(head, 0.12, 0.14, 0.06, -0.18, 0.05, 0.42, eyeMat, false);
  addBox(head, 0.12, 0.14, 0.06, 0.18, 0.05, 0.42, eyeMat, false);
  addBox(head, 0.28, 0.07, 0.05, 0, -0.16, 0.42, mat('#FFFFFF', 0.3), false);
  group.add(head);

  const cosmeticGroup = new THREE.Group();
  group.add(cosmeticGroup);

  const salakotGroup = new THREE.Group();
  salakotGroup.position.set(0, 0.48, 0);
  const cone = new THREE.Mesh(new THREE.ConeGeometry(0.98, 0.58, 14), mat('#D9A05B', 0.74, 0.06));
  cone.position.y = 0.24;
  salakotGroup.add(cone);
  const brim = new THREE.Mesh(new THREE.TorusGeometry(0.95, 0.06, 6, 18), mat('#92400E', 0.7));
  brim.rotation.x = Math.PI / 2;
  salakotGroup.add(brim);
  const finial = new THREE.Mesh(new THREE.SphereGeometry(0.15, 8, 8), mat('#FFD12A', 0.25, 0.7));
  finial.position.y = 0.56;
  salakotGroup.add(finial);
  salakotGroup.visible = false;
  head.add(salakotGroup);

  const haloGroup = new THREE.Group();
  haloGroup.position.set(0, 1.05, 0);
  const haloRing = new THREE.Mesh(
    new THREE.TorusGeometry(0.68, 0.07, 8, 24),
    mat('#2DF5D8', 0.2, 0.7, '#2DF5D8', 0.65)
  );
  haloRing.rotation.x = Math.PI / 2;
  haloGroup.add(haloRing);
  for (let i = 0; i < 4; i++) {
    const a = (i / 4) * Math.PI * 2;
    const star = new THREE.Mesh(new THREE.OctahedronGeometry(0.15, 0), mat('#FFD12A', 0.2, 0.6, '#FFD12A', 0.55));
    star.position.set(Math.cos(a) * 0.74, 0.06, Math.sin(a) * 0.74);
    haloGroup.add(star);
  }
  haloGroup.visible = false;
  head.add(haloGroup);

  const auraRing = new THREE.Mesh(
    new THREE.TorusGeometry(1.38, 0.09, 10, 28),
    mat('#F43F5E', 0.25, 0.5, '#F43F5E', 0.6)
  );
  auraRing.rotation.x = Math.PI / 2;
  auraRing.position.y = 0.16;
  auraRing.visible = false;
  cosmeticGroup.add(auraRing);

  return {
    group,
    leftLeg,
    rightLeg,
    leftArm,
    rightArm,
    head,
    cosmeticGroup,
    auraRing,
    haloGroup,
    salakotGroup,
    leftShoe,
    rightShoe,
    launcherGroup,
  };
}

export function updateAvatarLauncher(rig: PlayerAvatarRig, gearId: string) {
  while (rig.launcherGroup.children.length > 0) {
    rig.launcherGroup.remove(rig.launcherGroup.children[0]);
  }
  const gear = GEAR_BY_ID[gearId];
  if (!gear) return;

  const pMat = mat(gear.primaryColor, 0.34, 0.38);
  const aMat = mat(gear.accentColor, 0.22, 0.65, gear.accentColor, 0.45);
  const gripMat = mat('#27272A', 0.78, 0.15);
  const trimMat = mat('#FFD12A', 0.25, 0.75);

  if (gear.shapeStyle === 'Slingshot') {
    addCyl(rig.launcherGroup, 0.09, 0.1, 0.68, 0, -0.1, 0, gripMat, 8, false);
    addBox(rig.launcherGroup, 0.18, 0.22, 0.18, 0, 0.18, 0, trimMat, false);
    const leftFork = addCyl(rig.launcherGroup, 0.065, 0.08, 0.62, -0.22, 0.42, 0, pMat, 8, false);
    leftFork.rotation.z = 0.42;
    const rightFork = addCyl(rig.launcherGroup, 0.065, 0.08, 0.62, 0.22, 0.42, 0, pMat, 8, false);
    rightFork.rotation.z = -0.42;
    // Glowing tension band + pouch
    addBox(rig.launcherGroup, 0.62, 0.06, 0.06, 0, 0.62, 0, aMat, false);
    const orb = new THREE.Mesh(new THREE.SphereGeometry(0.13, 8, 8), aMat);
    orb.position.set(0, 0.62, 0.04);
    rig.launcherGroup.add(orb);
  } else if (gear.shapeStyle === 'HornCannon') {
    addBox(rig.launcherGroup, 0.34, 0.34, 0.75, 0, 0.1, 0.1, pMat, false);
    const bell = addCyl(rig.launcherGroup, 0.36, 0.17, 0.85, 0, 0.12, 0.85, trimMat, 12, false);
    bell.rotation.x = Math.PI / 2;
    const core = new THREE.Mesh(new THREE.TorusGeometry(0.24, 0.055, 8, 16), aMat);
    core.position.set(0, 0.12, 0.65);
    rig.launcherGroup.add(core);
  } else if (gear.shapeStyle === 'StarCannon') {
    addBox(rig.launcherGroup, 0.38, 0.38, 1.1, 0, 0.12, 0.35, pMat, false);
    addBox(rig.launcherGroup, 0.48, 0.1, 0.85, 0, 0.12, 0.45, aMat, false);
    const star = new THREE.Mesh(new THREE.OctahedronGeometry(0.24, 0), trimMat);
    star.position.set(0, 0.42, 0.45);
    rig.launcherGroup.add(star);
    const muzzle = addCyl(rig.launcherGroup, 0.22, 0.22, 0.22, 0, 0.12, 1.0, aMat, 10, false);
    muzzle.rotation.x = Math.PI / 2;
  } else if (gear.shapeStyle === 'OrnateBow') {
    addBox(rig.launcherGroup, 0.14, 0.32, 0.18, 0, 0.15, 0.25, gripMat, false);
    const upper = addBox(rig.launcherGroup, 0.1, 0.82, 0.14, 0, 0.65, 0.12, pMat, false);
    upper.rotation.x = -0.32;
    const lower = addBox(rig.launcherGroup, 0.1, 0.82, 0.14, 0, -0.35, 0.12, pMat, false);
    lower.rotation.x = 0.32;
    // Glowing bowstring & energy arrow
    addCyl(rig.launcherGroup, 0.025, 0.025, 1.62, 0, 0.15, -0.02, aMat, 6, false);
    const arrow = addCyl(rig.launcherGroup, 0.04, 0.04, 1.15, 0, 0.15, 0.5, aMat, 6, false);
    arrow.rotation.x = Math.PI / 2;
  } else if (gear.shapeStyle === 'CelestialRail') {
    addBox(rig.launcherGroup, 0.28, 0.34, 0.62, 0, 0.12, 0.08, pMat, false);
    // Twin parallel floating rail prongs + suspended celestial orb
    addBox(rig.launcherGroup, 0.08, 0.12, 1.35, -0.22, 0.14, 0.72, trimMat, false);
    addBox(rig.launcherGroup, 0.08, 0.12, 1.35, 0.22, 0.14, 0.72, trimMat, false);
    const orb = new THREE.Mesh(new THREE.OctahedronGeometry(0.22, 1), aMat);
    orb.position.set(0, 0.14, 0.78);
    rig.launcherGroup.add(orb);
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.04, 6, 16), aMat);
    halo.position.set(0, 0.14, 0.22);
    rig.launcherGroup.add(halo);
  } else {
    // Blaster (multi-layered receiver, stabilizer fins, glowing core)
    addBox(rig.launcherGroup, 0.34, 0.36, 1.05, 0, 0.12, 0.3, pMat, false);
    addBox(rig.launcherGroup, 0.44, 0.1, 0.65, 0, 0.12, 0.35, trimMat, false);
    addBox(rig.launcherGroup, 0.14, 0.14, 0.72, 0, 0.34, 0.35, aMat, false);
    const muzzle = addCyl(rig.launcherGroup, 0.18, 0.14, 0.45, 0, 0.12, 0.98, aMat, 10, false);
    muzzle.rotation.x = Math.PI / 2;
  }
}

// ============================================================================
// 4-STAGE FILIPINO BAHAY BUILDER (Refined Trim + Warm Low-Glare Lanterns)
// ============================================================================

export function buildBahayModel(stage: number): THREE.Group {
  const g = new THREE.Group();
  const s = Math.max(1, Math.min(4, stage));
  const warmLanternMat = mat('#FEF08A', 0.28, 0.08, '#F59E0B', 0.38);

  if (s === 1) {
    // Stage 1: Bahay Kubo with carved bamboo stilts, layered nipa eaves & warm porch lantern
    const bamboo = mat('#A3BE4C', 0.78);
    const darkBamboo = mat('#65A30D', 0.78);
    const nipa = mat('#C49A4A', 0.9);
    const sawali = mat('#D8B87E', 0.84);
    for (const [x, z] of [[-4.2, -3.5], [4.2, -3.5], [-4.2, 3.5], [4.2, 3.5]]) {
      addCyl(g, 0.35, 0.4, 3.0, x, 1.5, z, bamboo, 8);
      addCyl(g, 0.5, 0.56, 0.35, x, 0.18, z, mat('#A8A29E', 0.88), 8); // stone footing
    }
    addBox(g, 9.8, 0.48, 8.4, 0, 3.0, 0, mat('#8C6239', 0.82));
    addBox(g, 10.1, 0.18, 8.7, 0, 3.28, 0, darkBamboo);
    addBox(g, 8.6, 4.0, 7.2, 0, 5.25, 0, sawali);
    // Framed door & tukod window shutters
    addBox(g, 2.0, 3.1, 0.32, 0, 4.75, -3.65, mat('#5C3A21', 0.78));
    addBox(g, 1.9, 1.7, 0.28, -2.6, 5.45, -3.65, mat('#451A03', 0.78));
    addBox(g, 1.7, 1.4, 0.22, -2.6, 5.45, -3.72, warmLanternMat, false);
    addBox(g, 1.9, 1.7, 0.28, 2.6, 5.45, -3.65, mat('#451A03', 0.78));
    addBox(g, 1.7, 1.4, 0.22, 2.6, 5.45, -3.72, warmLanternMat, false);
    for (let i = 0; i < 4; i++) {
      addBox(g, 2.45, 0.22, 0.58, 0, 0.6 + i * 0.7, -5.65 + i * 0.46, bamboo);
    }
    // Layered thatched nipa roof + ridge cap
    const roof = new THREE.Mesh(new THREE.ConeGeometry(7.8, 4.9, 4), nipa);
    roof.position.set(0, 9.5, 0);
    roof.rotation.y = Math.PI / 4;
    roof.castShadow = true;
    g.add(roof);
    const lantern = new THREE.Mesh(new THREE.SphereGeometry(0.32, 10, 10), warmLanternMat);
    lantern.position.set(0, 6.9, -4.3);
    g.add(lantern);
  } else if (s === 2) {
    // Stage 2: Tisa Ancestral Cottage with adobe stone plinth, Capiz grid windows & porch Parol
    addBox(g, 12.6, 1.9, 10.0, 0, 0.95, 0, mat('#A8A29E', 0.88));
    addBox(g, 12.9, 0.24, 10.3, 0, 1.95, 0, mat('#78716C', 0.84));
    addBox(g, 11.4, 4.8, 8.8, 0, 4.4, 0, mat('#FEF3C7', 0.72));
    // Timber corner pilasters
    for (const [cx, cz] of [[-5.7, -4.4], [5.7, -4.4], [-5.7, 4.4], [5.7, 4.4]]) {
      addBox(g, 0.48, 4.9, 0.48, cx, 4.4, cz, mat('#78350F', 0.76));
    }
    const capiz = mat('#FEF9C3', 0.35, 0.1, '#F59E0B', 0.28);
    addBox(g, 2.9, 2.2, 0.28, -3.2, 4.7, -4.45, mat('#78350F', 0.75));
    addBox(g, 2.5, 1.85, 0.32, -3.2, 4.7, -4.48, capiz, false);
    addBox(g, 2.9, 2.2, 0.28, 3.2, 4.7, -4.45, mat('#78350F', 0.75));
    addBox(g, 2.5, 1.85, 0.32, 3.2, 4.7, -4.48, capiz, false);
    addBox(g, 2.25, 3.7, 0.34, 0, 3.75, -4.45, mat('#5C3A21', 0.72));
    const roof = new THREE.Mesh(new THREE.ConeGeometry(9.8, 4.7, 4), mat('#C2410C', 0.74));
    roof.position.set(0, 9.1, 0);
    roof.rotation.y = Math.PI / 4;
    roof.castShadow = true;
    g.add(roof);
    const parol = buildParolLantern('#FFD12A');
    parol.scale.setScalar(0.62);
    parol.position.set(0, 6.45, -5.25);
    g.add(parol);
  } else if (s === 3) {
    // Stage 3: 2-Story Bahay na Bato with carved stone lower story, wooden brackets & warm Capiz gallery
    addBox(g, 14.5, 4.4, 11.2, 0, 2.2, 0, mat('#9CA3AF', 0.88));
    addBox(g, 14.9, 0.36, 11.6, 0, 4.45, 0, mat('#78716C', 0.82));
    addBox(g, 3.5, 3.85, 0.42, 0, 1.92, -5.65, mat('#5C3A21', 0.74));
    // Cantilevered upper wooden gallery
    addBox(g, 15.8, 4.9, 12.4, 0, 6.95, 0, mat('#78350F', 0.72));
    const capiz = mat('#FEF9C3', 0.3, 0.14, '#F59E0B', 0.3);
    for (let i = -2; i <= 2; i++) {
      addBox(g, 2.35, 2.8, 0.25, i * 2.85, 7.1, -6.22, mat('#451A03', 0.74));
      addBox(g, 2.05, 2.45, 0.29, i * 2.85, 7.1, -6.25, capiz, false);
    }
    const roof = new THREE.Mesh(new THREE.ConeGeometry(12.5, 5.1, 4), mat('#991B1B', 0.7));
    roof.position.set(0, 11.9, 0);
    roof.rotation.y = Math.PI / 4;
    roof.castShadow = true;
    g.add(roof);
    for (const lx of [-4.2, 4.2]) {
      const l = new THREE.Mesh(new THREE.SphereGeometry(0.38, 10, 10), warmLanternMat);
      l.position.set(lx, 4.05, -6.25);
      g.add(l);
    }
  } else {
    // Stage 4: Grand Filipino Villa with marble terrace, fluted columns, golden frieze & warm lanterns
    addBox(g, 17.8, 0.85, 13.8, 0, 0.42, 0, mat('#E7E5E4', 0.62));
    addBox(g, 16.4, 5.0, 12.2, 0, 3.35, 0, mat('#FFFBEB', 0.56));
    addBox(g, 14.8, 4.6, 10.6, 0, 8.15, 0, mat('#FEF3C7', 0.54));
    for (const x of [-6.8, -2.8, 2.8, 6.8]) {
      addCyl(g, 0.42, 0.48, 5.2, x, 3.35, -6.5, mat('#FFFFFF', 0.48, 0.08), 10);
      addBox(g, 1.15, 0.32, 1.15, x, 5.88, -6.5, mat('#EAB308', 0.3, 0.62));
    }
    addBox(g, 16.9, 0.42, 12.9, 0, 5.9, 0, mat('#EAB308', 0.28, 0.64));
    const glass = mat('#FEF9C3', 0.24, 0.22, '#F59E0B', 0.3);
    for (const x of [-4.6, 0, 4.6]) {
      addBox(g, 2.95, 3.3, 0.28, x, 8.2, -5.35, mat('#78350F', 0.7));
      addBox(g, 2.55, 2.9, 0.32, x, 8.2, -5.38, glass, false);
    }
    const roof = new THREE.Mesh(new THREE.ConeGeometry(12.4, 5.3, 4), mat('#991B1B', 0.64, 0.1));
    roof.position.set(0, 13.1, 0);
    roof.rotation.y = Math.PI / 4;
    roof.castShadow = true;
    g.add(roof);
    const crown = new THREE.Mesh(new THREE.OctahedronGeometry(1.12, 0), mat('#FFD12A', 0.2, 0.82, '#F59E0B', 0.42));
    crown.position.set(0, 16.3, 0);
    g.add(crown);
    for (const lx of [-6.8, 6.8]) {
      const l = new THREE.Mesh(new THREE.SphereGeometry(0.42, 10, 10), warmLanternMat);
      l.position.set(lx, 4.6, -7.05);
      g.add(l);
    }
  }
  return g;
}

// ============================================================================
// UPGRADEABLE TRAINING DUMMY (6 stages)
// ============================================================================

export function buildTrainingDummy(stage: number): THREE.Group {
  const def = DUMMY_STAGES[Math.max(0, Math.min(DUMMY_STAGES.length - 1, stage - 1))];
  const g = new THREE.Group();
  const s = def.scale;

  addCyl(g, 1.35 * s, 1.58 * s, 0.46, 0, 0.23, 0, mat('#3A2F2A', 0.78), 14);
  addCyl(g, 0.24 * s, 0.3 * s, 3.6 * s, 0, 1.8 * s, 0, mat('#784A24', 0.84), 10);
  addCyl(g, 0.92 * s, 0.84 * s, 2.05 * s, 0, 2.42 * s, 0, mat(def.color, 0.48, 0.25), 14);
  const bull = new THREE.Mesh(new THREE.CircleGeometry(0.7 * s, 18), mat('#FFFFFF', 0.42));
  bull.position.set(0, 2.45 * s, 0.94 * s);
  g.add(bull);
  const bullInner = new THREE.Mesh(
    new THREE.CircleGeometry(0.36 * s, 16),
    mat(def.accentColor, 0.32, 0.2, def.accentColor, 0.32)
  );
  bullInner.position.set(0, 2.45 * s, 0.96 * s);
  g.add(bullInner);
  addBox(g, 3.05 * s, 0.3 * s, 0.3 * s, 0, 2.95 * s, 0, mat(def.accentColor, 0.48, 0.22));
  const head = new THREE.Mesh(new THREE.SphereGeometry(0.64 * s, 12, 10), mat(def.color, 0.46, 0.28));
  head.position.set(0, 4.02 * s, 0);
  head.castShadow = true;
  g.add(head);

  return g;
}

// ============================================================================
// ARTICULATED FILIPINO FOLKLORE CREATURE BUILDER (80 Species x Variants x Sizes)
// ============================================================================

export interface ArticulatedCreatureRig {
  group: THREE.Group;
  leftWing?: THREE.Group;
  rightWing?: THREE.Group;
  tailSegments: THREE.Group[];
  leftArm?: THREE.Mesh;
  rightArm?: THREE.Mesh;
  cape?: THREE.Mesh;
  haloRing?: THREE.Mesh;
}

export function buildFolkloreCreatureRig(
  trophyId: string,
  variantId: TrophyVariantId = 'Normal',
  sizeTierId: SizeTierId = 'Normal'
): ArticulatedCreatureRig {
  const def: TrophyDef = TROPHIES_BY_ID[trophyId] ?? {
    id: trophyId,
    name: 'Folklore',
    rarity: 'Common',
    biomeId: 'BarangayYard',
    setId: 'StreetGames',
    basePhpPerSec: 2,
    moveStyle: 'hop',
    primaryColor: '#FFD12A',
    accentColor: '#EF4444',
  };
  const variant = TROPHY_VARIANTS[variantId] ?? TROPHY_VARIANTS.Normal;
  const size = SIZE_TIERS[sizeTierId] ?? SIZE_TIERS.Normal;
  const g = new THREE.Group();

  // Distinct variant material finishes
  let primaryHex = def.primaryColor;
  let accentHex = def.accentColor;
  let metalness = 0.1;
  let roughness = 0.5;
  let emissiveHex: string | undefined;
  let emissiveIntensity = 0;
  let opacity = 1;

  if (variantId === 'Silver') {
    primaryHex = '#E2E8F0';
    accentHex = '#94A3B8';
    metalness = 0.85;
    roughness = 0.18;
  } else if (variantId === 'Golden') {
    primaryHex = '#FFD12A';
    accentHex = '#FFFBEB';
    metalness = 0.88;
    roughness = 0.16;
    emissiveHex = '#F59E0B';
    emissiveIntensity = 0.24;
  } else if (variantId === 'Crystal') {
    primaryHex = '#67E8F9';
    accentHex = '#E0F2FE';
    metalness = 0.28;
    roughness = 0.08;
    emissiveHex = '#22D3EE';
    emissiveIntensity = 0.36;
    opacity = 0.84;
  } else if (variantId === 'Bathala') {
    primaryHex = '#2DF5D8';
    accentHex = '#FFD12A';
    metalness = 0.72;
    roughness = 0.12;
    emissiveHex = '#14B8A6';
    emissiveIntensity = 0.48;
  }

  const bodyMat = mat(primaryHex, roughness, metalness, emissiveHex, emissiveIntensity, opacity);
  const accMat = mat(accentHex, 0.32, 0.42, accentHex, variantId === 'Normal' ? 0.14 : 0.35);
  const coreMat = mat('#FFFBEB', 0.2, 0.2, accentHex, 0.55);
  const eyeGlowMat = mat('#FFFBEB', 0.15, 0.1, def.rarity === 'Mythic' || def.rarity === 'Celestial' ? '#2DF5D8' : '#FDE047', 0.5);

  const idLower = (def.id + ' ' + def.name).toLowerCase();
  const isHeroic = /darna|bathala|makiling|diwata|mayari|tala|apolaki|aman|laon/.test(idLower);
  const isSerpent = /bakunawa|sawa|dragon|minokawa/.test(idLower);
  const isHorned = /tikbalang|tamaraw|kalabaw|kapre|sigbin|aswang/.test(idLower);

  let leftWing: THREE.Group | undefined;
  let rightWing: THREE.Group | undefined;
  let leftArm: THREE.Mesh | undefined;
  let rightArm: THREE.Mesh | undefined;
  let cape: THREE.Mesh | undefined;
  let haloRing: THREE.Mesh | undefined;
  const tailSegments: THREE.Group[] = [];

  // Helper to attach segmented wagging tail (TailSegment1..3)
  const attachTail = (baseY: number, baseZ: number, segCount: number) => {
    let parent: THREE.Object3D = g;
    for (let i = 0; i < segCount; i++) {
      const segPivot = new THREE.Group();
      segPivot.name = `TailSegment${i + 1}`;
      segPivot.position.set(0, i === 0 ? baseY : 0.04, i === 0 ? baseZ : -0.46);
      const r = 0.24 - i * 0.05;
      const segMesh = new THREE.Mesh(
        new THREE.BoxGeometry(r * 1.5, r * 1.3, 0.52),
        i % 2 === 0 ? bodyMat : accMat
      );
      segMesh.position.set(0, 0, -0.22);
      segMesh.castShadow = true;
      segPivot.add(segMesh);
      parent.add(segPivot);
      tailSegments.push(segPivot);
      parent = segPivot;
    }
  };

  if (def.moveStyle === 'fly' || isSerpent) {
    // Multi-layered winged creature (Sarimanok, Ibong Adarna, Manananggal, Bakunawa, Minokawa)
    const torso = new THREE.Mesh(new THREE.SphereGeometry(0.66, 12, 10), bodyMat);
    torso.scale.set(0.92, 0.86, 1.32);
    torso.position.set(0, 1.42, 0);
    torso.castShadow = true;
    g.add(torso);

    // Glowing chest core medallion
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.24, 0), coreMat);
    core.position.set(0, 1.42, 0.72);
    g.add(core);

    const head = new THREE.Mesh(new THREE.SphereGeometry(0.46, 12, 10), bodyMat);
    head.position.set(0, 1.98, 0.58);
    g.add(head);

    // Ornate multi-plume crest / crown
    const crest1 = new THREE.Mesh(new THREE.ConeGeometry(0.22, 0.62, 6), accMat);
    crest1.position.set(0, 2.52, 0.42);
    crest1.rotation.x = -0.25;
    g.add(crest1);
    const crest2 = new THREE.Mesh(new THREE.ConeGeometry(0.16, 0.48, 6), coreMat);
    crest2.position.set(0, 2.38, 0.16);
    crest2.rotation.x = -0.55;
    g.add(crest2);

    // Beak / snout
    const beak = new THREE.Mesh(new THREE.ConeGeometry(0.16, 0.42, 5), accMat);
    beak.rotation.x = Math.PI / 2;
    beak.position.set(0, 1.92, 1.12);
    g.add(beak);

    // Articulated 2-layer LeftWing & RightWing
    leftWing = new THREE.Group();
    leftWing.name = 'LeftWing';
    leftWing.position.set(-0.56, 1.54, 0.05);
    addBox(leftWing, 1.35, 0.12, 0.68, -0.68, 0, 0, accMat);
    addBox(leftWing, 0.85, 0.1, 0.48, -1.55, 0.04, -0.1, coreMat);
    g.add(leftWing);

    rightWing = new THREE.Group();
    rightWing.name = 'RightWing';
    rightWing.position.set(0.56, 1.54, 0.05);
    addBox(rightWing, 1.35, 0.12, 0.68, 0.68, 0, 0, accMat);
    addBox(rightWing, 0.85, 0.1, 0.48, 1.55, 0.04, -0.1, coreMat);
    g.add(rightWing);

    attachTail(1.32, -0.78, 3);
    addBox(g, 0.12, 0.12, 0.08, -0.19, 2.04, 0.98, eyeGlowMat, false);
    addBox(g, 0.12, 0.12, 0.08, 0.19, 2.04, 0.98, eyeGlowMat, false);
  } else if (def.moveStyle === 'float' || isHeroic) {
    // Divine / Heroic spirit (Darna, Bathala, Mariang Makiling, Diwata)
    const robe = new THREE.Mesh(new THREE.ConeGeometry(0.76, 1.48, 10), bodyMat);
    robe.position.set(0, 1.25, 0);
    robe.castShadow = true;
    g.add(robe);

    // Layered shoulder mantle + glowing chest core
    addBox(g, 1.24, 0.28, 0.64, 0, 1.78, 0, accMat);
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.24, 0), coreMat);
    core.position.set(0, 1.68, 0.38);
    g.add(core);

    const head = new THREE.Mesh(new THREE.SphereGeometry(0.48, 12, 10), bodyMat);
    head.position.set(0, 2.26, 0);
    g.add(head);

    // Royal sun crown / diadem
    const crown = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.36, 0.28, 8), accMat);
    crown.position.set(0, 2.74, 0);
    g.add(crown);

    // Articulated arms
    leftArm = addBox(g, 0.28, 0.78, 0.28, -0.74, 1.48, 0.08, bodyMat);
    leftArm.name = 'LeftArm';
    rightArm = addBox(g, 0.28, 0.78, 0.28, 0.74, 1.48, 0.08, bodyMat);
    rightArm.name = 'RightArm';

    // Flowing Cape
    cape = addBox(g, 0.98, 1.38, 0.1, 0, 1.32, -0.44, accMat);
    cape.name = 'Cape';
    cape.rotation.x = 0.22;

    // Orbiting Halo Ring
    haloRing = new THREE.Mesh(new THREE.TorusGeometry(0.95, 0.075, 8, 22), coreMat);
    haloRing.name = 'HaloRing';
    haloRing.rotation.x = Math.PI / 2;
    haloRing.position.set(0, 1.25, 0);
    g.add(haloRing);

    addBox(g, 0.12, 0.14, 0.08, -0.17, 2.32, 0.45, eyeGlowMat, false);
    addBox(g, 0.12, 0.14, 0.08, 0.17, 2.32, 0.45, eyeGlowMat, false);
  } else if (def.moveStyle === 'stride' || isHorned) {
    // Broad guardian / beast (Tikbalang, Kapre, Tamaraw, Kalabaw)
    addBox(g, 1.18, 1.12, 1.36, 0, 1.15, 0, bodyMat);
    addBox(g, 1.32, 0.36, 0.85, 0, 1.62, 0.18, accMat); // layered shoulder plate / mane
    addBox(g, 0.86, 0.82, 0.86, 0, 2.02, 0.44, bodyMat);
    // Curved layered horns
    const lh = addCyl(g, 0.06, 0.16, 0.68, -0.44, 2.6, 0.44, accMat, 7);
    lh.rotation.z = 0.38;
    const rh = addCyl(g, 0.06, 0.16, 0.68, 0.44, 2.6, 0.44, accMat, 7);
    rh.rotation.z = -0.38;
    // Articulated front & hind legs
    leftArm = addBox(g, 0.32, 0.78, 0.32, -0.42, 0.39, 0.44, accMat);
    rightArm = addBox(g, 0.32, 0.78, 0.32, 0.42, 0.39, 0.44, accMat);
    addBox(g, 0.32, 0.78, 0.32, -0.42, 0.39, -0.44, accMat);
    addBox(g, 0.32, 0.78, 0.32, 0.42, 0.39, -0.44, accMat);
    attachTail(1.12, -0.68, 3);
    addBox(g, 0.14, 0.13, 0.08, -0.21, 2.1, 0.86, eyeGlowMat, false);
    addBox(g, 0.14, 0.13, 0.08, 0.21, 2.1, 0.86, eyeGlowMat, false);
  } else {
    // Hop / Chibi tricksters (Duwende, Nuno, Tiyanak, Tarsier)
    addBox(g, 1.02, 0.96, 0.96, 0, 0.84, 0, bodyMat);
    addBox(g, 1.12, 0.22, 1.04, 0, 1.24, 0, accMat); // layered fiesta collar
    const head = new THREE.Mesh(new THREE.SphereGeometry(0.54, 12, 10), bodyMat);
    head.position.set(0, 1.66, 0);
    head.castShadow = true;
    g.add(head);
    // Stylized Salakot / festive pointed hat with brim
    const hat = new THREE.Mesh(new THREE.ConeGeometry(0.76, 0.74, 10), accMat);
    hat.position.set(0, 2.34, 0);
    g.add(hat);
    const hatRim = new THREE.Mesh(new THREE.TorusGeometry(0.72, 0.06, 6, 16), coreMat);
    hatRim.rotation.x = Math.PI / 2;
    hatRim.position.set(0, 1.98, 0);
    g.add(hatRim);

    leftArm = addBox(g, 0.26, 0.62, 0.26, -0.64, 0.96, 0.1, bodyMat);
    rightArm = addBox(g, 0.26, 0.62, 0.26, 0.64, 0.96, 0.1, bodyMat);
    addBox(g, 0.34, 0.34, 0.48, -0.28, 0.17, 0.08, accMat);
    addBox(g, 0.34, 0.34, 0.48, 0.28, 0.17, 0.08, accMat);
    attachTail(0.68, -0.5, 2);
    addBox(g, 0.14, 0.14, 0.08, -0.2, 1.7, 0.5, eyeGlowMat, false);
    addBox(g, 0.14, 0.14, 0.08, 0.2, 1.7, 0.5, eyeGlowMat, false);
  }

  // Rarity ground ring for Legendary+
  if (def.rarity === 'Legendary' || def.rarity === 'Mythic' || def.rarity === 'Celestial') {
    const rCol = RARITIES[def.rarity].color;
    const baseHalo = new THREE.Mesh(
      new THREE.RingGeometry(0.88, 1.12, 22),
      mat(rCol, 0.28, 0.3, rCol, 0.48)
    );
    baseHalo.rotation.x = -Math.PI / 2;
    baseHalo.position.y = 0.06;
    g.add(baseHalo);
  }

  const finalScale = Math.min(2.15, Math.max(0.74, size.scale * variant.scale * 0.78));
  g.scale.setScalar(finalScale);

  return { group: g, leftWing, rightWing, tailSegments, leftArm, rightArm, cape, haloRing };
}

export function buildFolkloreCreature(
  trophyId: string,
  variantId: TrophyVariantId = 'Normal',
  sizeTierId: SizeTierId = 'Normal'
): THREE.Group {
  return buildFolkloreCreatureRig(trophyId, variantId, sizeTierId).group;
}

// ============================================================================
// FULL LIVING BARANGAY WORLD BUILDER
// ============================================================================

export interface DynamicWorldRefs {
  tumbangCan: THREE.Mesh;
  palayokPivot: THREE.Group;
  palayokPot: THREE.Mesh;
  luksongBar: THREE.Mesh;
  paloPoleTopY: number;
  rangeTargets: Array<{ mesh: THREE.Group; baseX: number; z: number; speed: number; phase: number; span: number }>;
  dancingNpcs: Array<{ group: THREE.Group; phase: number; baseY: number }>;
  riverFoam: THREE.Mesh[];
  parols: THREE.Group[];
  bambooFronds: THREE.Group[];
  bahayAnchor: THREE.Group;
  dummyAnchor: THREE.Group;
  yardPenGroup: THREE.Group;
}

export function buildBarangayWorld(scene: THREE.Scene): DynamicWorldRefs {
  const world = new THREE.Group();
  scene.add(world);
  const bambooFronds: THREE.Group[] = [];

  // 1. EXPANSIVE SUNLIT GRASS TERRAIN
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(920, 920), mat('#6BC253', 0.92, 0.0));
  ground.rotation.x = -Math.PI / 2;
  ground.position.set(0, 0, -90);
  ground.receiveShadow = true;
  world.add(ground);

  // Barangay central plaza concrete walkways + stone border trim
  const roadMat = mat('#D6CFC0', 0.86, 0.02);
  addBox(world, 96, 0.08, 74, 0, 0.04, 2, roadMat, false);
  addBox(world, 12.6, 0.1, 48, 0, 0.05, -42, roadMat, false);
  addBox(world, 34, 0.08, 28, -32, 0.04, 52, mat('#7AD25E', 0.9, 0.0), false);

  // 2. CENTRAL COVERED BASKETBALL COURT (0, 0, 0)
  const courtGroup = new THREE.Group();
  world.add(courtGroup);

  const courtTex = makeCourtTexture();
  const courtPlane = new THREE.Mesh(
    new THREE.PlaneGeometry(24, 34),
    new THREE.MeshStandardMaterial({ map: courtTex, roughness: 0.6, metalness: 0.04 })
  );
  courtPlane.rotation.x = -Math.PI / 2;
  courtPlane.position.set(0, 0.12, 0);
  courtPlane.receiveShadow = true;
  courtGroup.add(courtPlane);

  // 8 Steel truss pillars with stone plinth bases & golden capitals
  const steelMat = mat('#1E3A8A', 0.42, 0.58);
  const plinthMat = mat('#D6D3D1', 0.84, 0.04);
  const goldTrim = mat('#EAB308', 0.3, 0.6);
  const pillarZ = [-17, -6, 6, 17];
  for (const z of pillarZ) {
    for (const sx of [-13.5, 13.5]) {
      addBox(courtGroup, 1.35, 1.1, 1.35, sx, 0.55, z, plinthMat);
      addCyl(courtGroup, 0.42, 0.48, 12.2, sx, 6.4, z, steelMat, 8);
      addBox(courtGroup, 1.05, 0.34, 1.05, sx, 12.4, z, goldTrim);
    }
  }
  // Roof fascia trim beams
  addBox(courtGroup, 0.45, 0.65, 35.5, -13.5, 12.6, 0, goldTrim);
  addBox(courtGroup, 0.45, 0.65, 35.5, 13.5, 12.6, 0, goldTrim);

  // Arched Fiesta Striped Canopy Roof
  const roofColors = ['#EF4444', '#FFD12A', '#2563EB', '#FFF8E1'];
  for (let i = 0; i < 8; i++) {
    const z = -16.2 + i * 4.62;
    const panelMat = mat(roofColors[i % roofColors.length], 0.58, 0.16);
    const leftRoof = addBox(courtGroup, 15.3, 0.34, 4.55, -7.1, 13.5, z, panelMat);
    leftRoof.rotation.z = 0.16;
    const rightRoof = addBox(courtGroup, 15.3, 0.34, 4.55, 7.1, 13.5, z, panelMat);
    rightRoof.rotation.z = -0.16;
  }

  // Twin Basketball Hoops
  for (const dir of [-1, 1]) {
    const z = dir * 15.6;
    addCyl(courtGroup, 0.24, 0.28, 5.6, 0, 2.8, z, mat('#334155', 0.48, 0.62), 8);
    addBox(courtGroup, 3.2, 2.1, 0.18, 0, 5.4, z - dir * 0.85, mat('#F8FAFC', 0.28, 0.12));
    addBox(courtGroup, 1.3, 0.9, 0.22, 0, 5.1, z - dir * 0.9, mat('#EF4444', 0.4), false);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.55, 0.06, 8, 18), mat('#F97316', 0.35, 0.6));
    rim.rotation.x = Math.PI / 2;
    rim.position.set(0, 4.65, z - dir * 1.45);
    courtGroup.add(rim);
  }

  // Bleachers along court sides
  for (const side of [-1, 1]) {
    for (let step = 0; step < 3; step++) {
      addBox(
        courtGroup,
        1.1,
        0.45,
        24,
        side * (16.2 + step * 1.15),
        0.5 + step * 0.65,
        0,
        mat(step % 2 === 0 ? '#B47A40' : '#9A6330', 0.8)
      );
    }
  }

  // Swaying Bamboo Planters flanking court corners & walkways
  for (const [bx, bz] of [
    [-15.5, 20.5],
    [15.5, 20.5],
    [-15.5, -20.5],
    [15.5, -20.5],
    [-7.5, -46],
    [7.5, -46],
  ]) {
    const planter = buildBambooPlanter(bambooFronds);
    planter.position.set(bx, 0, bz);
    world.add(planter);
  }

  // Stylized Street Lamps around plaza & bridge entrance
  for (const [lx, lz, rot] of [
    [-11, 27, 0],
    [11, 27, Math.PI],
    [-25, 4, 0],
    [25, 4, Math.PI],
    [-7.5, -36, 0],
    [7.5, -36, Math.PI],
  ]) {
    const lamp = buildStreetLamp();
    lamp.position.set(lx, 0, lz);
    lamp.rotation.y = rot;
    world.add(lamp);
  }

  // Stylized Philippine Jeepney & Barangay Tricycle parked by the plaza!
  const jeepney = buildPhilippineJeepney();
  jeepney.position.set(-24, 0, 18);
  jeepney.rotation.y = 0.42;
  world.add(jeepney);

  const tricycle = buildBarangayTricycle();
  tricycle.position.set(22, 0, 32);
  tricycle.rotation.y = -0.65;
  world.add(tricycle);

  // Banderitas & Parol lanterns
  const parols: THREE.Group[] = [];
  courtGroup.add(buildBanderitasString(new THREE.Vector3(-13.5, 11.8, -17), new THREE.Vector3(13.5, 11.8, 17), 2.2, 16));
  courtGroup.add(buildBanderitasString(new THREE.Vector3(13.5, 11.8, -17), new THREE.Vector3(-13.5, 11.8, 17), 2.2, 16));
  courtGroup.add(buildBanderitasString(new THREE.Vector3(-13.5, 11.5, 0), new THREE.Vector3(40, 9.5, 0), 2.4, 16));
  courtGroup.add(buildBanderitasString(new THREE.Vector3(-13.5, 11.5, -14), new THREE.Vector3(-38, 9.5, -14), 2.0, 12));

  for (const [x, y, z, col] of [
    [0, 11.6, 0, '#FFD12A'],
    [-8, 10.8, 10, '#EF4444'],
    [8, 10.8, 10, '#38BDF8'],
    [-8, 10.8, -10, '#22C55E'],
    [8, 10.8, -10, '#EC4899'],
  ] as Array<[number, number, number, string]>) {
    const p = buildParolLantern(col);
    p.position.set(x, y, z);
    courtGroup.add(p);
    parols.push(p);
  }

  // 3. FIESTA STAGE & DANCING NPCS (0, 0, -28)
  const stageGroup = new THREE.Group();
  stageGroup.position.set(0, 0, -28);
  world.add(stageGroup);
  addBox(stageGroup, 16.4, 1.5, 7.2, 0, 0.75, 0, mat('#9A5B2C', 0.78));
  addBox(stageGroup, 16.8, 0.32, 7.6, 0, 1.56, 0, mat('#EF4444', 0.6));
  addCyl(stageGroup, 0.3, 0.35, 7.2, -7.4, 5.1, -2.8, mat('#FFD12A', 0.45, 0.35), 8);
  addCyl(stageGroup, 0.3, 0.35, 7.2, 7.4, 5.1, -2.8, mat('#FFD12A', 0.45, 0.35), 8);
  const stageSign = buildSignBoard('MALIGAYANG FIESTA!', 'BARANGAY LARO NG LAHI', '#EF4444', 13.5, 3.1);
  stageSign.position.set(0, 6.8, -2.8);
  stageGroup.add(stageSign);

  const dancingNpcs: DynamicWorldRefs['dancingNpcs'] = [];
  const npcColors = ['#EF4444', '#22C55E', '#A855F7', '#F97316', '#EC4899'];
  for (const [idx, [x, y, z]] of ([
    [-4.5, 1.7, -27],
    [4.5, 1.7, -27],
    [-19, 0, 14],
    [19, 0, 14],
    [-18, 0, -10],
  ] as Array<[number, number, number]>).entries()) {
    const npc = new THREE.Group();
    npc.position.set(x, y, z);
    addBox(npc, 0.9, 1.1, 0.55, 0, 1.35, 0, mat(npcColors[idx % npcColors.length], 0.58));
    addBox(npc, 0.75, 0.75, 0.75, 0, 2.3, 0, mat('#E6B08A', 0.68));
    addBox(npc, 0.38, 0.85, 0.42, -0.22, 0.42, 0, mat('#1E293B', 0.78));
    addBox(npc, 0.38, 0.85, 0.42, 0.22, 0.42, 0, mat('#1E293B', 0.78));
    world.add(npc);
    dancingNpcs.push({ group: npc, phase: idx * 1.4, baseY: y });
  }

  // 4. BARANGAY RIVER & ARCHED FOOTBRIDGE (z = -52..-64)
  const river = new THREE.Mesh(
    new THREE.PlaneGeometry(520, 14),
    new THREE.MeshStandardMaterial({
      color: '#2DA8E0',
      roughness: 0.16,
      metalness: 0.28,
      emissive: new THREE.Color('#0284C7'),
      emissiveIntensity: 0.16,
    })
  );
  river.rotation.x = -Math.PI / 2;
  river.position.set(0, 0.06, -58);
  world.add(river);

  addBox(world, 520, 0.82, 1.5, 0, 0.41, -50.6, mat('#A8A69E', 0.84), false);
  addBox(world, 520, 0.82, 1.5, 0, 0.41, -65.4, mat('#A8A69E', 0.84), false);

  const riverFoam: THREE.Mesh[] = [];
  for (let i = 0; i < 16; i++) {
    const foam = new THREE.Mesh(new THREE.PlaneGeometry(5.5, 0.55), mat('#E0F2FE', 0.4, 0.1, '#FFFFFF', 0.22));
    foam.rotation.x = -Math.PI / 2;
    foam.position.set(-70 + i * 10, 0.12, -55 - (i % 3) * 3);
    world.add(foam);
    riverFoam.push(foam);
  }

  const bridgeGroup = new THREE.Group();
  world.add(bridgeGroup);
  for (let i = 0; i < 10; i++) {
    const t = i / 9;
    const z = -50.5 - t * 15;
    const archY = 0.5 + Math.sin(t * Math.PI) * 1.35;
    addBox(bridgeGroup, 9.2, 0.35, 1.7, 0, archY, z, mat('#B47A40', 0.8));
  }
  for (const side of [-4.4, 4.4]) {
    for (let i = 0; i <= 4; i++) {
      const t = i / 4;
      const z = -51 - t * 14;
      const archY = 0.5 + Math.sin(t * Math.PI) * 1.35;
      addCyl(bridgeGroup, 0.22, 0.25, 2.2, side, archY + 1.1, z, mat('#784A24', 0.82), 8);
      if (i === 0 || i === 4) {
        const lantern = new THREE.Mesh(
          new THREE.SphereGeometry(0.32, 8, 8),
          mat('#FEF08A', 0.25, 0.05, '#F59E0B', 0.42)
        );
        lantern.position.set(side, archY + 2.38, z);
        bridgeGroup.add(lantern);
      }
    }
    const rail = addBox(bridgeGroup, 0.25, 0.24, 15.2, side, 2.65, -58, mat('#9A5B2C', 0.78));
    rail.castShadow = true;
  }

  // 5. FOUR PHYSICAL 3D MINIGAME BOOTHS
  // 5A. TUMBANG PRESO
  const tumbangGroup = new THREE.Group();
  world.add(tumbangGroup);
  const tpPad = buildEntryPad('#38BDF8', 2.8);
  tpPad.position.set(42, 0.08, 0);
  tumbangGroup.add(tpPad);
  addBox(tumbangGroup, 18, 0.1, 7, 50, 0.05, 0, mat('#D6D3D1', 0.86), false);
  const chalkCircle = new THREE.Mesh(new THREE.RingGeometry(1.4, 1.75, 24), mat('#FFFFFF', 0.78));
  chalkCircle.rotation.x = -Math.PI / 2;
  chalkCircle.position.set(56, 0.12, 0);
  tumbangGroup.add(chalkCircle);
  const tumbangCan = addCyl(tumbangGroup, 0.55, 0.55, 1.55, 56, 0.88, 0, mat('#E2E8F0', 0.2, 0.86), 16);
  tumbangCan.add(new THREE.Mesh(new THREE.CylinderGeometry(0.57, 0.57, 0.78, 16), mat('#EF4444', 0.48, 0.2)));
  addCyl(tumbangGroup, 0.26, 0.3, 7.6, 56, 3.8, -5.2, mat('#38BDF8', 0.56), 8);
  addCyl(tumbangGroup, 0.26, 0.3, 7.6, 56, 3.8, 5.2, mat('#38BDF8', 0.56), 8);
  const tpSign = buildSignBoard('TUMBANG PRESO', 'GAME 1 · THROW TSINELAS', '#0284C7', 9.2, 2.7);
  tpSign.position.set(56, 7.5, 0);
  tpSign.rotation.y = -Math.PI / 2;
  tumbangGroup.add(tpSign);

  // 5B. HAMPAS PALAYOK
  const palayokGroup = new THREE.Group();
  world.add(palayokGroup);
  const hpPad = buildEntryPad('#FFA826', 2.8);
  hpPad.position.set(29, 0.08, 22);
  palayokGroup.add(hpPad);
  addCyl(palayokGroup, 0.28, 0.32, 9.0, 38, 4.5, 17.2, mat('#A3BE4C', 0.78), 8);
  addCyl(palayokGroup, 0.28, 0.32, 9.0, 38, 4.5, 26.8, mat('#A3BE4C', 0.78), 8);
  addBox(palayokGroup, 0.6, 0.6, 10.6, 38, 8.8, 22, mat('#A3BE4C', 0.78));
  const hpSign = buildSignBoard('HAMPAS PALAYOK', 'GAME 2 · SMASH THE POT', '#EA580C', 9.2, 2.7);
  hpSign.position.set(38, 10.3, 22);
  hpSign.rotation.y = -Math.PI / 2;
  palayokGroup.add(hpSign);

  const palayokPivot = new THREE.Group();
  palayokPivot.position.set(38, 8.6, 22);
  palayokGroup.add(palayokPivot);
  addCyl(palayokPivot, 0.07, 0.07, 5.0, 0, -2.5, 0, mat('#D6C098', 0.88), 6);
  const palayokPot = new THREE.Mesh(new THREE.SphereGeometry(1.25, 14, 12), mat('#C2592B', 0.68, 0.08));
  palayokPot.scale.set(1.05, 0.92, 1.05);
  palayokPot.position.set(0, -5.2, 0);
  palayokPot.castShadow = true;
  const potBand = new THREE.Mesh(new THREE.TorusGeometry(1.18, 0.1, 8, 20), mat('#FFD12A', 0.3, 0.55));
  potBand.rotation.x = Math.PI / 2;
  palayokPot.add(potBand);
  palayokPivot.add(palayokPot);

  // 5C. LUKSONG TINIK
  const luksongGroup = new THREE.Group();
  world.add(luksongGroup);
  const ltPad = buildEntryPad('#22C55E', 2.8);
  ltPad.position.set(20, 0.08, -30);
  luksongGroup.add(ltPad);
  addBox(luksongGroup, 14, 0.16, 7.5, 30, 0.08, -34, mat('#16A34A', 0.78), false);
  addCyl(luksongGroup, 0.22, 0.25, 6.2, 30, 3.1, -37.2, mat('#22C55E', 0.58), 8);
  addCyl(luksongGroup, 0.22, 0.25, 6.2, 30, 3.1, -30.8, mat('#22C55E', 0.58), 8);
  const luksongBar = addBox(luksongGroup, 0.38, 0.38, 6.4, 30, 2.2, -34, mat('#FFD12A', 0.28, 0.3, '#FFD12A', 0.42));
  const ltSign = buildSignBoard('LUKSONG TINIK', 'GAME 3 · LEAP THE BAR', '#16A34A', 8.8, 2.6);
  ltSign.position.set(30, 7.4, -34);
  ltSign.rotation.y = -Math.PI / 4;
  luksongGroup.add(ltSign);

  // 5D. PALO SEBO
  const paloGroup = new THREE.Group();
  world.add(paloGroup);
  const psPad = buildEntryPad('#EF4444', 2.8);
  psPad.position.set(-22, 0.08, -28);
  paloGroup.add(psPad);
  addCyl(paloGroup, 4.4, 4.6, 0.35, -30, 0.175, -34, mat('#DC2626', 0.76), 20);
  const paloPoleTopY = 18.0;
  addCyl(paloGroup, 0.42, 0.56, paloPoleTopY, -30, paloPoleTopY / 2, -34, mat('#B9D645', 0.26, 0.18), 14);
  for (let y = 2; y < paloPoleTopY; y += 2.2) {
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.48, 0.06, 6, 16), mat('#7C962A', 0.58));
    ring.rotation.x = Math.PI / 2;
    ring.position.set(-30, y, -34);
    paloGroup.add(ring);
  }
  addBox(paloGroup, 2.8, 1.5, 0.16, -28.6, paloPoleTopY - 0.5, -34, mat('#FFD12A', 0.38, 0.22, '#FFD12A', 0.32));
  const pouch = new THREE.Mesh(new THREE.SphereGeometry(0.75, 10, 10), mat('#EF4444', 0.46, 0.2, '#EF4444', 0.22));
  pouch.position.set(-30, paloPoleTopY + 0.55, -34);
  paloGroup.add(pouch);
  const psSign = buildSignBoard('PALO SEBO', 'GAME 4 · CLIMB TO SUMMIT', '#DC2626', 8.8, 2.6);
  psSign.position.set(-30, 7.6, -39.5);
  psSign.rotation.y = Math.PI / 5;
  paloGroup.add(psSign);

  // 6. SARI-SARI STORE (Enriched with striped awning ribs, wood counter trim & colorful jars)
  const storeGroup = new THREE.Group();
  world.add(storeGroup);
  const storePad = buildEntryPad('#FFD12A', 2.8);
  storePad.position.set(30, 0.08, -14);
  storeGroup.add(storePad);
  addBox(storeGroup, 7.8, 0.5, 9.6, 39, 0.25, -16, mat('#A8A29E', 0.86));
  addBox(storeGroup, 7.4, 5.2, 9.0, 39, 3.0, -16, mat('#FFF8E1', 0.72));
  // Striped awning overhang
  for (let i = 0; i < 9; i++) {
    const slat = addBox(
      storeGroup,
      2.6,
      0.24,
      1.05,
      34.8,
      5.55,
      -20.2 + i * 1.05,
      mat(i % 2 === 0 ? '#EF4444' : '#FFD12A', 0.52)
    );
    slat.rotation.z = 0.24;
  }
  // Layered wooden counter + candy jars
  addBox(storeGroup, 1.8, 1.45, 7.4, 34.9, 1.2, -16, mat('#B47A40', 0.76));
  addBox(storeGroup, 2.0, 0.2, 7.6, 34.9, 1.98, -16, mat('#78350F', 0.72));
  const jarColors = ['#EF4444', '#22C55E', '#38BDF8', '#FFD12A', '#EC4899'];
  jarColors.forEach((hex, idx) => {
    addCyl(storeGroup, 0.26, 0.26, 0.58, 34.8, 2.38, -18.4 + idx * 1.2, mat(hex, 0.22, 0.15, hex, 0.15), 10, false);
  });
  const storeSign = buildSignBoard('SARI-SARI STORE', 'LAUNCHERS · COSMETICS · ODDS', '#D97706', 9.2, 2.7);
  storeSign.position.set(34.6, 7.0, -16);
  storeSign.rotation.y = -Math.PI / 2;
  storeGroup.add(storeSign);

  // 7. GACHA PALAYOK SHRINE ARCH (Tiered stone steps, golden arch columns & glowing display pots)
  const gachaGroup = new THREE.Group();
  world.add(gachaGroup);
  const gachaPad = buildEntryPad('#A855F7', 2.8);
  gachaPad.position.set(-30, 0.08, -12);
  gachaGroup.add(gachaPad);
  // Tiered stone shrine platform
  addBox(gachaGroup, 8.6, 0.55, 10.6, -39, 0.275, -14, mat('#A8A29E', 0.84));
  addBox(gachaGroup, 7.4, 1.1, 9.4, -39, 1.05, -14, mat('#581C87', 0.65));
  addBox(gachaGroup, 7.7, 0.2, 9.7, -39, 1.65, -14, goldTrim);
  // Twin shrine columns with gold bands
  for (const pz of [-18.2, -9.8]) {
    addBox(gachaGroup, 1.1, 0.8, 1.1, -39, 2.0, pz, plinthMat);
    addCyl(gachaGroup, 0.34, 0.38, 6.4, -39, 4.9, pz, mat('#7E22CE', 0.5, 0.25), 10);
    addCyl(gachaGroup, 0.44, 0.44, 0.28, -39, 6.8, pz, goldTrim, 10);
  }
  // Ornate arch canopy beam
  addBox(gachaGroup, 2.1, 0.72, 10.2, -39, 8.2, -14, mat('#581C87', 0.55));
  addBox(gachaGroup, 2.4, 0.22, 10.6, -39, 8.62, -14, goldTrim);
  // Display Palayok pots
  for (const [idx, hex] of ['#C2592B', '#FFD12A', '#2DF5D8'].entries()) {
    const pot = new THREE.Mesh(new THREE.SphereGeometry(1.12, 14, 12), mat(hex, 0.25, 0.55, hex, 0.28));
    pot.position.set(-38.5, 2.82, -16.8 + idx * 2.8);
    pot.castShadow = true;
    gachaGroup.add(pot);
  }
  const gachaSign = buildSignBoard('GACHA PALAYOK', 'SMASH CRATES FOR FOLKLORE!', '#9333EA', 9.2, 2.7);
  gachaSign.position.set(-35.4, 7.2, -14);
  gachaSign.rotation.y = Math.PI / 2;
  gachaGroup.add(gachaSign);

  // 8. PERSONAL BAHAY LOT (-34, 0, 54) + TRAINING DUMMY + ROAMING FOLKLORE YARD
  const bahayLotGroup = new THREE.Group();
  world.add(bahayLotGroup);
  const lotPad = buildEntryPad('#A3BE4C', 2.8);
  lotPad.position.set(-24, 0.08, 46);
  bahayLotGroup.add(lotPad);

  const fenceMat = mat('#A3BE4C', 0.8);
  addBox(bahayLotGroup, 34, 1.6, 0.35, -34, 0.8, 67, fenceMat);
  addBox(bahayLotGroup, 0.35, 1.6, 26, -51, 0.8, 54, fenceMat);
  addBox(bahayLotGroup, 0.35, 1.6, 26, -17, 0.8, 54, fenceMat);
  addBox(bahayLotGroup, 14, 1.6, 0.35, -44, 0.8, 41, fenceMat);

  const lotSign = buildSignBoard('MY BAHAY LOT', 'HOME · TRAINING DUMMY · YARD', '#65A30D', 8.8, 2.6);
  lotSign.position.set(-34, 5.5, 41);
  bahayLotGroup.add(lotSign);

  const bahayAnchor = new THREE.Group();
  bahayAnchor.position.set(-38, 0, 58);
  bahayLotGroup.add(bahayAnchor);

  const dummyAnchor = new THREE.Group();
  dummyAnchor.position.set(-22, 0, 54);
  bahayLotGroup.add(dummyAnchor);

  const dummyPad = buildEntryPad('#F97316', 2.4);
  dummyPad.position.set(-22, 0.08, 49.5);
  bahayLotGroup.add(dummyPad);

  const yardPenGroup = new THREE.Group();
  bahayLotGroup.add(yardPenGroup);

  // 9. OPEN FIESTA RANGE (10 Biomes with crisp lane dividers, glowing biome transition arches & patrolling silhouettes)
  const rangeGroup = new THREE.Group();
  world.add(rangeGroup);
  const rangePad = buildEntryPad('#2DF5D8', 3.4);
  rangePad.position.set(0, 0.08, -76);
  rangeGroup.add(rangePad);

  const rangeSign = buildSignBoard('OPEN FIESTA RANGE', 'GAME 5 · 10 BIOMES · 80 FOLKLORE', '#0D9488', 12.5, 3.0);
  rangeSign.position.set(0, 7.6, -73);
  rangeGroup.add(rangeSign);

  // Crisp glowing range border & center lane guide lines
  addBox(rangeGroup, 0.55, 0.09, 264, -33.2, 0.09, -214, mat('#FFFBEB', 0.5, 0.1), false);
  addBox(rangeGroup, 0.55, 0.09, 264, 33.2, 0.09, -214, mat('#FFFBEB', 0.5, 0.1), false);
  addBox(rangeGroup, 0.35, 0.09, 264, 0, 0.09, -214, mat('#FFD12A', 0.45, 0.2), false);

  const rangeTargets: DynamicWorldRefs['rangeTargets'] = [];
  BIOME_ORDER.forEach((bid, idx) => {
    const b = BIOMES[bid];
    const zStart = -82 - idx * 26;
    const zCenter = zStart - 13;

    // Colored biome strip + crisp divider bar
    const strip = new THREE.Mesh(new THREE.PlaneGeometry(66, 25.4), mat(b.color, 0.84, 0.05));
    strip.rotation.x = -Math.PI / 2;
    strip.position.set(0, 0.07, zCenter);
    strip.receiveShadow = true;
    rangeGroup.add(strip);

    // Crisp transition border strip between biomes
    addBox(rangeGroup, 67, 0.14, 0.65, 0, 0.08, zStart, mat(b.accentColor, 0.45, 0.25), false);

    // Layered stone-based biome gate pillars + biome lantern globes
    for (const gx of [-33, 33]) {
      addBox(rangeGroup, 1.5, 0.9, 1.5, gx, 0.45, zStart, plinthMat);
      addCyl(rangeGroup, 0.38, 0.44, 5.6, gx, 3.3, zStart, mat(b.accentColor, 0.46, 0.35), 8);
      const orb = new THREE.Mesh(
        new THREE.SphereGeometry(0.55, 10, 10),
        mat(b.color, 0.24, 0.15, b.color, 0.45)
      );
      orb.position.set(gx, 6.45, zStart);
      rangeGroup.add(orb);
    }

    const gateSign = buildSignBoard(b.name.toUpperCase(), `${b.minDist}–${b.maxDist} STUDS`, b.color, 7.8, 2.1);
    gateSign.position.set(27, 4.4, zStart);
    rangeGroup.add(gateSign);

    for (let t = 0; t < 2; t++) {
      const sampleTid = b.trophyIds[(t * 3) % b.trophyIds.length];
      const creature = buildFolkloreCreature(sampleTid, t === 1 && idx >= 6 ? 'Golden' : 'Normal', 'Big');
      const tz = zCenter + (t === 0 ? -4 : 5);
      creature.position.set(0, 0, tz);
      rangeGroup.add(creature);
      rangeTargets.push({
        mesh: creature,
        baseX: 0,
        z: tz,
        speed: 0.7 + idx * 0.1 + t * 0.35,
        phase: idx * 1.1 + t * Math.PI,
        span: 18 + (idx % 3) * 4,
      });
    }
  });

  // 10. NATURAL OUTDOOR HORIZON: TROPICAL TREES & HILLS
  const treeSpots: Array<[number, number, 'palm' | 'mango']> = [
    [-54, 18, 'palm'],
    [-58, -6, 'mango'],
    [-52, -36, 'palm'],
    [58, 28, 'palm'],
    [62, -24, 'mango'],
    [48, -42, 'palm'],
    [-12, 48, 'mango'],
    [16, 46, 'palm'],
    [34, 48, 'mango'],
    [-56, 46, 'palm'],
    [64, 4, 'mango'],
    [-62, 34, 'mango'],
    [-46, -88, 'palm'],
    [46, -98, 'palm'],
    [-48, -148, 'mango'],
    [48, -168, 'palm'],
  ];
  for (const [x, z, kind] of treeSpots) {
    const tree = buildTropicalTree(kind);
    tree.position.set(x, 0, z);
    tree.rotation.y = (x * 0.3 + z * 0.2) % (Math.PI * 2);
    world.add(tree);
  }

  const hillMat1 = mat('#4FA84B', 0.94, 0.0);
  const hillMat2 = mat('#3D8E45', 0.96, 0.0);
  const hills: Array<[number, number, number, number]> = [
    [-145, 110, 62, 26],
    [0, 145, 78, 32],
    [145, 105, 68, 28],
    [-150, -30, 58, 24],
    [150, -35, 64, 26],
    [-140, -180, 74, 34],
    [140, -200, 78, 36],
  ];
  hills.forEach(([x, z, r, h], idx) => {
    const hill = new THREE.Mesh(new THREE.SphereGeometry(r, 18, 12), idx % 2 === 0 ? hillMat1 : hillMat2);
    hill.scale.set(1.3, h / r, 1.0);
    hill.position.set(x, -h * 0.25, z);
    world.add(hill);
  });

  return {
    tumbangCan,
    palayokPivot,
    palayokPot,
    luksongBar,
    paloPoleTopY,
    rangeTargets,
    dancingNpcs,
    riverFoam,
    parols,
    bambooFronds,
    bahayAnchor,
    dummyAnchor,
    yardPenGroup,
  };
}
