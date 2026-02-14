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
