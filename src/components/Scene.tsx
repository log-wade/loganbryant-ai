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
