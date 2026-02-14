#!/bin/bash
# ============================================================
# Integration script: Add 3D Landing Page to your Lovable project
# ============================================================
# Usage:
#   1. cd into your cloned Lovable project
#   2. Run: bash integrate-landing.sh
# ============================================================

set -e

echo "==> Installing 3D dependencies..."
npm install three @react-three/fiber @react-three/drei @react-three/postprocessing postprocessing simplex-noise
npm install -D @types/three

echo ""
echo "==> Creating directories..."
mkdir -p src/components/landing
mkdir -p src/hooks
mkdir -p src/utils

echo ""
echo "==> Copying component files..."

# --- src/utils/noise.ts ---
cat > src/utils/noise.ts << 'FILEOF'
import { createNoise2D, createNoise3D } from "simplex-noise";

export const noise2D = createNoise2D();
export const noise3D = createNoise3D();
FILEOF

# --- src/utils/networkGenerator.ts ---
cat > src/utils/networkGenerator.ts << 'FILEOF'
import { noise3D } from "./noise";

export interface NodeData {
  id: number;
  position: [number, number, number];
  depth: number;
  size: number;
  brightness: number;
  phaseOffset: number;
}

export interface EdgeData {
  from: number;
  to: number;
  thickness: number;
}

export interface NetworkData {
  nodes: NodeData[];
  edges: EdgeData[];
}

const MAX_NODES = 130;
const MAX_DEPTH = 5;
const BRANCH_LENGTH = 1.4;
const LENGTH_DECAY = 0.72;
const CROSS_CONNECTION_PROB = 0.12;
const CROSS_CONNECTION_DIST = 1.6;

function distance(a: [number, number, number], b: [number, number, number]): number {
  const dx = a[0] - b[0];
  const dy = a[1] - b[1];
  const dz = a[2] - b[2];
  return Math.sqrt(dx * dx + dy * dy + dz * dz);
}

export function generateNetwork(): NetworkData {
  const nodes: NodeData[] = [];
  const edges: EdgeData[] = [];
  let nextId = 0;

  const root: NodeData = {
    id: nextId++,
    position: [0, 0, 0],
    depth: 0,
    size: 0.15,
    brightness: 1.0,
    phaseOffset: Math.random() * Math.PI * 2,
  };
  nodes.push(root);

  function grow(parent: NodeData, currentDepth: number) {
    if (currentDepth >= MAX_DEPTH || nodes.length >= MAX_NODES) return;

    const maxChildren = Math.max(1, 4 - Math.floor(currentDepth * 0.5));
    const minChildren = Math.max(1, 2 - Math.floor(currentDepth * 0.3));
    const numChildren = minChildren + Math.floor(Math.random() * (maxChildren - minChildren + 1));
    const currentLength = BRANCH_LENGTH * Math.pow(LENGTH_DECAY, currentDepth);

    for (let c = 0; c < numChildren; c++) {
      if (nodes.length >= MAX_NODES) break;

      const theta = Math.random() * Math.PI * 2;
      const phi = Math.acos(2 * Math.random() - 1);
      const r = currentLength * (0.7 + Math.random() * 0.6);

      const dx = r * Math.sin(phi) * Math.cos(theta);
      const dy = r * Math.sin(phi) * Math.sin(theta);
      const dz = r * Math.cos(phi);

      const noiseScale = 0.5;
      const nx = noise3D(parent.position[0] * noiseScale, parent.position[1] * noiseScale, parent.position[2] * noiseScale) * 0.25;
      const ny = noise3D(parent.position[1] * noiseScale + 100, parent.position[2] * noiseScale, parent.position[0] * noiseScale) * 0.25;
      const nz = noise3D(parent.position[2] * noiseScale + 200, parent.position[0] * noiseScale, parent.position[1] * noiseScale) * 0.25;

      const child: NodeData = {
        id: nextId++,
        position: [
          parent.position[0] + dx + nx,
          parent.position[1] + dy + ny,
          parent.position[2] + dz + nz,
        ],
        depth: currentDepth + 1,
        size: parent.size * 0.72,
        brightness: parent.brightness * 0.82,
        phaseOffset: Math.random() * Math.PI * 2,
      };

      nodes.push(child);
      edges.push({
        from: parent.id,
        to: child.id,
        thickness: 1 - currentDepth / MAX_DEPTH,
      });

      grow(child, currentDepth + 1);
    }
  }

  grow(root, 0);

  for (let i = 0; i < nodes.length; i++) {
    for (let j = i + 2; j < nodes.length; j++) {
      const d = distance(nodes[i]!.position, nodes[j]!.position);
      if (d < CROSS_CONNECTION_DIST && Math.random() < CROSS_CONNECTION_PROB) {
        const exists = edges.some(
          (e) =>
            (e.from === i && e.to === j) || (e.from === j && e.to === i)
        );
        if (!exists) {
          edges.push({ from: i, to: j, thickness: 0.25 });
        }
      }
    }
  }

  return { nodes, edges };
}
FILEOF

