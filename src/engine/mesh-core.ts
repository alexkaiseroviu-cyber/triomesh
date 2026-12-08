export type Vec3 = readonly [number, number, number];
export type MeshFace = readonly number[];
export type EditableMesh = {
  vertices: Vec3[];
  faces: MeshFace[];
};

const EPSILON = 1e-8;
const add = (a: Vec3, b: Vec3): Vec3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub = (a: Vec3, b: Vec3): Vec3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const scale = (a: Vec3, amount: number): Vec3 => [a[0] * amount, a[1] * amount, a[2] * amount];
const dot = (a: Vec3, b: Vec3): number => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a: Vec3, b: Vec3): Vec3 => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];
const length = (a: Vec3): number => Math.sqrt(dot(a, a));
const normalize = (a: Vec3): Vec3 => {
  const magnitude = length(a);
  if (magnitude < EPSILON) throw new Error('Cannot normalize a zero-length vector');
  return scale(a, 1 / magnitude);
};

export function validateMesh(mesh: EditableMesh): void {
  if (!mesh || !Array.isArray(mesh.vertices) || !Array.isArray(mesh.faces)) throw new Error('Mesh must contain vertices and faces');
  mesh.vertices.forEach((vertex, index) => {
    if (!Array.isArray(vertex) || vertex.length !== 3 || vertex.some(value => !Number.isFinite(value))) {
      throw new Error(`Vertex ${index} must contain three finite coordinates`);
    }
  });
  mesh.faces.forEach((face, faceIndex) => {
    if (!Array.isArray(face) || face.length < 3) throw new Error(`Face ${faceIndex} must contain at least three vertices`);
    if (new Set(face).size !== face.length) throw new Error(`Face ${faceIndex} contains duplicate vertex indices`);
    face.forEach(index => {
      if (!Number.isInteger(index) || index < 0 || index >= mesh.vertices.length) throw new Error(`Face ${faceIndex} references an invalid vertex`);
    });
    if (length(faceNormal(mesh, faceIndex)) < EPSILON) throw new Error(`Face ${faceIndex} is degenerate`);
  });
}

export function createCubeMesh(size = 2): EditableMesh {
  if (!Number.isFinite(size) || size <= 0) throw new Error('Cube size must be a positive finite number');
  const h = size / 2;
  return {
    vertices: [
      [-h, -h, -h], [h, -h, -h], [h, h, -h], [-h, h, -h],
      [-h, -h, h], [h, -h, h], [h, h, h], [-h, h, h],
    ],
    faces: [
      [0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3],
      [1, 2, 6, 5], [0, 1, 5, 4], [3, 7, 6, 2],
    ],
  };
}

export function faceNormal(mesh: EditableMesh, faceIndex: number): Vec3 {
  const face = mesh.faces[faceIndex];
  if (!face || face.length < 3) throw new Error('Face does not exist or is invalid');
  const origin = mesh.vertices[face[0]];
  let normal: Vec3 = [0, 0, 0];
  for (let i = 1; i < face.length - 1; i++) {
    normal = add(normal, cross(sub(mesh.vertices[face[i]], origin), sub(mesh.vertices[face[i + 1]], origin)));
  }
  return normalize(normal);
}

export function triangulateMesh(mesh: EditableMesh): number[] {
  validateMesh(mesh);
  const triangles: number[] = [];
  mesh.faces.forEach(face => {
    for (let i = 1; i < face.length - 1; i++) triangles.push(face[0], face[i], face[i + 1]);
  });
  return triangles;
}

export function extrudeFace(mesh: EditableMesh, faceIndex: number, distance: number): EditableMesh {
  validateMesh(mesh);
  if (!Number.isFinite(distance) || Math.abs(distance) < EPSILON) throw new Error('Extrusion distance must be finite and non-zero');
  const sourceFace = mesh.faces[faceIndex];
  if (!sourceFace) throw new Error('Face does not exist');
  const normal = faceNormal(mesh, faceIndex);
  const vertices = mesh.vertices.map(vertex => [...vertex] as Vec3);
  const cap = sourceFace.map(index => {
    const nextIndex = vertices.length;
    vertices.push(add(vertices[index], scale(normal, distance)));
    return nextIndex;
  });
  const faces = mesh.faces.filter((_, index) => index !== faceIndex).map(face => [...face]);
  for (let i = 0; i < sourceFace.length; i++) {
    const next = (i + 1) % sourceFace.length;
    faces.push([sourceFace[i], sourceFace[next], cap[next], cap[i]]);
  }
  faces.push(cap);
  const result = { vertices, faces };
  validateMesh(result);
  return result;
}

export function insetFace(mesh: EditableMesh, faceIndex: number, amount: number): EditableMesh {
  validateMesh(mesh);
  if (!Number.isFinite(amount) || amount <= 0 || amount >= 1) throw new Error('Inset amount must be between 0 and 1');
  const sourceFace = mesh.faces[faceIndex];
  if (!sourceFace) throw new Error('Face does not exist');
  const centroid = sourceFace.reduce<Vec3>((sum, index) => add(sum, mesh.vertices[index]), [0, 0, 0]);
  const center = scale(centroid, 1 / sourceFace.length);
  const vertices = mesh.vertices.map(vertex => [...vertex] as Vec3);
  const inner = sourceFace.map(index => {
    const nextIndex = vertices.length;
    vertices.push(add(mesh.vertices[index], scale(sub(center, mesh.vertices[index]), amount)));
    return nextIndex;
  });
  const faces = mesh.faces.filter((_, index) => index !== faceIndex).map(face => [...face]);
  for (let i = 0; i < sourceFace.length; i++) {
    const next = (i + 1) % sourceFace.length;
    faces.push([sourceFace[i], sourceFace[next], inner[next], inner[i]]);
  }
  faces.push(inner);
  const result = { vertices, faces };
  validateMesh(result);
  return result;
}

/** Simple face bevel: inset then extrude the new face by a small distance.
 *  This is a first-pass professional modeling primitive; full edge bevel and
 *  profile control remain future work. */
export function bevelFace(mesh: EditableMesh, faceIndex: number, insetAmount = 0.12, extrudeDistance = 0.08): EditableMesh {
  const inset = insetFace(mesh, faceIndex, insetAmount);
  // The new face is the last face after inset.
  return extrudeFace(inset, inset.faces.length - 1, extrudeDistance);
}
