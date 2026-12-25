import React, { useEffect, useImperativeHandle, useRef } from 'react';
import * as THREE from 'three';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import {
  BIOMES,
  MINIGAMES,
  ProgressionGameId,
  SIZE_TIERS,
  SizeTierId,
  TROPHIES_BY_ID,
  Vec3,
} from '../config/gameConfig';
import { TrophyInstance } from '../game/gameStore';
import {
  ArticulatedCreatureRig,
  buildBahayModel,
  buildBarangayWorld,
  buildFolkloreCreatureRig,
  buildPlayerAvatar,
  buildTrainingDummy,
  DynamicWorldRefs,
  PlayerAvatarRig,
  updateAvatarLauncher,
} from './proceduralBuilders';

export type StationId =
  | 'TumbangPreso'
  | 'HampasPalayok'
  | 'LuksongTinik'
  | 'PaloSebo'
  | 'OpenRange'
  | 'SariSariStore'
  | 'GachaPalayok'
  | 'TrainingDummy'
  | 'MyBahay';

export interface NearbyStationInfo {
  id: StationId;
  label: string;
  actionText: string;
  accentColor: string;
}

export interface BarangayCanvasHandle {
  teleportTo: (pos: Vec3, lookAt?: Vec3) => void;
  triggerTumbangThrow: (hit: boolean, golden: boolean) => void;
  triggerPalayokSmash: (hit: boolean) => void;
  triggerLuksongJump: (cleared: boolean, barHeight: number) => void;
  setPaloSeboProgress: (progress01: number, summitBurst?: boolean) => void;
  triggerRangeShot: (targetDist: number, colorHex: string) => void;
  setRangeAimDist: (targetDist: number) => void;
  triggerDummyHit: () => void;
}

interface BarangayCanvasProps {
  houseStage: number;
  dummyStage: number;
  equippedGearId: string;
  equippedCosmetics: Record<string, boolean>;
  equippedTrailId: string | null;
  yardTrophies: TrophyInstance[];
  activeGame: ProgressionGameId | null;
  onNearbyStationChange: (station: NearbyStationInfo | null) => void;
  onCanvasTap?: () => void;
}

interface Particle {
  mesh: THREE.Mesh;
  vel: THREE.Vector3;
  life: number;
  maxLife: number;
  rotSpeed: number;
  gravity: number;
}

interface ImpactRing {
  mesh: THREE.Mesh;
  life: number;
  maxLife: number;
  maxScale: number;
}

interface RoamingCreature {
  uid: string;
  rig: ArticulatedCreatureRig;
  moveStyle: 'hop' | 'stride' | 'fly' | 'float';
  sizeTier: SizeTierId;
  auraColor: string;
  currentYaw: number;
  targetX: number;
  targetZ: number;
  phase: number;
  speed: number;
  sparkleTimer: number;
}

const HIGH_SIZE_TIERS = new Set<SizeTierId>(['Large', 'Huge', 'Massive', 'Gigantic', 'Colossal']);

const STATIONS: Array<{ id: StationId; pos: Vec3; radius: number; label: string; actionText: string; accentColor: string }> = [
  { id: 'TumbangPreso', pos: { x: 42, y: 0, z: 0 }, radius: 5.5, label: 'TUMBANG PRESO', actionText: 'Play Tumbang Preso', accentColor: '#38BDF8' },
  { id: 'HampasPalayok', pos: { x: 29, y: 0, z: 22 }, radius: 5.5, label: 'HAMPAS PALAYOK', actionText: 'Play Hampas Palayok', accentColor: '#FFA826' },
  { id: 'LuksongTinik', pos: { x: 20, y: 0, z: -30 }, radius: 5.5, label: 'LUKSONG TINIK', actionText: 'Play Luksong Tinik', accentColor: '#22C55E' },
  { id: 'PaloSebo', pos: { x: -22, y: 0, z: -28 }, radius: 5.5, label: 'PALO SEBO', actionText: 'Play Palo Sebo', accentColor: '#EF4444' },
  { id: 'OpenRange', pos: { x: 0, y: 0, z: -76 }, radius: 6.5, label: 'OPEN FIESTA RANGE', actionText: 'Enter Open Range', accentColor: '#2DF5D8' },
  { id: 'SariSariStore', pos: { x: 30, y: 0, z: -14 }, radius: 5.5, label: 'SARI-SARI STORE', actionText: 'Open Sari-Sari Store', accentColor: '#FFD12A' },
  { id: 'GachaPalayok', pos: { x: -30, y: 0, z: -12 }, radius: 5.5, label: 'GACHA PALAYOK', actionText: 'Open Palayok Crates', accentColor: '#A855F7' },
  { id: 'TrainingDummy', pos: { x: -22, y: 0, z: 49.5 }, radius: 5.5, label: 'TRAINING DUMMY', actionText: 'Train Throw Power', accentColor: '#F97316' },
  { id: 'MyBahay', pos: { x: -24, y: 0, z: 46 }, radius: 5.2, label: 'MY BAHAY YARD', actionText: 'Manage Folklore Yard', accentColor: '#A3BE4C' },
];

function shortestAngleDiff(a: number, b: number): number {
  let diff = ((b - a + Math.PI) % (Math.PI * 2)) - Math.PI;
  if (diff < -Math.PI) diff += Math.PI * 2;
  return diff;
}