# --- src/hooks/useMousePosition.ts ---
cat > src/hooks/useMousePosition.ts << 'FILEOF'
import { useState, useEffect } from "react";

export interface MousePosition {
  x: number;
  y: number;
}

export function useMousePosition(): MousePosition {
  const [position, setPosition] = useState<MousePosition>({ x: 0, y: 0 });

  useEffect(() => {
    const handler = (e: MouseEvent) => {
      setPosition({
        x: (e.clientX / window.innerWidth) * 2 - 1,
        y: -(e.clientY / window.innerHeight) * 2 + 1,
      });
    };
    window.addEventListener("mousemove", handler);
    return () => window.removeEventListener("mousemove", handler);
  }, []);

  return position;
}
FILEOF

# --- src/components/landing/BackgroundEnvironment.tsx ---
cat > src/components/landing/BackgroundEnvironment.tsx << 'FILEOF'
import { useRef, useMemo, useEffect } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import { noise3D } from "@/utils/noise";

const DUST_COUNT = 500;
const RADIUS = 18;

export function BackgroundEnvironment() {
  const geometryRef = useRef<THREE.BufferGeometry>(null);

  const { positions, initialPositions } = useMemo(() => {
    const pos = new Float32Array(DUST_COUNT * 3);
    const initPos = new Float32Array(DUST_COUNT * 3);

    for (let i = 0; i < DUST_COUNT; i++) {
      const theta = Math.random() * Math.PI * 2;
      const phi = Math.acos(2 * Math.random() - 1);
      const r = Math.pow(Math.random(), 0.5) * RADIUS;

      const x = r * Math.sin(phi) * Math.cos(theta);
      const y = r * Math.sin(phi) * Math.sin(theta);
      const z = r * Math.cos(phi);

      pos[i * 3] = x;
      pos[i * 3 + 1] = y;
      pos[i * 3 + 2] = z;

      initPos[i * 3] = x;
      initPos[i * 3 + 1] = y;
      initPos[i * 3 + 2] = z;
    }

    return { positions: pos, initialPositions: initPos };
  }, []);

  useEffect(() => {
    const geom = geometryRef.current;
    if (!geom) return;
    geom.setAttribute("position", new THREE.BufferAttribute(positions, 3));
  }, [positions]);

  useFrame(({ clock }) => {
    const geom = geometryRef.current;
    if (!geom) return;

    const posAttr = geom.getAttribute("position") as THREE.BufferAttribute | null;
    if (!posAttr) return;

    const time = clock.elapsedTime * 0.02;
    const posArray = posAttr.array as Float32Array;

    for (let i = 0; i < DUST_COUNT; i++) {
      const ix = initialPositions[i * 3]!;
      const iy = initialPositions[i * 3 + 1]!;
      const iz = initialPositions[i * 3 + 2]!;

      posArray[i * 3] = ix + noise3D(ix * 0.1 + time, iy * 0.1, iz * 0.1) * 0.5;
      posArray[i * 3 + 1] = iy + noise3D(iy * 0.1, iz * 0.1 + time, ix * 0.1) * 0.5;
      posArray[i * 3 + 2] = iz + noise3D(iz * 0.1, ix * 0.1, iy * 0.1 + time) * 0.5;
    }

    posAttr.needsUpdate = true;
  });

  return (
    <points frustumCulled={false}>
      <bufferGeometry ref={geometryRef} />
      <pointsMaterial
        size={0.025}
        color={new THREE.Color(0, 0.5, 0.4)}
        toneMapped={false}
        transparent
        opacity={0.4}
        sizeAttenuation
        depthWrite={false}
        blending={THREE.AdditiveBlending}
      />
    </points>
  );
}
FILEOF

