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
