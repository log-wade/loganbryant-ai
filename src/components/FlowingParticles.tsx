import { useRef, useMemo } from "react";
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
  const pointsRef = useRef<THREE.Points>(null);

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

  useFrame(({ clock }, delta) => {
    const pts = pointsRef.current;
    if (!pts) return;

    const time = clock.elapsedTime;
    const posAttr = pts.geometry.getAttribute("position") as THREE.BufferAttribute;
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

      // Lerp between edge endpoints
      const x = from[0] + (to[0] - from[0]) * p.t;
      const y = from[1] + (to[1] - from[1]) * p.t;
      const z = from[2] + (to[2] - from[2]) * p.t;

      // Small perpendicular noise offset for organic movement
      const noiseOffset = noise2D(p.t * 3 + i, time * 0.5) * 0.03;

      posArray[i * 3] = x + noiseOffset;
      posArray[i * 3 + 1] = y + noiseOffset;
      posArray[i * 3 + 2] = z + noiseOffset;
    }

    posAttr.needsUpdate = true;
  });

  return (
    <points ref={pointsRef} frustumCulled={false}>
      <bufferGeometry>
        <bufferAttribute
          attach="attributes-position"
          args={[positions, 3]}
        />
      </bufferGeometry>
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