# --- src/components/landing/FlowingParticles.tsx ---
cat > src/components/landing/FlowingParticles.tsx << 'FILEOF'
import { useRef, useMemo, useEffect } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import type { NodeData, EdgeData } from "@/utils/networkGenerator";
import { noise2D } from "@/utils/noise";

interface FlowingParticlesProps {
  nodes: NodeData[];
  edges: EdgeData[];
}

interface Particle {
  edgeIndex: number;
  t: number;
  speed: number;
}

const PARTICLE_COUNT = 300;

export function FlowingParticles({ nodes, edges }: FlowingParticlesProps) {
  const geometryRef = useRef<THREE.BufferGeometry>(null);

  const { particles, positions } = useMemo(() => {
    const p: Particle[] = [];
    const pos = new Float32Array(PARTICLE_COUNT * 3);

    for (let i = 0; i < PARTICLE_COUNT; i++) {
      p.push({
        edgeIndex: Math.floor(Math.random() * edges.length),
        t: Math.random(),
        speed: 0.15 + Math.random() * 0.6,
      });
    }

    return { particles: p, positions: pos };
  }, [edges.length]);

  useEffect(() => {
    const geom = geometryRef.current;
    if (!geom) return;
    geom.setAttribute("position", new THREE.BufferAttribute(positions, 3));
  }, [positions]);

  useFrame(({ clock }, delta) => {
    const geom = geometryRef.current;
    if (!geom) return;

    const posAttr = geom.getAttribute("position") as THREE.BufferAttribute | null;
    if (!posAttr) return;

    const time = clock.elapsedTime;
    const posArray = posAttr.array as Float32Array;

    for (let i = 0; i < particles.length; i++) {
      const p = particles[i]!;

      p.t += p.speed * delta;
      if (p.t > 1) {
        p.t = p.t - 1;
        p.edgeIndex = Math.floor(Math.random() * edges.length);
      }

      const edge = edges[p.edgeIndex]!;
      const from = nodes[edge.from]!.position;
      const to = nodes[edge.to]!.position;

      const x = from[0] + (to[0] - from[0]) * p.t;
      const y = from[1] + (to[1] - from[1]) * p.t;
      const z = from[2] + (to[2] - from[2]) * p.t;

      const noiseOffset = noise2D(p.t * 3 + i, time * 0.5) * 0.03;

      posArray[i * 3] = x + noiseOffset;
      posArray[i * 3 + 1] = y + noiseOffset;
      posArray[i * 3 + 2] = z + noiseOffset;
    }

    posAttr.needsUpdate = true;
  });

  return (
    <points frustumCulled={false}>
      <bufferGeometry ref={geometryRef} />
      <pointsMaterial
        size={0.04}
        color={new THREE.Color(0, 8, 5)}
        toneMapped={false}
        transparent
        opacity={0.85}
        sizeAttenuation
        depthWrite={false}
        blending={THREE.AdditiveBlending}
      />
    </points>
  );
}
FILEOF

# --- src/components/landing/NetworkConnections.tsx ---
cat > src/components/landing/NetworkConnections.tsx << 'FILEOF'
import { useRef, useMemo, useEffect } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import type { NodeData, EdgeData } from "@/utils/networkGenerator";

interface NetworkConnectionsProps {
  nodes: NodeData[];
  edges: EdgeData[];
}

