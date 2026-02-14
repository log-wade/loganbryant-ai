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
