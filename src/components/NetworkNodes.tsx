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

      // Growth reveal: fade in based on depth over first 5 seconds
      const revealDelay = node.depth * 0.8;
      const revealProgress = Math.min(1, Math.max(0, (elapsed - revealDelay) / 1.0));

      if (revealProgress <= 0) {
        tempScale.set(0, 0, 0);
        tempPosition.set(...node.position);
        tempMatrix.compose(tempPosition, tempQuaternion, tempScale);
        mesh.setMatrixAt(i, tempMatrix);
        continue;
      }

      // Pulsing scale
      const pulse = 1 + 0.3 * Math.sin(time * 0.5 + node.phaseOffset);
      const scale = node.size * pulse * revealProgress;

      tempPosition.set(...node.position);
      tempScale.set(scale, scale, scale);
      tempMatrix.compose(tempPosition, tempQuaternion, tempScale);
      mesh.setMatrixAt(i, tempMatrix);

      // Brightness based on pulsing + mouse proximity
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