export function NetworkConnections({ nodes, edges }: NetworkConnectionsProps) {
  const geometryRef = useRef<THREE.BufferGeometry>(null);
  const startTime = useRef<number | null>(null);

  const { positions, colors } = useMemo(() => {
    const posArr = new Float32Array(edges.length * 2 * 3);
    const colArr = new Float32Array(edges.length * 2 * 3);

    for (let i = 0; i < edges.length; i++) {
      const edge = edges[i]!;
      const fromNode = nodes[edge.from]!;
      const toNode = nodes[edge.to]!;

      const idx = i * 6;
      posArr[idx] = fromNode.position[0];
      posArr[idx + 1] = fromNode.position[1];
      posArr[idx + 2] = fromNode.position[2];
      posArr[idx + 3] = toNode.position[0];
      posArr[idx + 4] = toNode.position[1];
      posArr[idx + 5] = toNode.position[2];
    }

    return { positions: posArr, colors: colArr };
  }, [nodes, edges]);

  useEffect(() => {
    const geom = geometryRef.current;
    if (!geom) return;
    geom.setAttribute("position", new THREE.BufferAttribute(positions, 3));
    geom.setAttribute("color", new THREE.BufferAttribute(colors, 3));
  }, [positions, colors]);

  useFrame(({ clock }) => {
    const geom = geometryRef.current;
    if (!geom) return;

    const colorAttr = geom.getAttribute("color") as THREE.BufferAttribute | null;
    if (!colorAttr) return;

    const time = clock.elapsedTime;
    if (startTime.current === null) startTime.current = time;
    const elapsed = time - startTime.current;
    const colorArray = colorAttr.array as Float32Array;

    for (let i = 0; i < edges.length; i++) {
      const edge = edges[i]!;
      const fromNode = nodes[edge.from]!;

      const revealDelay = fromNode.depth * 0.8 + 0.3;
      const revealProgress = Math.min(1, Math.max(0, (elapsed - revealDelay) / 1.0));

      const pulse = 0.4 + 0.6 * (0.5 + 0.5 * Math.sin(time * 0.3 + i * 0.15));
      const intensity = edge.thickness * pulse * revealProgress;

      const idx = i * 6;
      const g = intensity * 1.2;
      const b = intensity * 0.9;

      colorArray[idx] = 0;
      colorArray[idx + 1] = g;
      colorArray[idx + 2] = b;
      colorArray[idx + 3] = 0;
      colorArray[idx + 4] = g * 0.8;
      colorArray[idx + 5] = b * 0.7;
    }

    colorAttr.needsUpdate = true;
  });

  return (
    <lineSegments frustumCulled={false}>
      <bufferGeometry ref={geometryRef} />
      <lineBasicMaterial
        vertexColors
        transparent
        opacity={0.7}
        toneMapped={false}
      />
    </lineSegments>
  );
}
FILEOF

# --- src/components/landing/NetworkNodes.tsx ---
cat > src/components/landing/NetworkNodes.tsx << 'FILEOF'
import { useRef, useMemo } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import type { NodeData } from "@/utils/networkGenerator";
import type { MousePosition } from "@/hooks/useMousePosition";

interface NetworkNodesProps {
  nodes: NodeData[];
  mousePosition: MousePosition;
}

const tempMatrix = new THREE.Matrix4();
const tempColor = new THREE.Color();
const tempPosition = new THREE.Vector3();
const tempScale = new THREE.Vector3();
const tempQuaternion = new THREE.Quaternion();

export function NetworkNodes({ nodes, mousePosition }: NetworkNodesProps) {
  const meshRef = useRef<THREE.InstancedMesh>(null);
  const startTime = useRef<number | null>(null);

  const geometry = useMemo(() => new THREE.SphereGeometry(1, 16, 16), []);
  const material = useMemo(
    () =>
      new THREE.MeshBasicMaterial({
        color: new THREE.Color(0, 4, 3),
        toneMapped: false,
        transparent: true,
      }),
    []
  );

  useFrame(({ clock }) => {
    const mesh = meshRef.current;
    if (!mesh) return;

    const time = clock.elapsedTime;
    if (startTime.current === null) startTime.current = time;
    const elapsed = time - startTime.current;

    for (let i = 0; i < nodes.length; i++) {
      const node = nodes[i]!;

      const revealDelay = node.depth * 0.8;
      const revealProgress = Math.min(1, Math.max(0, (elapsed - revealDelay) / 1.0));

      if (revealProgress <= 0) {
        tempScale.set(0, 0, 0);
        tempPosition.set(...node.position);
        tempMatrix.compose(tempPosition, tempQuaternion, tempScale);
        mesh.setMatrixAt(i, tempMatrix);
        continue;
      }

      const pulse = 1 + 0.3 * Math.sin(time * 0.5 + node.phaseOffset);
      const scale = node.size * pulse * revealProgress;

      tempPosition.set(...node.position);
      tempScale.set(scale, scale, scale);
      tempMatrix.compose(tempPosition, tempQuaternion, tempScale);
      mesh.setMatrixAt(i, tempMatrix);

      const mouseDist = Math.sqrt(
        Math.pow(node.position[0] / 5 - mousePosition.x, 2) +
        Math.pow(node.position[1] / 5 - mousePosition.y, 2)
      );
      const mouseBoost = Math.max(0, 1 - mouseDist) * 0.5;

      const brightness =
        node.brightness *
        (0.6 + 0.4 * Math.sin(time * 0.5 + node.phaseOffset)) *
        revealProgress +
        mouseBoost;

      tempColor.setRGB(0, brightness * 4, brightness * 3);
      mesh.setColorAt(i, tempColor);
    }

    mesh.instanceMatrix.needsUpdate = true;
    if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
  });

  return (
    <instancedMesh
      ref={meshRef}
      args={[geometry, material, nodes.length]}
      frustumCulled={false}
    />
  );
}
FILEOF

