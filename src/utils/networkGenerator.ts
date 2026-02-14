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

  // Create root node at origin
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

    // Fewer children at deeper levels
    const maxChildren = Math.max(1, 4 - Math.floor(currentDepth * 0.5));
    const minChildren = Math.max(1, 2 - Math.floor(currentDepth * 0.3));
    const numChildren = minChildren + Math.floor(Math.random() * (maxChildren - minChildren + 1));
    const currentLength = BRANCH_LENGTH * Math.pow(LENGTH_DECAY, currentDepth);

    for (let c = 0; c < numChildren; c++) {
      if (nodes.length >= MAX_NODES) break;

      // Random direction in spherical coordinates
      const theta = Math.random() * Math.PI * 2;
      const phi = Math.acos(2 * Math.random() - 1);
      const r = currentLength * (0.7 + Math.random() * 0.6);

      const dx = r * Math.sin(phi) * Math.cos(theta);
      const dy = r * Math.sin(phi) * Math.sin(theta);
      const dz = r * Math.cos(phi);

      // Simplex noise perturbation for organic feel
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

  // Add cross-connections for the mesh-like neural network feel
  for (let i = 0; i < nodes.length; i++) {
    for (let j = i + 2; j < nodes.length; j++) {
      const d = distance(nodes[i]!.position, nodes[j]!.position);
      if (d < CROSS_CONNECTION_DIST && Math.random() < CROSS_CONNECTION_PROB) {
        // Avoid duplicating existing tree edges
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