export const BarangayCanvas = React.forwardRef<BarangayCanvasHandle, BarangayCanvasProps>(
  function BarangayCanvas(
    {
      houseStage,
      dummyStage,
      equippedGearId,
      equippedCosmetics,
      equippedTrailId,
      yardTrophies,
      activeGame,
      onNearbyStationChange,
      onCanvasTap,
    },
    ref
  ) {
    const mountRef = useRef<HTMLDivElement | null>(null);

    const activeGameRef = useRef<ProgressionGameId | null>(activeGame);
    activeGameRef.current = activeGame;
    const cosmeticsRef = useRef<Record<string, boolean>>(equippedCosmetics);
    cosmeticsRef.current = equippedCosmetics;
    const trailRef = useRef<string | null>(equippedTrailId);
    trailRef.current = equippedTrailId;
    const onNearbyRef = useRef(onNearbyStationChange);
    onNearbyRef.current = onNearbyStationChange;
    const onCanvasTapRef = useRef(onCanvasTap);
    onCanvasTapRef.current = onCanvasTap;

    const sceneRefs = useRef<{
      scene: THREE.Scene;
      world: DynamicWorldRefs;
      avatar: PlayerAvatarRig;
      playerPos: THREE.Vector3;
      playerYaw: number;
      camYaw: number;
      camPitch: number;
      camDist: number;
      particles: Particle[];
      impactRings: ImpactRing[];
      particleGeo: THREE.BoxGeometry;
      ringGeo: THREE.RingGeometry;
      projectileMesh: THREE.Mesh;
      projectileActive: boolean;
      projectileIsRange: boolean;
      projectileColor: string;
      projectileStart: THREE.Vector3;
      projectileEnd: THREE.Vector3;
      projectileT: number;
      projectileDuration: number;
      projectileTracerTimer: number;
      projectileOnArrive: (() => void) | null;
      canFlyT: number;
      canVel: THREE.Vector3;
      potRespawnT: number;
      jumpAnimT: number;
      jumpCleared: boolean;
      luksongBarHeight: number;
      paloProgress: number;
      dummyRecoil: number;
      rangeAimRing: THREE.Mesh;
      rangeAimDist: number;
      roamingCreatures: RoamingCreature[];
      trailTimer: number;
      spawnBurst: (pos: THREE.Vector3, colors: string[], count?: number, gravity?: number) => void;
      spawnImpactRing: (pos: THREE.Vector3, colorHex: string, maxScale?: number) => void;
    } | null>(null);

    useImperativeHandle(
      ref,
      () => ({
        teleportTo(pos: Vec3, lookAt?: Vec3) {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.playerPos.set(pos.x, 0, pos.z);
          if (lookAt) {
            const dx = lookAt.x - pos.x;
            const dz = lookAt.z - pos.z;
            sr.playerYaw = Math.atan2(dx, dz);
            sr.camYaw = sr.playerYaw + Math.PI;
          }
        },
        triggerTumbangThrow(hit: boolean, golden: boolean) {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.playerPos.set(42, 0, 0);
          sr.playerYaw = Math.PI / 2;
          const col = golden ? '#FFD12A' : '#38BDF8';
          const pMat = sr.projectileMesh.material as THREE.MeshStandardMaterial;
          pMat.color.set(col);
          pMat.emissive.set(golden ? '#F59E0B' : '#0284C7');
          sr.projectileMesh.scale.set(0.65, 0.2, 1.15);
          sr.projectileStart.set(42.8, 1.8, 0);
          sr.projectileEnd.set(56, hit ? 1.1 : 0.4, hit ? 0 : Math.random() > 0.5 ? 2.6 : -2.6);
          sr.projectileT = 0;
          sr.projectileDuration = 0.42;
          sr.projectileIsRange = false;
          sr.projectileColor = col;
          sr.projectileActive = true;
          sr.projectileMesh.visible = true;
          sr.projectileOnArrive = () => {
            if (hit) {
              sr.canFlyT = 1.15;
              sr.canVel.set(9, 10, (Math.random() - 0.5) * 6);
              sr.spawnBurst(new THREE.Vector3(56, 1.2, 0), ['#FFD12A', '#38BDF8', '#FFFFFF'], 18);
              sr.spawnImpactRing(new THREE.Vector3(56, 0.25, 0), '#FFD12A', 4.5);
            } else {
              sr.spawnBurst(sr.projectileEnd, ['#CBD5E1', '#94A3B8'], 8);
            }
          };
        },
        triggerPalayokSmash(hit: boolean) {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.playerPos.set(34.5, 0, 22);
          sr.playerYaw = Math.PI / 2;
          if (hit) {
            sr.world.palayokPot.visible = false;
            sr.potRespawnT = 1.2;
            sr.spawnBurst(new THREE.Vector3(38, 3.4, 22), ['#C2592B', '#FFD12A', '#EF4444', '#22C55E', '#38BDF8'], 28);
            sr.spawnImpactRing(new THREE.Vector3(38, 0.25, 22), '#FFA826', 6.0);
          } else {
            sr.spawnBurst(new THREE.Vector3(36.8, 2.6, 22), ['#E2E8F0', '#94A3B8'], 8);
          }
        },
        triggerLuksongJump(cleared: boolean, barHeight: number) {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.luksongBarHeight = barHeight;
          sr.jumpCleared = cleared;
          sr.jumpAnimT = 0.01;
          if (cleared) {
            sr.spawnBurst(new THREE.Vector3(30, barHeight + 0.6, -34), ['#22C55E', '#FFD12A'], 16);
            sr.spawnImpactRing(new THREE.Vector3(38, 0.22, -34), '#22C55E', 4.0);
          }
        },
        setPaloSeboProgress(progress01: number, summitBurst = false) {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.paloProgress = Math.max(0, Math.min(1, progress01));
          if (summitBurst) {
            sr.spawnBurst(new THREE.Vector3(-30, sr.world.paloPoleTopY, -34), ['#FFD12A', '#EF4444', '#38BDF8', '#22C55E'], 32);
          }
        },
        setRangeAimDist(targetDist: number) {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.rangeAimDist = targetDist;
          const worldZ = -82 - (targetDist / 500) * 260;
          sr.rangeAimRing.position.set(0, 0.2, worldZ);
        },
        triggerRangeShot(targetDist: number, colorHex: string) {
          const sr = sceneRefs.current;
          if (!sr) return;
          const worldZ = -82 - (targetDist / 500) * 260;
          const pMat = sr.projectileMesh.material as THREE.MeshStandardMaterial;
          pMat.color.set(colorHex);
          pMat.emissive.set(colorHex);
          sr.projectileMesh.scale.set(0.95, 0.95, 2.1);
          sr.projectileStart.set(0, 2.4, -76);
          sr.projectileEnd.set(0, 1.4, worldZ);
          sr.projectileT = 0;
          sr.projectileDuration = Math.min(0.9, 0.44 + targetDist / 950);
          sr.projectileIsRange = true;
          sr.projectileColor = colorHex;
          sr.projectileTracerTimer = 0;
          sr.projectileActive = true;
          sr.projectileMesh.visible = true;
          sr.projectileOnArrive = () => {
            sr.spawnBurst(new THREE.Vector3(0, 1.8, worldZ), [colorHex, '#FFD12A', '#FFFFFF'], 28);
            sr.spawnImpactRing(new THREE.Vector3(0, 0.26, worldZ), colorHex, 9.5);
            sr.spawnImpactRing(new THREE.Vector3(0, 0.3, worldZ), '#FFD12A', 6.2);
          };
        },
        triggerDummyHit() {
          const sr = sceneRefs.current;
          if (!sr) return;
          sr.dummyRecoil = 1.0;
          sr.spawnBurst(new THREE.Vector3(-22, 2.8, 54), ['#A3BE4C', '#FFD12A', '#F97316'], 14);
          sr.spawnImpactRing(new THREE.Vector3(-22, 0.22, 54), '#F97316', 3.6);
        },
      }),
      []
    );

    useEffect(() => {
      const container = mountRef.current;
      if (!container) return;

      const probeCanvas = document.createElement('canvas');
      const probeGl = probeCanvas.getContext('webgl2') || probeCanvas.getContext('webgl');
      let rendererName = '';
      if (probeGl) {
        const dbg = probeGl.getExtension('WEBGL_debug_renderer_info');
        if (dbg) rendererName = String(probeGl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) || '');
      }
      const isSoftwareGl = /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(rendererName);

      const renderer = new THREE.WebGLRenderer({
        antialias: !isSoftwareGl,
        powerPreference: 'high-performance',
      });
      renderer.setPixelRatio(isSoftwareGl ? 1 : Math.min(window.devicePixelRatio || 1, 2));
      renderer.setSize(container.clientWidth || window.innerWidth, container.clientHeight || window.innerHeight);
      renderer.outputColorSpace = THREE.SRGBColorSpace;
      renderer.toneMapping = THREE.ACESFilmicToneMapping;
      renderer.toneMappingExposure = 1.04; // Balanced golden-hour exposure (no blown-out white walls)
      renderer.shadowMap.enabled = !isSoftwareGl;
      renderer.shadowMap.type = THREE.PCFSoftShadowMap;
      container.innerHTML = '';
      container.appendChild(renderer.domElement);

      // Cohesive Golden-Afternoon Daylight Atmosphere (ClockTime ~ 15.8)
      const scene = new THREE.Scene();
      scene.background = new THREE.Color('#A8DCFF');
      scene.fog = new THREE.Fog('#CBE9FF', 110, 380);

      const pmrem = new THREE.PMREMGenerator(renderer);
      const envTex = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
      scene.environment = envTex;

      // Cool sky / lush grass fill + warm golden afternoon key sun
      const hemi = new THREE.HemisphereLight('#E3F4FF', '#589C44', 0.82);
      scene.add(hemi);

      const sun = new THREE.DirectionalLight('#FFE8B5', 1.85);
      sun.position.set(82, 58, 46); // ~3:48 PM golden slant angle
      if (!isSoftwareGl) {
        sun.castShadow = true;
        sun.shadow.mapSize.set(1024, 1024);
        sun.shadow.camera.near = 10;
        sun.shadow.camera.far = 280;
        const d = 105;
        sun.shadow.camera.left = -d;
        sun.shadow.camera.right = d;
        sun.shadow.camera.top = d;
        sun.shadow.camera.bottom = -d;
        sun.shadow.bias = -0.0005;
      }
      scene.add(sun);

      // Subtle warm afternoon sun disc & soft halo in upper sky
      const sunDisc = new THREE.Mesh(
        new THREE.CircleGeometry(14, 24),
        new THREE.MeshBasicMaterial({ color: '#FFF7D6', fog: false })
      );
      sunDisc.position.set(170, 120, 95);
      sunDisc.lookAt(0, 0, 0);
      scene.add(sunDisc);

      const sunHalo = new THREE.Mesh(
        new THREE.CircleGeometry(28, 24),
        new THREE.MeshBasicMaterial({ color: '#FDE68A', transparent: true, opacity: 0.22, fog: false })
      );
      sunHalo.position.set(168, 118, 94);
      sunHalo.lookAt(0, 0, 0);
      scene.add(sunHalo);

      const camera = new THREE.PerspectiveCamera(
        52,
        (container.clientWidth || window.innerWidth) / Math.max(1, container.clientHeight || window.innerHeight),
        0.5,
        640
      );

      const world = buildBarangayWorld(scene);
      const avatar = buildPlayerAvatar();
      avatar.group.position.set(0, 0, 24);
      scene.add(avatar.group);

      const projectileMesh = new THREE.Mesh(
        new THREE.BoxGeometry(1, 1, 1),
        new THREE.MeshStandardMaterial({
          color: '#FFD12A',
          emissive: new THREE.Color('#F59E0B'),
          emissiveIntensity: 0.65,
          roughness: 0.25,
          metalness: 0.4,
        })
      );
      projectileMesh.visible = false;
      scene.add(projectileMesh);

      const rangeAimRing = new THREE.Mesh(
        new THREE.RingGeometry(2.2, 3.35, 28),
        new THREE.MeshStandardMaterial({
          color: '#FFD12A',
          emissive: new THREE.Color('#FFD12A'),
          emissiveIntensity: 0.72,
          side: THREE.DoubleSide,
        })
      );
      rangeAimRing.rotation.x = -Math.PI / 2;
      rangeAimRing.position.set(0, 0.2, -100);
      rangeAimRing.visible = false;
      scene.add(rangeAimRing);

      const particles: Particle[] = [];
      const impactRings: ImpactRing[] = [];
      const particleGeo = new THREE.BoxGeometry(0.34, 0.34, 0.34);
      const ringGeo = new THREE.RingGeometry(0.65, 1.0, 28);
      ringGeo.rotateX(-Math.PI / 2);

      const spawnBurst = (pos: THREE.Vector3, colors: string[], count = 14, gravity = 18) => {
        for (let i = 0; i < count; i++) {
          const col = colors[i % colors.length];
          const pMesh = new THREE.Mesh(
            particleGeo,
            new THREE.MeshStandardMaterial({
              color: col,
              emissive: new THREE.Color(col),
              emissiveIntensity: 0.42,
              roughness: 0.38,
            })
          );
          pMesh.position.copy(pos);
          scene.add(pMesh);
          const angle = Math.random() * Math.PI * 2;
          const spd = gravity < 5 ? 1.2 + Math.random() * 2.2 : 3 + Math.random() * 7;
          particles.push({
            mesh: pMesh,
            vel: new THREE.Vector3(Math.cos(angle) * spd, gravity < 5 ? 1.6 + Math.random() * 1.8 : 4 + Math.random() * 8, Math.sin(angle) * spd),
            life: 0,
            maxLife: gravity < 5 ? 0.55 + Math.random() * 0.3 : 0.65 + Math.random() * 0.45,
            rotSpeed: (Math.random() - 0.5) * 10,
            gravity,
          });
        }
      };

      const spawnImpactRing = (pos: THREE.Vector3, colorHex: string, maxScale = 6.5) => {
        const ringMat = new THREE.MeshBasicMaterial({
          color: colorHex,
          transparent: true,
          opacity: 0.85,
          side: THREE.DoubleSide,
        });
        const ring = new THREE.Mesh(ringGeo, ringMat);
        ring.position.copy(pos);
        ring.scale.setScalar(0.5);
        scene.add(ring);
        impactRings.push({ mesh: ring, life: 0, maxLife: 0.52, maxScale });
      };

      const stateObj = {
        scene,
        world,
        avatar,
        playerPos: new THREE.Vector3(0, 0, 24),
        playerYaw: Math.PI,
        camYaw: 0,
        camPitch: 0.36,
        camDist: 20,
        particles,
        impactRings,
        particleGeo,
        ringGeo,
        projectileMesh,
        projectileActive: false,
        projectileIsRange: false,
        projectileColor: '#FFD12A',
        projectileStart: new THREE.Vector3(),
        projectileEnd: new THREE.Vector3(),
        projectileT: 0,
        projectileDuration: 0.5,
        projectileTracerTimer: 0,
        projectileOnArrive: null as (() => void) | null,
        canFlyT: 0,
        canVel: new THREE.Vector3(),
        potRespawnT: 0,
        jumpAnimT: 0,
        jumpCleared: true,
        luksongBarHeight: 2.2,
        paloProgress: 0,
        dummyRecoil: 0,
        rangeAimRing,
        rangeAimDist: 40,
        roamingCreatures: [] as RoamingCreature[],
        trailTimer: 0,
        spawnBurst,
        spawnImpactRing,
      };
      sceneRefs.current = stateObj;

      world.bahayAnchor.add(buildBahayModel(houseStage));
      world.dummyAnchor.add(buildTrainingDummy(dummyStage));
      updateAvatarLauncher(avatar, equippedGearId);

      const keys: Record<string, boolean> = {};
      let isDragging = false;
      let dragMoved = false;
      let lastPointerX = 0;
      let lastPointerY = 0;

      const onKeyDown = (e: KeyboardEvent) => {
        if (e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement) return;
        keys[e.code] = true;
      };
      const onKeyUp = (e: KeyboardEvent) => {
        keys[e.code] = false;
      };
      const onPointerDown = (e: PointerEvent) => {
        isDragging = true;
        dragMoved = false;
        lastPointerX = e.clientX;
        lastPointerY = e.clientY;
      };
      const onPointerMove = (e: PointerEvent) => {
        if (!isDragging) return;
        const dx = e.clientX - lastPointerX;
        const dy = e.clientY - lastPointerY;
        if (Math.abs(dx) + Math.abs(dy) > 4) dragMoved = true;
        lastPointerX = e.clientX;
        lastPointerY = e.clientY;
        stateObj.camYaw -= dx * 0.006;
        stateObj.camPitch = Math.max(0.14, Math.min(1.05, stateObj.camPitch + dy * 0.0045));
      };
      const onPointerUp = () => {
        if (isDragging && !dragMoved) onCanvasTapRef.current?.();
        isDragging = false;
      };
      const onWheel = (e: WheelEvent) => {
        stateObj.camDist = Math.max(10, Math.min(38, stateObj.camDist + e.deltaY * 0.015));
      };
      const onResize = () => {
        if (!container) return;
        const w = container.clientWidth || window.innerWidth;
        const h = Math.max(1, container.clientHeight || window.innerHeight);
        camera.aspect = w / h;
        camera.updateProjectionMatrix();
        renderer.setSize(w, h);
      };

      window.addEventListener('keydown', onKeyDown);
      window.addEventListener('keyup', onKeyUp);
      renderer.domElement.addEventListener('pointerdown', onPointerDown);
      window.addEventListener('pointermove', onPointerMove);
      window.addEventListener('pointerup', onPointerUp);
      renderer.domElement.addEventListener('wheel', onWheel, { passive: true });
      window.addEventListener('resize', onResize);

      const moveVec = new THREE.Vector3();
      const camTarget = new THREE.Vector3();
      const desiredCamPos = new THREE.Vector3();
      const sparklePos = new THREE.Vector3();
      let lastTime = performance.now();
      let elapsed = 0;
      let lastStationId: StationId | null = null;
      let disposed = false;
      let rafId = 0;

      const gl = renderer.getContext() as WebGL2RenderingContext;
      const afterDraw = (next: () => void) => {
        if (!isSoftwareGl) {
          rafId = requestAnimationFrame(next);
          return;
        }
        const sync = gl.fenceSync ? gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0) : null;
        if (!sync) {
          window.setTimeout(next, 90);
          return;
        }
        gl.flush();
        const poll = () => {
          if (disposed) {
            gl.deleteSync(sync);
            return;
          }
          const status = gl.clientWaitSync(sync, 0, 0);
          if (status === gl.ALREADY_SIGNALED || status === gl.CONDITION_SATISFIED) {
            gl.deleteSync(sync);
            window.setTimeout(next, 65);
          } else {
            window.setTimeout(poll, 20);
          }
        };
        window.setTimeout(poll, 16);
      };

      const tick = () => {
        if (disposed) return;
        const now = performance.now();
        const dt = Math.min(0.05, Math.max(0.001, (now - lastTime) / 1000));
        lastTime = now;
        elapsed += dt;

        const mode = activeGameRef.current;

        // 1. World ambient animations
        world.palayokPivot.rotation.x = Math.sin(elapsed * 2.4) * 0.42;
        if (stateObj.potRespawnT > 0) {
          stateObj.potRespawnT -= dt;
          if (stateObj.potRespawnT <= 0) world.palayokPot.visible = true;
        }

        if (stateObj.canFlyT > 0) {
          stateObj.canFlyT -= dt;
          world.tumbangCan.position.addScaledVector(stateObj.canVel, dt);
          stateObj.canVel.y -= 24 * dt;
          if (world.tumbangCan.position.y < 0.78) {
            world.tumbangCan.position.y = 0.78;
            stateObj.canVel.y *= -0.45;
            stateObj.canVel.x *= 0.72;
          }
          world.tumbangCan.rotation.z -= 9 * dt;
          if (stateObj.canFlyT <= 0) {
            world.tumbangCan.position.set(56, 0.88, 0);
            world.tumbangCan.rotation.set(0, 0, 0);
          }
        }

        world.luksongBar.position.y += (stateObj.luksongBarHeight - world.luksongBar.position.y) * Math.min(1, dt * 8);

        if (stateObj.dummyRecoil > 0.005) {
          stateObj.dummyRecoil *= Math.pow(0.04, dt);
          world.dummyAnchor.rotation.x = -Math.sin(stateObj.dummyRecoil * Math.PI) * 0.55;
        } else {
          world.dummyAnchor.rotation.x = 0;
        }

        for (let i = 0; i < world.parols.length; i++) {
          world.parols[i].rotation.y = elapsed * 0.7 + i;
        }

        // Gentle swaying tropical bamboo planter fronds
        for (let i = 0; i < world.bambooFronds.length; i++) {
          const frond = world.bambooFronds[i];
          frond.rotation.z = Math.sin(elapsed * 1.65 + i * 0.85) * 0.07;
          frond.rotation.x = Math.cos(elapsed * 1.3 + i * 0.6) * 0.05;
        }

        for (let i = 0; i < world.riverFoam.length; i++) {
          const f = world.riverFoam[i];
          f.position.x += dt * 4.5;
          if (f.position.x > 85) f.position.x = -85;
        }

        for (const npc of world.dancingNpcs) {
          npc.group.position.y = npc.baseY + Math.abs(Math.sin(elapsed * 4.2 + npc.phase)) * 0.45;
          npc.group.rotation.y = Math.sin(elapsed * 1.5 + npc.phase) * 0.45;
        }

        for (const rt of world.rangeTargets) {
          const x = rt.baseX + Math.sin(elapsed * rt.speed + rt.phase) * rt.span;
          const prevX = rt.mesh.position.x;
          rt.mesh.position.x = x;
          rt.mesh.position.y = Math.abs(Math.sin(elapsed * 3.5 + rt.phase)) * 0.45;
          rt.mesh.rotation.y = x > prevX ? Math.PI / 2 : -Math.PI / 2;
        }

        // 2. Fluid Articulated Yard Roaming (wings, tails, arms, capes, smooth banking turns & mutation sparkles)
        for (const rc of stateObj.roamingCreatures) {
          const grp = rc.rig.group;
          const dx = rc.targetX - grp.position.x;
          const dz = rc.targetZ - grp.position.z;
          const dist = Math.hypot(dx, dz);

          let turnRate = 0;
          if (dist < 0.9) {
            rc.targetX = -46 + Math.random() * 22;
            rc.targetZ = 44 + Math.random() * 19;
          } else {
            const desiredYaw = Math.atan2(dx, dz);
            const diff = shortestAngleDiff(rc.currentYaw, desiredYaw);
            turnRate = diff;
            rc.currentYaw += diff * Math.min(1, dt * 4.8);
            const step = Math.min(dist, rc.speed * dt);
            grp.position.x += Math.sin(rc.currentYaw) * step;
            grp.position.z += Math.cos(rc.currentYaw) * step;
            grp.rotation.y = rc.currentYaw;
          }

          // Smooth roll banking into turns
          const targetBank = Math.max(-0.28, Math.min(0.28, -turnRate * 0.32));
          grp.rotation.z += (targetBank - grp.rotation.z) * Math.min(1, dt * 7);

          // Locomotion vertical bobbing
          if (rc.moveStyle === 'hop') {
            grp.position.y = Math.abs(Math.sin(elapsed * 5.2 + rc.phase)) * 0.68;
          } else if (rc.moveStyle === 'fly') {
            grp.position.y = 1.15 + Math.sin(elapsed * 3.4 + rc.phase) * 0.42;
          } else if (rc.moveStyle === 'float') {
            grp.position.y = 0.68 + Math.sin(elapsed * 2.4 + rc.phase) * 0.34;
          } else {
            grp.position.y = Math.abs(Math.sin(elapsed * 6.2 + rc.phase)) * 0.16;
          }

          // Articulated wings flap
          if (rc.rig.leftWing && rc.rig.rightWing) {
            const flap = Math.sin(elapsed * 9.5 + rc.phase) * 0.58;
            rc.rig.leftWing.rotation.z = flap;
            rc.rig.rightWing.rotation.z = -flap;
          }

          // Articulated 3-segment tail traveling sine wave
          for (let s = 0; s < rc.rig.tailSegments.length; s++) {
            rc.rig.tailSegments[s].rotation.y = Math.sin(elapsed * 6.0 + rc.phase - s * 0.75) * (0.28 + s * 0.08);
          }

          // Articulated arms & fluttering cape
          if (rc.rig.leftArm && rc.rig.rightArm) {
            const swing = Math.sin(elapsed * 5.8 + rc.phase) * 0.45;
            rc.rig.leftArm.rotation.x = swing;
            rc.rig.rightArm.rotation.x = -swing;
          }
          if (rc.rig.cape) {
            rc.rig.cape.rotation.x = 0.24 + Math.sin(elapsed * 5.0 + rc.phase) * 0.14;
          }
          if (rc.rig.haloRing) {
            rc.rig.haloRing.rotation.z = elapsed * 2.1 + rc.phase;
          }

          // Lightweight mutation aura sparkles on Large through Colossal pulls
          if (HIGH_SIZE_TIERS.has(rc.sizeTier)) {
            rc.sparkleTimer += dt;
            if (rc.sparkleTimer >= 0.42) {
              rc.sparkleTimer = 0;
              sparklePos.set(
                grp.position.x + (Math.random() - 0.5) * 1.4,
                grp.position.y + 0.8 + Math.random() * 1.4,
                grp.position.z + (Math.random() - 0.5) * 1.4
              );
              spawnBurst(sparklePos, [rc.auraColor, '#FFFBEB'], 1, 1.5);
            }
          }
        }

        // 3. Player movement OR minigame staging
        let moving = false;
        if (!mode) {
          if (keys.KeyQ) stateObj.camYaw += 1.9 * dt;
          if (keys.KeyE) stateObj.camYaw -= 1.9 * dt;

          let fwd = 0;
          let strafe = 0;
          if (keys.KeyW || keys.ArrowUp) fwd += 1;
          if (keys.KeyS || keys.ArrowDown) fwd -= 1;
          if (keys.KeyD || keys.ArrowRight) strafe += 1;
          if (keys.KeyA || keys.ArrowLeft) strafe -= 1;

          if (fwd !== 0 || strafe !== 0) {
            moving = true;
            const speed = cosmeticsRef.current.TurboBoots ? 26 : 18;
            const sinY = Math.sin(stateObj.camYaw);
            const cosY = Math.cos(stateObj.camYaw);
            moveVec.set(-sinY * fwd + cosY * strafe, 0, -cosY * fwd - sinY * strafe).normalize();
            stateObj.playerPos.addScaledVector(moveVec, speed * dt);

            stateObj.playerPos.x = Math.max(-68, Math.min(68, stateObj.playerPos.x));
            stateObj.playerPos.z = Math.max(-88, Math.min(72, stateObj.playerPos.z));

            let groundY = 0;
            if (stateObj.playerPos.z < -50.5 && stateObj.playerPos.z > -65.5) {
              if (Math.abs(stateObj.playerPos.x) < 4.8) {
                const t = (-50.5 - stateObj.playerPos.z) / 15;
                groundY = 0.55 + Math.sin(t * Math.PI) * 1.35;
              } else {
                stateObj.playerPos.z = stateObj.playerPos.z > -58 ? -50.2 : -65.8;
              }
            }
            stateObj.playerPos.y = groundY;
            stateObj.playerYaw = Math.atan2(moveVec.x, moveVec.z);

            stateObj.trailTimer += dt;
            if ((cosmeticsRef.current.RainbowTrail || trailRef.current) && stateObj.trailTimer > 0.08) {
              stateObj.trailTimer = 0;
              let trailPalette = ['#EF4444', '#FFD12A', '#22C55E', '#38BDF8', '#A855F7'];
              if (trailRef.current) {
                for (const b of Object.values(BIOMES)) {
                  if (b.trailId === trailRef.current) {
                    trailPalette = [b.trailColor, '#FFD12A'];
                    break;
                  }
                }
              }
              spawnBurst(
                new THREE.Vector3(stateObj.playerPos.x, stateObj.playerPos.y + 0.5, stateObj.playerPos.z),
                trailPalette,
                2
              );
            }
          }
          avatar.group.position.copy(stateObj.playerPos);
          avatar.group.rotation.y = stateObj.playerYaw;
          rangeAimRing.visible = false;
        } else {
          rangeAimRing.visible = mode === 'OpenRange';
          if (mode === 'TumbangPreso') {
            avatar.group.position.set(42, 0, 0);
            avatar.group.rotation.y = Math.PI / 2;
          } else if (mode === 'HampasPalayok') {
            avatar.group.position.set(34.5, 0, 22);
            avatar.group.rotation.y = Math.PI / 2;
          } else if (mode === 'LuksongTinik') {
            if (stateObj.jumpAnimT > 0) {
              stateObj.jumpAnimT += dt * 1.35;
              const t = Math.min(1, stateObj.jumpAnimT);
              const px = 22 + t * 16;
              const py = Math.sin(t * Math.PI) * (stateObj.jumpCleared ? stateObj.luksongBarHeight + 2.4 : 1.3);
              avatar.group.position.set(px, py, -34);
              avatar.group.rotation.y = Math.PI / 2;
              if (stateObj.jumpAnimT >= 1) stateObj.jumpAnimT = 0;
            } else {
              avatar.group.position.set(22, 0, -34);
              avatar.group.rotation.y = Math.PI / 2;
            }
          } else if (mode === 'PaloSebo') {
            const climbY = 0.5 + stateObj.paloProgress * (world.paloPoleTopY - 2.6);
            avatar.group.position.set(-29.1, climbY, -34);
            avatar.group.rotation.y = -Math.PI / 2;
          } else if (mode === 'OpenRange') {
            avatar.group.position.set(0, 0, -76);
            avatar.group.rotation.y = Math.PI;
            rangeAimRing.rotation.z = elapsed * 2;
          }
        }

        const walkSwing = moving ? Math.sin(elapsed * 12) * 0.65 : 0;
        avatar.leftLeg.rotation.x = walkSwing;
        avatar.rightLeg.rotation.x = -walkSwing;
        avatar.leftArm.rotation.x = -walkSwing * 0.8;
        avatar.rightArm.rotation.x = mode === 'OpenRange' ? -Math.PI / 2.2 : walkSwing * 0.8;
        avatar.auraRing.rotation.z = elapsed * 2.2;
        avatar.haloGroup.rotation.y = elapsed * 1.8;

        // 4. Projectile parabolic flight + luminous Range comet tracer
        if (stateObj.projectileActive) {
          stateObj.projectileT += dt / stateObj.projectileDuration;
          const t = Math.min(1, stateObj.projectileT);
          projectileMesh.position.lerpVectors(stateObj.projectileStart, stateObj.projectileEnd, t);
          projectileMesh.position.y += Math.sin(t * Math.PI) * (stateObj.projectileIsRange ? 15 : 3.2);
          projectileMesh.rotation.x += 12 * dt;
          projectileMesh.rotation.y += 10 * dt;

          if (stateObj.projectileIsRange) {
            stateObj.projectileTracerTimer += dt;
            if (stateObj.projectileTracerTimer >= 0.025) {
              stateObj.projectileTracerTimer = 0;
              spawnBurst(projectileMesh.position, [stateObj.projectileColor, '#FFD12A', '#FFFFFF'], 2, 2.5);
            }
          }

          if (t >= 1) {
            stateObj.projectileActive = false;
            projectileMesh.visible = false;
            const cb = stateObj.projectileOnArrive;
            stateObj.projectileOnArrive = null;
            cb?.();
          }
        }

        // 5. Update particles & expanding neon impact rings
        for (let i = particles.length - 1; i >= 0; i--) {
          const p = particles[i];
          p.life += dt;
          if (p.life >= p.maxLife) {
            scene.remove(p.mesh);
            (p.mesh.material as THREE.Material).dispose();
            particles.splice(i, 1);
            continue;
          }
          p.mesh.position.addScaledVector(p.vel, dt);
          p.vel.y -= p.gravity * dt;
          p.mesh.rotation.x += p.rotSpeed * dt;
          p.mesh.rotation.y += p.rotSpeed * dt;
          p.mesh.scale.setScalar(Math.max(0.01, 1 - p.life / p.maxLife));
        }

        for (let i = impactRings.length - 1; i >= 0; i--) {
          const ir = impactRings[i];
          ir.life += dt;
          if (ir.life >= ir.maxLife) {
            scene.remove(ir.mesh);
            (ir.mesh.material as THREE.Material).dispose();
            impactRings.splice(i, 1);
            continue;
          }
          const p = ir.life / ir.maxLife;
          const eased = 1 - Math.pow(1 - p, 3);
          ir.mesh.scale.setScalar(0.5 + eased * ir.maxScale);
          (ir.mesh.material as THREE.MeshBasicMaterial).opacity = (1 - p) * 0.85;
        }

        // 6. Camera follow / framing
        if (mode === 'TumbangPreso') {
          desiredCamPos.set(35, 7.5, 9);
          camTarget.set(50, 2.0, 0);
        } else if (mode === 'HampasPalayok') {
          desiredCamPos.set(27, 8.5, 31);
          camTarget.set(38, 4.0, 22);
        } else if (mode === 'LuksongTinik') {
          desiredCamPos.set(30, 8.5, -21);
          camTarget.set(30, 2.8, -34);
        } else if (mode === 'PaloSebo') {
          const climbY = 0.5 + stateObj.paloProgress * (world.paloPoleTopY - 2.6);
          desiredCamPos.set(-16, Math.max(7, climbY + 5), -23);
          camTarget.set(-30, climbY + 2.5, -34);
        } else if (mode === 'OpenRange') {
          const aimZ = -82 - (stateObj.rangeAimDist / 500) * 260;
          desiredCamPos.set(0, 14, -62);
          camTarget.set(0, 2.5, Math.max(-240, aimZ * 0.65 - 40));
        } else {
          const horiz = Math.cos(stateObj.camPitch) * stateObj.camDist;
          desiredCamPos.set(
            stateObj.playerPos.x + Math.sin(stateObj.camYaw) * horiz,
            stateObj.playerPos.y + 2.5 + Math.sin(stateObj.camPitch) * stateObj.camDist,
            stateObj.playerPos.z + Math.cos(stateObj.camYaw) * horiz
          );
          camTarget.set(stateObj.playerPos.x, stateObj.playerPos.y + 2.2, stateObj.playerPos.z);
        }
        camera.position.lerp(desiredCamPos, Math.min(1, dt * 8));
        camera.lookAt(camTarget);

        // 7. Proximity station detection
        if (!mode) {
          let found: NearbyStationInfo | null = null;
          for (const st of STATIONS) {
            const dist = Math.hypot(stateObj.playerPos.x - st.pos.x, stateObj.playerPos.z - st.pos.z);
            if (dist <= st.radius) {
              found = { id: st.id, label: st.label, actionText: st.actionText, accentColor: st.accentColor };
              break;
            }
          }
          const nextId = found ? found.id : null;
          if (nextId !== lastStationId) {
            lastStationId = nextId;
            onNearbyRef.current(found);
          }
        } else if (lastStationId !== null) {
          lastStationId = null;
          onNearbyRef.current(null);
        }

        renderer.render(scene, camera);
        afterDraw(tick);
      };

      tick();

      return () => {
        disposed = true;
        cancelAnimationFrame(rafId);
        window.removeEventListener('keydown', onKeyDown);
        window.removeEventListener('keyup', onKeyUp);
        renderer.domElement.removeEventListener('pointerdown', onPointerDown);
        window.removeEventListener('pointermove', onPointerMove);
        window.removeEventListener('pointerup', onPointerUp);
        renderer.domElement.removeEventListener('wheel', onWheel);
        window.removeEventListener('resize', onResize);
        envTex.dispose();
        pmrem.dispose();
        renderer.dispose();
        sceneRefs.current = null;
      };
    }, []);

    useEffect(() => {
      const sr = sceneRefs.current;
      if (!sr) return;
      while (sr.world.bahayAnchor.children.length > 0) {
        sr.world.bahayAnchor.remove(sr.world.bahayAnchor.children[0]);
      }
      sr.world.bahayAnchor.add(buildBahayModel(houseStage));
    }, [houseStage]);

    useEffect(() => {
      const sr = sceneRefs.current;
      if (!sr) return;
      while (sr.world.dummyAnchor.children.length > 0) {
        sr.world.dummyAnchor.remove(sr.world.dummyAnchor.children[0]);
      }
      sr.world.dummyAnchor.add(buildTrainingDummy(dummyStage));
    }, [dummyStage]);

    useEffect(() => {
      const sr = sceneRefs.current;
      if (!sr) return;
      sr.avatar.salakotGroup.visible = Boolean(equippedCosmetics.FiestaSalakot);
      sr.avatar.haloGroup.visible = Boolean(equippedCosmetics.CelestialBituinCrown);
      sr.avatar.auraRing.visible = Boolean(equippedCosmetics.MythicFiestaAura);

      const shoeColor = equippedCosmetics.GoldenTsinelas ? '#FFD12A' : '#EF4444';
      const shoeEmissive = equippedCosmetics.GoldenTsinelas ? '#F59E0B' : '#000000';
      const lm = sr.avatar.leftShoe.material as THREE.MeshStandardMaterial;
      const rm = sr.avatar.rightShoe.material as THREE.MeshStandardMaterial;
      lm.color.set(shoeColor);
      lm.emissive.set(shoeEmissive);
      lm.emissiveIntensity = equippedCosmetics.GoldenTsinelas ? 0.45 : 0;
      rm.color.set(shoeColor);
      rm.emissive.set(shoeEmissive);
      rm.emissiveIntensity = equippedCosmetics.GoldenTsinelas ? 0.45 : 0;

      updateAvatarLauncher(sr.avatar, equippedGearId);
    }, [equippedCosmetics, equippedGearId]);

    // Sync articulated roaming Folklore creatures in Bahay Yard Pen
    useEffect(() => {
      const sr = sceneRefs.current;
      if (!sr) return;
      while (sr.world.yardPenGroup.children.length > 0) {
        sr.world.yardPenGroup.remove(sr.world.yardPenGroup.children[0]);
      }
      sr.roamingCreatures = [];

      yardTrophies.forEach((inst, idx) => {
        const def = TROPHIES_BY_ID[inst.trophyId];
        const rig = buildFolkloreCreatureRig(inst.trophyId, inst.variantId, inst.sizeTier);
        const homeX = -45 + ((idx * 5.7) % 21);
        const homeZ = 44 + ((idx * 4.9) % 18);
        rig.group.position.set(homeX, 0, homeZ);
        sr.world.yardPenGroup.add(rig.group);
        sr.roamingCreatures.push({
          uid: inst.uid,
          rig,
          moveStyle: def?.moveStyle ?? 'hop',
          sizeTier: inst.sizeTier,
          auraColor: SIZE_TIERS[inst.sizeTier]?.color ?? '#FFD12A',
          currentYaw: Math.random() * Math.PI * 2,
          targetX: -46 + Math.random() * 22,
          targetZ: 44 + Math.random() * 19,
          phase: idx * 1.15,
          speed: def?.moveStyle === 'fly' ? 4.4 : def?.moveStyle === 'hop' ? 3.3 : 2.7,
          sparkleTimer: Math.random() * 0.4,
        });
      });
    }, [yardTrophies]);

    return (
      <div
        ref={mountRef}
        className="w-full h-full select-none cursor-grab active:cursor-grabbing"
        aria-label="Barangay Fiesta 3D World"
      />
    );
  }
);

export { MINIGAMES };