# --- src/components/landing/NeuralNetwork.tsx ---
cat > src/components/landing/NeuralNetwork.tsx << 'FILEOF'
import { useRef, useMemo } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import { NetworkNodes } from "./NetworkNodes";
import { NetworkConnections } from "./NetworkConnections";
import { FlowingParticles } from "./FlowingParticles";
import { generateNetwork } from "@/utils/networkGenerator";
import type { MousePosition } from "@/hooks/useMousePosition";

interface NeuralNetworkProps {
  mousePosition: MousePosition;
}

export function NeuralNetwork({ mousePosition }: NeuralNetworkProps) {
  const groupRef = useRef<THREE.Group>(null);

  const network = useMemo(() => generateNetwork(), []);

  useFrame(({ clock }) => {
    const group = groupRef.current;
    if (!group) return;

    const time = clock.elapsedTime;

    group.rotation.y += 0.0008;

    const targetRotX = mousePosition.y * 0.15;
    const targetRotY = mousePosition.x * 0.25;
    group.rotation.x += (targetRotX - group.rotation.x) * 0.015;
    group.rotation.y += (targetRotY - (group.rotation.y % (Math.PI * 2))) * 0.005;

    const breathe = 1 + 0.02 * Math.sin(time * 0.4);
    group.scale.setScalar(breathe);
  });

  return (
    <group ref={groupRef}>
      <NetworkNodes nodes={network.nodes} mousePosition={mousePosition} />
      <NetworkConnections nodes={network.nodes} edges={network.edges} />
      <FlowingParticles nodes={network.nodes} edges={network.edges} />
    </group>
  );
}
FILEOF

# --- src/components/landing/Scene.tsx ---
cat > src/components/landing/Scene.tsx << 'FILEOF'
import { useMemo } from "react";
import { Canvas } from "@react-three/fiber";
import {
  EffectComposer,
  Bloom,
  ChromaticAberration,
  Vignette,
} from "@react-three/postprocessing";
import { BlendFunction } from "postprocessing";
import * as THREE from "three";
import { NeuralNetwork } from "./NeuralNetwork";
import { BackgroundEnvironment } from "./BackgroundEnvironment";
import type { MousePosition } from "@/hooks/useMousePosition";

interface SceneProps {
  mousePosition: MousePosition;
}

export function Scene({ mousePosition }: SceneProps) {
  const chromaticOffset = useMemo(() => new THREE.Vector2(0.0005, 0.0005), []);

  return (
    <Canvas
      camera={{ position: [0, 0, 8], fov: 60 }}
      gl={{ antialias: true, alpha: false }}
      dpr={[1, 1.5]}
      style={{
        position: "fixed",
        top: 0,
        left: 0,
        width: "100vw",
        height: "100vh",
      }}
    >
      <color attach="background" args={["#020010"]} />
      <fog attach="fog" args={["#020010", 8, 25]} />
      <NeuralNetwork mousePosition={mousePosition} />
      <BackgroundEnvironment />
      <EffectComposer>
        <Bloom
          intensity={1.5}
          luminanceThreshold={0.2}
          luminanceSmoothing={0.9}
          mipmapBlur
        />
        <ChromaticAberration
          blendFunction={BlendFunction.NORMAL}
          offset={chromaticOffset}
          radialModulation={false}
          modulationOffset={0}
        />
        <Vignette darkness={0.7} offset={0.3} />
      </EffectComposer>
    </Canvas>
  );
}
FILEOF

