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

    // Slow auto-rotation
    group.rotation.y += 0.0008;

    // Mouse parallax (smooth follow)
    const targetRotX = mousePosition.y * 0.15;
    const targetRotY = mousePosition.x * 0.25;
    group.rotation.x += (targetRotX - group.rotation.x) * 0.015;
    // Add to existing rotation for cumulative effect
    group.rotation.y += (targetRotY - (group.rotation.y % (Math.PI * 2))) * 0.005;

    // Breathing scale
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
