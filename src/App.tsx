import { useState } from "react";
import { Scene } from "@/components/Scene";
import { PasswordGate } from "@/components/PasswordGate";
import { useMousePosition } from "@/hooks/useMousePosition";

export default function App() {
  const [authenticated, setAuthenticated] = useState(false);
  const mousePosition = useMousePosition();

  return (
    <>
      <Scene mousePosition={mousePosition} />
      {!authenticated && (
        <PasswordGate onAuthenticated={() => setAuthenticated(true)} />
      )}
    </>
  );
}