# --- src/components/landing/PasswordGate.tsx ---
cat > src/components/landing/PasswordGate.tsx << 'FILEOF'
import { useState, useRef, useCallback } from "react";
import { Lock } from "lucide-react";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";

const CORRECT_PASSWORD = "logan2026";

interface PasswordGateProps {
  onAuthenticated: () => void;
}

export function PasswordGate({ onAuthenticated }: PasswordGateProps) {
  const [password, setPassword] = useState("");
  const [shaking, setShaking] = useState(false);
  const [error, setError] = useState(false);
  const [exiting, setExiting] = useState(false);
  const inputRef = useRef<HTMLInputElement>(null);

  const handleSubmit = useCallback(() => {
    if (password === CORRECT_PASSWORD) {
      setExiting(true);
      setTimeout(() => {
        onAuthenticated();
      }, 800);
    } else {
      setError(true);
      setShaking(true);
      setPassword("");
      setTimeout(() => {
        setShaking(false);
      }, 500);
      setTimeout(() => {
        setError(false);
        inputRef.current?.focus();
      }, 1500);
    }
  }, [password, onAuthenticated]);

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === "Enter") {
      handleSubmit();
    }
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center"
      style={{
        backgroundColor: "rgba(0, 0, 0, 0.7)",
        backdropFilter: "blur(12px)",
        WebkitBackdropFilter: "blur(12px)",
        transition: "opacity 0.8s ease-out, transform 0.8s ease-out",
        opacity: exiting ? 0 : 1,
        transform: exiting ? "scale(1.05)" : "scale(1)",
        pointerEvents: exiting ? "none" : "auto",
      }}
    >
      <div
        className="flex flex-col items-center gap-6 p-8 rounded-2xl"
        style={{
          backgroundColor: "rgba(15, 15, 30, 0.6)",
          border: "1px solid rgba(0, 200, 180, 0.15)",
          boxShadow: "0 0 40px rgba(0, 200, 180, 0.08)",
          minWidth: "320px",
        }}
      >
        <div
          className="flex items-center justify-center w-14 h-14 rounded-full"
          style={{
            backgroundColor: "rgba(0, 200, 180, 0.08)",
            border: "1px solid rgba(0, 200, 180, 0.2)",
          }}
        >
          <Lock
            size={24}
            style={{ color: "rgba(0, 220, 190, 0.8)" }}
          />
        </div>

        <div className="text-center">
          <h1
            className="text-lg font-light tracking-widest uppercase"
            style={{ color: "rgba(0, 220, 190, 0.9)" }}
          >
            Access Required
          </h1>
          <p
            className="mt-1 text-xs tracking-wide"
            style={{ color: "rgba(200, 200, 220, 0.4)" }}
          >
            Enter the password to continue
          </p>
        </div>

        <div
          className="flex flex-col gap-3 w-full"
          style={{
            animation: shaking ? "shake 0.5s ease-in-out" : "none",
          }}
        >
          <Input
            ref={inputRef}
            type="password"
            placeholder="Password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            onKeyDown={handleKeyDown}
            autoFocus
            className="h-11 text-sm tracking-wider"
            style={{
              backgroundColor: "rgba(0, 0, 10, 0.5)",
              border: error
                ? "1px solid rgba(255, 80, 80, 0.6)"
                : "1px solid rgba(0, 200, 180, 0.25)",
              color: "rgba(220, 240, 240, 0.9)",
              borderRadius: "8px",
              outline: "none",
              boxShadow: error
                ? "0 0 15px rgba(255, 80, 80, 0.15)"
                : "0 0 15px rgba(0, 200, 180, 0.05)",
              transition: "border-color 0.3s, box-shadow 0.3s",
            }}
          />

          <Button
            onClick={handleSubmit}
            className="h-11 text-sm font-medium tracking-wider uppercase"
            style={{
              backgroundColor: "rgba(0, 180, 160, 0.2)",
              border: "1px solid rgba(0, 200, 180, 0.3)",
              color: "rgba(0, 220, 190, 0.9)",
              borderRadius: "8px",
              boxShadow: "0 0 20px rgba(0, 255, 200, 0.1)",
              transition: "all 0.3s ease",
            }}
            onMouseEnter={(e) => {
              e.currentTarget.style.backgroundColor = "rgba(0, 180, 160, 0.35)";
              e.currentTarget.style.boxShadow = "0 0 30px rgba(0, 255, 200, 0.2)";
            }}
            onMouseLeave={(e) => {
              e.currentTarget.style.backgroundColor = "rgba(0, 180, 160, 0.2)";
              e.currentTarget.style.boxShadow = "0 0 20px rgba(0, 255, 200, 0.1)";
            }}
          >
            Enter
          </Button>
        </div>

        {error && (
          <p
            className="text-xs tracking-wide"
            style={{
              color: "rgba(255, 100, 100, 0.7)",
              transition: "opacity 0.3s",
            }}
          >
            Incorrect password
          </p>
        )}
      </div>
    </div>
  );
}
FILEOF

# --- src/pages/Landing.tsx ---
mkdir -p src/pages
cat > src/pages/Landing.tsx << 'FILEOF'
import { useState } from "react";
import { Scene } from "@/components/landing/Scene";
import { PasswordGate } from "@/components/landing/PasswordGate";
import { useMousePosition } from "@/hooks/useMousePosition";

export default function Landing() {
  const [authenticated, setAuthenticated] = useState(false);
  const mousePosition = useMousePosition();

  return (
    <div style={{ position: "fixed", inset: 0, background: "#020010" }}>
      <Scene mousePosition={mousePosition} />
      {!authenticated && (
        <PasswordGate onAuthenticated={() => setAuthenticated(true)} />
      )}
    </div>
  );
}
FILEOF

echo ""
echo "==> Adding CSS keyframes to src/index.css..."
# Only append if not already present
if ! grep -q "@keyframes shake" src/index.css 2>/dev/null; then
  cat >> src/index.css << 'CSSEOF'

/* Landing page animations */
@keyframes shake {
  0%, 100% { transform: translateX(0); }
  10%, 30%, 50%, 70%, 90% { transform: translateX(-4px); }
  20%, 40%, 60%, 80% { transform: translateX(4px); }
}

@keyframes glow-pulse {
  0%, 100% { box-shadow: 0 0 10px rgba(0, 255, 200, 0.2); }
  50% { box-shadow: 0 0 25px rgba(0, 255, 200, 0.4); }
}
CSSEOF
  echo "    Added keyframes to src/index.css"
else
  echo "    Keyframes already present in src/index.css"
fi

echo ""
echo "==> Patching src/App.tsx with Landing route..."

# Add Landing import if not already present
if ! grep -q 'import Landing from' src/App.tsx 2>/dev/null; then
  # Insert the Landing import after the last existing import line
  LAST_IMPORT_LINE=$(grep -n '^import ' src/App.tsx | tail -1 | cut -d: -f1)
  if [ -n "$LAST_IMPORT_LINE" ]; then
    sed -i "${LAST_IMPORT_LINE}a\\import Landing from \"@/pages/Landing\";" src/App.tsx
    echo "    Added Landing import to src/App.tsx"
  else
    echo "    WARNING: Could not find import lines in src/App.tsx. Please add manually:"
    echo "      import Landing from \"@/pages/Landing\";"
  fi
else
  echo "    Landing import already present in src/App.tsx"
fi

# Add Landing route if not already present
if ! grep -q 'path="/landing"' src/App.tsx 2>/dev/null; then
  # Insert the /landing route before the catch-all route or last </Routes>
  if grep -q 'path="\*"' src/App.tsx; then
    sed -i '/path="\*"/i\            <Route path="/landing" element={<Landing />} />' src/App.tsx
    echo "    Added /landing route to src/App.tsx"
  elif grep -q '</Routes>' src/App.tsx; then
    sed -i '/<\/Routes>/i\            <Route path="/landing" element={<Landing />} />' src/App.tsx
    echo "    Added /landing route to src/App.tsx"
  else
    echo "    WARNING: Could not find <Routes> block in src/App.tsx. Please add manually:"
    echo "      <Route path=\"/landing\" element={<Landing />} />"
  fi
else
  echo "    /landing route already present in src/App.tsx"
fi

echo ""
echo "============================================================"
echo "  DONE! Files created and App.tsx patched."
echo ""
echo "  Push to GitHub to deploy:"
echo ""
echo "    git add . && git commit -m \"Add 3D landing page\" && git push"
echo ""
echo "  Visit /landing on your deployed site!"
echo "============================================================"
