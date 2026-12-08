export type Vec3 = readonly [number, number, number];
export type MeshFace = readonly number[];

/** Edges refer to stable vertex IDs; faces are derived whenever topology is rebuilt. */
export type MeshEdge = { id: number; vertexIds: [number, number]; faceIds: number[] };
export type EditableMesh = {
  /** Positions stay in an indexed array for compatibility with Three.js geometry. */
  vertices: Vec3[];
  /** Ordered vertex indices; winding defines the face normal. */
  faces: MeshFace[];
  /** Optional for backwards-compatible project files; assigned on first topology rebuild. */
  vertexIds?: number[];
  faceIds?: number[];
  edges?: MeshEdge[];
  nextId?: number;
};

export type MeshTopology = {
  edges: MeshEdge[];
  vertexToEdges: Map<number, number[]>;
  vertexToFaces: Map<number, number[]>;
  edgeToFaces: Map<number, number[]>;
  faceToEdges: Map<number, number[]>;
  connectedComponents: number[][];
  boundaryEdgeIds: number[];
  nonManifoldEdgeIds: number[];
  isolatedVertexIds: number[];
};

const EPSILON = 1e-8;
const add = (a: Vec3, b: Vec3): Vec3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub = (a: Vec3, b: Vec3): Vec3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const scale = (a: Vec3, amount: number): Vec3 => [a[0] * amount, a[1] * amount, a[2] * amount];
const dot = (a: Vec3, b: Vec3): number => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a: Vec3, b: Vec3): Vec3 => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const length = (a: Vec3): number => Math.sqrt(dot(a, a));
const normalize = (a: Vec3): Vec3 => {
  const magnitude = length(a);
  if (magnitude < EPSILON) throw new Error('Cannot normalize a zero-length vector');
  return scale(a, 1 / magnitude);
};
const edgeKey = (a: number, b: number): string => a < b ? `${a}:${b}` : `${b}:${a}`;
const cloneMesh = (mesh: EditableMesh): EditableMesh => ({
  vertices: mesh.vertices.map(vertex => [...vertex] as Vec3),
  faces: mesh.faces.map(face => [...face]),
  ...(mesh.vertexIds ? { vertexIds: [...mesh.vertexIds] } : {}),
  ...(mesh.faceIds ? { faceIds: [...mesh.faceIds] } : {}),
  ...(mesh.edges ? { edges: mesh.edges.map(edge => ({ id: edge.id, vertexIds: [...edge.vertexIds] as [number, number], faceIds: [...edge.faceIds] })) } : {}),
  ...(mesh.nextId !== undefined ? { nextId: mesh.nextId } : {}),
});

function allocateId(mesh: EditableMesh): number {
  const ids = [...(mesh.vertexIds ?? []), ...(mesh.faceIds ?? []), ...(mesh.edges ?? []).map(edge => edge.id)];
  const id = Math.max(mesh.nextId ?? 1, ...ids.map(value => value + 1), 1);
  mesh.nextId = id + 1;
  return id;
}

/** Return a copy with stable IDs and edge/face incidence rebuilt from ordered faces. */
export function rebuildTopology(source: EditableMesh): EditableMesh {
  if (!source || !Array.isArray(source.vertices) || !Array.isArray(source.faces)) throw new Error('Mesh must contain vertices and faces');
  const mesh = cloneMesh(source);
  const used = new Set<number>();
  const acceptIds = (ids: number[] | undefined, count: number): ids is number[] =>
    !!ids && ids.length === count && ids.every(id => Number.isSafeInteger(id) && id > 0) && new Set(ids).size === ids.length && ids.every(id => !used.has(id));
  if (!acceptIds(mesh.vertexIds, mesh.vertices.length)) mesh.vertexIds = [];
  for (let i = 0; i < mesh.vertices.length; i++) {
    if (mesh.vertexIds[i] === undefined || used.has(mesh.vertexIds[i])) mesh.vertexIds[i] = Math.max(1, ...used) + 1;
    used.add(mesh.vertexIds[i]);
  }
  if (!acceptIds(mesh.faceIds, mesh.faces.length)) mesh.faceIds = [];
  for (let i = 0; i < mesh.faces.length; i++) {
    if (mesh.faceIds[i] === undefined || used.has(mesh.faceIds[i])) mesh.faceIds[i] = Math.max(1, ...used) + 1;
    used.add(mesh.faceIds[i]);
  }

  const existing = new Map<string, number>();
  for (const edge of mesh.edges ?? []) {
    if (!Array.isArray(edge.vertexIds) || edge.vertexIds.length !== 2 || !Number.isSafeInteger(edge.id)) continue;
    existing.set(edgeKey(edge.vertexIds[0], edge.vertexIds[1]), edge.id);
  }
  const incident = new Map<string, number[]>();
  mesh.faces.forEach((face, faceIndex) => {
    const faceId = mesh.faceIds![faceIndex];
    for (let i = 0; i < face.length; i++) {
      const a = mesh.vertexIds![face[i]], b = mesh.vertexIds![face[(i + 1) % face.length]];
      if (a === undefined || b === undefined || a === b) continue;
      const key = edgeKey(a, b);
      const faces = incident.get(key) ?? [];
      faces.push(faceId);
      incident.set(key, faces);
    }
  });
  const edgeVertices = new Map<string, [number, number]>();
  for (const edge of mesh.edges ?? []) {
    if (edge.vertexIds.length !== 2 || edge.vertexIds[0] === edge.vertexIds[1]) continue;
    edgeVertices.set(edgeKey(...edge.vertexIds), [...edge.vertexIds]);
  }
  incident.forEach((_faces, key) => {
    const pair = key.split(':').map(Number) as [number, number];
    edgeVertices.set(key, pair);
  });
  const edges: MeshEdge[] = [];
  for (const [key, vertexIds] of edgeVertices) {
    let id = existing.get(key);
    if (!id || used.has(id)) id = Math.max(1, ...used) + 1;
    used.add(id);
    edges.push({ id, vertexIds, faceIds: [...(incident.get(key) ?? [])] });
  }
  mesh.edges = edges;
  mesh.nextId = Math.max(mesh.nextId ?? 1, ...used.map(id => id + 1), 1);
  return mesh;
}

function assertPosition(position: Vec3): void {
  if (!Array.isArray(position) || position.length !== 3 || position.some(value => !Number.isFinite(value))) {
    throw new Error('Vertex position must contain three finite coordinates');
  }
}

export function buildTopology(input: EditableMesh): MeshTopology {
  const mesh = rebuildTopology(input);
  const vertexToEdges = new Map<number, number[]>((mesh.vertexIds ?? []).map(id => [id, []]));
  const vertexToFaces = new Map<number, number[]>((mesh.vertexIds ?? []).map(id => [id, []]));
  const edgeToFaces = new Map<number, number[]>();
  const faceToEdges = new Map<number, number[]>();
  const edgeByKey = new Map<string, MeshEdge>();
  mesh.edges!.forEach(edge => {
    edgeByKey.set(edgeKey(...edge.vertexIds), edge);
    edgeToFaces.set(edge.id, [...edge.faceIds]);
    for (const vertexId of edge.vertexIds) vertexToEdges.get(vertexId)?.push(edge.id);
  });
  mesh.faces.forEach((face, faceIndex) => {
    const faceId = mesh.faceIds![faceIndex];
    const faceEdges: number[] = [];
    face.forEach((vertexIndex, i) => {
      const vertexId = mesh.vertexIds![vertexIndex];
      vertexToFaces.get(vertexId)?.push(faceId);
      const nextId = mesh.vertexIds![face[(i + 1) % face.length]];
      const edge = edgeByKey.get(edgeKey(vertexId, nextId));
      if (edge) faceEdges.push(edge.id);
    });
    faceToEdges.set(faceId, faceEdges);
  });
  const unseen = new Set(mesh.vertexIds);
  const connectedComponents: number[][] = [];
  while (unseen.size) {
    const start = unseen.values().next().value as number;
    unseen.delete(start);
    const component: number[] = [], queue = [start];
    while (queue.length) {
      const vertexId = queue.pop()!;
      component.push(vertexId);
      for (const edgeId of vertexToEdges.get(vertexId) ?? []) {
        const edge = mesh.edges!.find(item => item.id === edgeId)!;
        const other = edge.vertexIds[0] === vertexId ? edge.vertexIds[1] : edge.vertexIds[0];
        if (unseen.delete(other)) queue.push(other);
      }
    }
    connectedComponents.push(component);
  }
  return {
    edges: mesh.edges!, vertexToEdges, vertexToFaces, edgeToFaces, faceToEdges, connectedComponents,
    boundaryEdgeIds: mesh.edges!.filter(edge => edge.faceIds.length === 1).map(edge => edge.id),
    nonManifoldEdgeIds: mesh.edges!.filter(edge => edge.faceIds.length > 2).map(edge => edge.id),
    isolatedVertexIds: mesh.vertices.flatMap((_vertex, index) => {
      const id = mesh.vertexIds![index];
      return (vertexToEdges.get(id)?.length ?? 0) === 0 && (vertexToFaces.get(id)?.length ?? 0) === 0 ? [id] : [];
    }),
  };
}

export function validateMesh(mesh: EditableMesh): void {
  if (!mesh || !Array.isArray(mesh.vertices) || !Array.isArray(mesh.faces)) throw new Error('Mesh must contain vertices and faces');
  mesh.vertices.forEach((vertex, index) => {
    if (!Array.isArray(vertex) || vertex.length !== 3 || vertex.some(value => !Number.isFinite(value))) throw new Error(`Vertex ${index} must contain three finite coordinates`);
  });
  mesh.faces.forEach((face, faceIndex) => {
    if (!Array.isArray(face) || face.length < 3) throw new Error(`Face ${faceIndex} must contain at least three vertices`);
    if (new Set(face).size !== face.length) throw new Error(`Face ${faceIndex} contains duplicate vertex indices`);
    face.forEach(index => {
      if (!Number.isInteger(index) || index < 0 || index >= mesh.vertices.length) throw new Error(`Face ${faceIndex} references an invalid vertex`);
    });
    let areaVector: Vec3 = [0, 0, 0];
    for (let i = 0; i < face.length; i++) {
      const current = mesh.vertices[face[i]], next = mesh.vertices[face[(i + 1) % face.length]];
      areaVector = add(areaVector, cross(current, next));
      if (length(sub(current, next)) < EPSILON) throw new Error(`Face ${faceIndex} contains a zero-length edge`);
    }
    if (length(areaVector) < EPSILON) throw new Error(`Face ${faceIndex} is degenerate`);
  });
  if (mesh.vertexIds || mesh.faceIds || mesh.edges) {
    const normalized = rebuildTopology(mesh);
    if (mesh.vertexIds && (mesh.vertexIds.length !== mesh.vertices.length || new Set(mesh.vertexIds).size !== mesh.vertexIds.length)) throw new Error('Vertex identifiers must be unique and match vertices');
    if (mesh.faceIds && (mesh.faceIds.length !== mesh.faces.length || new Set(mesh.faceIds).size !== mesh.faceIds.length)) throw new Error('Face identifiers must be unique and match faces');
    const knownVertices = new Set(normalized.vertexIds);
    const seen = new Set<number>([...(mesh.vertexIds ?? []), ...(mesh.faceIds ?? [])]);
    for (const edge of mesh.edges ?? []) {
      if (!Number.isSafeInteger(edge.id) || edge.id <= 0 || seen.has(edge.id)) throw new Error('Edge identifiers must be valid and unique');
      seen.add(edge.id);
      if (edge.vertexIds.length !== 2 || edge.vertexIds[0] === edge.vertexIds[1] || edge.vertexIds.some(id => !knownVertices.has(id))) throw new Error('Edge references invalid vertices');
    }
  }
}

export function analyzeMesh(mesh: EditableMesh): MeshTopology {
  validateMesh(mesh);
  return buildTopology(mesh);
}

export function createEmptyMesh(): EditableMesh {
  return rebuildTopology({ vertices: [], faces: [], vertexIds: [], faceIds: [], edges: [], nextId: 1 });
}

export function createPlaneMesh(size = 2): EditableMesh {
  if (!Number.isFinite(size) || size <= 0) throw new Error('Plane size must be a positive finite number');
  const h = size / 2;
  return rebuildTopology({ vertices: [[-h, 0, -h], [h, 0, -h], [h, 0, h], [-h, 0, h]], faces: [[0, 3, 2, 1]] });
}

export function createCubeMesh(size = 2): EditableMesh {
  if (!Number.isFinite(size) || size <= 0) throw new Error('Cube size must be a positive finite number');
  const h = size / 2;
  return rebuildTopology({
    vertices: [[-h, -h, -h], [h, -h, -h], [h, h, -h], [-h, h, -h], [-h, -h, h], [h, -h, h], [h, h, h], [-h, h, h]],
    faces: [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [0, 1, 5, 4], [3, 7, 6, 2]],
  });
}

export function faceNormal(mesh: EditableMesh, faceIndex: number): Vec3 {
  const face = mesh.faces[faceIndex];
  if (!face || face.length < 3) throw new Error('Face does not exist or is invalid');
  let normal: Vec3 = [0, 0, 0];
  for (let i = 0; i < face.length; i++) normal = add(normal, cross(mesh.vertices[face[i]], mesh.vertices[face[(i + 1) % face.length]]));
  return normalize(normal);
}

export function triangulateMesh(mesh: EditableMesh): number[] {
  validateMesh(mesh);
  const triangles: number[] = [];
  mesh.faces.forEach(face => { for (let i = 1; i < face.length - 1; i++) triangles.push(face[0], face[i], face[i + 1]); });
  return triangles;
}

function finalize(vertices: Vec3[], faces: MeshFace[], source: EditableMesh, vertexIds?: number[], faceIds?: number[], edges?: MeshEdge[]): EditableMesh {
  const result = rebuildTopology({ vertices, faces, vertexIds: vertexIds ?? source.vertexIds, faceIds, edges: edges ?? source.edges, nextId: source.nextId });
  validateMesh(result);
  return result;
}

export function addVertex(mesh: EditableMesh, position: Vec3): { mesh: EditableMesh; vertexId: number } {
  validateMesh(mesh); assertPosition(position);
  const result = rebuildTopology(mesh), id = allocateId(result);
  result.vertices.push([...position] as Vec3); result.vertexIds!.push(id);
  return { mesh: rebuildTopology(result), vertexId: id };
}

export function addEdge(mesh: EditableMesh, vertexAId: number, vertexBId: number): { mesh: EditableMesh; edgeId: number } {
  validateMesh(mesh);
  if (vertexAId === vertexBId) throw new Error('An edge must connect two different vertices');
  const result = rebuildTopology(mesh), known = new Set(result.vertexIds);
  if (!known.has(vertexAId) || !known.has(vertexBId)) throw new Error('Edge references a vertex that does not exist');
  const existing = result.edges!.find(edge => edgeKey(...edge.vertexIds) === edgeKey(vertexAId, vertexBId));
  if (existing) return { mesh: result, edgeId: existing.id };
  const edgeId = allocateId(result);
  result.edges!.push({ id: edgeId, vertexIds: [vertexAId, vertexBId], faceIds: [] });
  return { mesh: rebuildTopology(result), edgeId };
}

export function createFace(mesh: EditableMesh, orderedVertexIds: number[]): { mesh: EditableMesh; faceId: number } {
  validateMesh(mesh);
  const result = rebuildTopology(mesh);
  if (orderedVertexIds.length < 3 || new Set(orderedVertexIds).size !== orderedVertexIds.length) throw new Error('A face needs at least three distinct vertices');
  const indexes = orderedVertexIds.map(id => result.vertexIds!.indexOf(id));
  if (indexes.some(index => index < 0)) throw new Error('Face references a vertex that does not exist');
  const id = allocateId(result);
  const candidate = rebuildTopology({ ...result, faces: [...result.faces, indexes], faceIds: [...result.faceIds!, id] });
  validateMesh(candidate);
  return { mesh: candidate, faceId: id };
}

export function removeFace(mesh: EditableMesh, faceId: number): EditableMesh {
  validateMesh(mesh);
  const index = (mesh.faceIds ?? []).indexOf(faceId);
  if (index < 0) throw new Error('Face does not exist');
  return finalize(mesh.vertices, mesh.faces.filter((_face, i) => i !== index), mesh,
    mesh.vertexIds, mesh.faceIds!.filter((_id, i) => i !== index), mesh.edges);
}

export function removeEdge(mesh: EditableMesh, edgeId: number): EditableMesh {
  validateMesh(mesh);
  const edge = mesh.edges?.find(item => item.id === edgeId);
  if (!edge) throw new Error('Edge does not exist');
  const a = mesh.vertexIds!.indexOf(edge.vertexIds[0]), b = mesh.vertexIds!.indexOf(edge.vertexIds[1]);
  const removedFaces = new Set<number>();
  mesh.faces.forEach((face, faceIndex) => {
    for (let i = 0; i < face.length; i++) if (edgeKey(face[i], face[(i + 1) % face.length]) === edgeKey(a, b)) removedFaces.add(faceIndex);
  });
  return finalize(mesh.vertices, mesh.faces.filter((_face, i) => !removedFaces.has(i)), mesh, mesh.vertexIds,
    mesh.faceIds!.filter((_id, i) => !removedFaces.has(i)), mesh.edges.filter(item => item.id !== edgeId));
}

export function removeVertex(mesh: EditableMesh, vertexId: number): EditableMesh {
  validateMesh(mesh);
  const removedIndex = mesh.vertexIds!.indexOf(vertexId);
  if (removedIndex < 0) throw new Error('Vertex does not exist');
  const keptIndices = mesh.vertices.map((_vertex, index) => index).filter(index => index !== removedIndex);
  const remap = new Map(keptIndices.map((oldIndex, newIndex) => [oldIndex, newIndex]));
  const keptFaces: MeshFace[] = [], keptFaceIds: number[] = [];
  mesh.faces.forEach((face, index) => {
    if (face.includes(removedIndex)) return;
    keptFaces.push(face.map(vertexIndex => remap.get(vertexIndex)!)); keptFaceIds.push(mesh.faceIds![index]);
  });
  const edges = mesh.edges!.filter(edge => !edge.vertexIds.includes(vertexId));
  return finalize(keptIndices.map(index => mesh.vertices[index]), keptFaces, mesh,
    keptIndices.map(index => mesh.vertexIds![index]), keptFaceIds, edges);
}

export function updateVertexPosition(mesh: EditableMesh, vertexId: number, position: Vec3): EditableMesh {
  validateMesh(mesh); assertPosition(position);
  const index = mesh.vertexIds!.indexOf(vertexId);
  if (index < 0) throw new Error('Vertex does not exist');
  const vertices = mesh.vertices.map(vertex => [...vertex] as Vec3); vertices[index] = [...position] as Vec3;
  return finalize(vertices, mesh.faces, mesh, mesh.vertexIds, mesh.faceIds, mesh.edges);
}

export function removeOrphanedGeometry(mesh: EditableMesh): EditableMesh {
  validateMesh(mesh);
  const topology = buildTopology(mesh), used = new Set<number>();
  topology.edges.forEach(edge => edge.vertexIds.forEach(id => used.add(id)));
  const keep = mesh.vertexIds!.map((id, index) => ({ id, index })).filter(item => used.has(item.id));
  const remap = new Map(keep.map((item, index) => [item.index, index]));
  const faces: MeshFace[] = [], faceIds: number[] = [];
  mesh.faces.forEach((face, index) => { if (face.every(vertexIndex => remap.has(vertexIndex))) { faces.push(face.map(vertexIndex => remap.get(vertexIndex)!)); faceIds.push(mesh.faceIds![index]); } });
  const ids = new Set(keep.map(item => item.id));
  return finalize(keep.map(item => mesh.vertices[item.index]), faces, mesh, keep.map(item => item.id), faceIds,
    mesh.edges!.filter(edge => edge.vertexIds.every(id => ids.has(id))));
}

export function mergeVertices(mesh: EditableMesh, keepVertexId: number, mergeVertexId: number): EditableMesh {
  validateMesh(mesh);
  if (keepVertexId === mergeVertexId) throw new Error('Choose two different vertices to merge');
  const keepIndex = mesh.vertexIds!.indexOf(keepVertexId), mergeIndex = mesh.vertexIds!.indexOf(mergeVertexId);
  if (keepIndex < 0 || mergeIndex < 0) throw new Error('Vertex does not exist');
  const vertices = mesh.vertices.filter((_vertex, index) => index !== mergeIndex).map(vertex => [...vertex] as Vec3);
  const oldToNew = new Map<number, number>();
  let nextIndex = 0;
  mesh.vertices.forEach((_vertex, index) => { if (index === mergeIndex) oldToNew.set(index, oldToNew.get(keepIndex)!); else { oldToNew.set(index, nextIndex); nextIndex++; } });
  const faces: MeshFace[] = [], faceIds: number[] = [];
  mesh.faces.forEach((face, index) => {
    const mapped = face.map(vertexIndex => vertexIndex === mergeIndex ? oldToNew.get(keepIndex)! : oldToNew.get(vertexIndex)!);
    if (new Set(mapped).size >= 3) { faces.push(mapped); faceIds.push(mesh.faceIds![index]); }
  });
  const vertexIds = mesh.vertexIds!.filter(id => id !== mergeVertexId);
  const edges = mesh.edges!.filter(edge => !edge.vertexIds.includes(mergeVertexId)).map(edge => ({ ...edge, vertexIds: [...edge.vertexIds] as [number, number] }));
  return finalize(vertices, faces, mesh, vertexIds, faceIds, edges);
}

export function extrudeFace(mesh: EditableMesh, faceIndex: number, distance: number): EditableMesh {
  validateMesh(mesh);
  if (!Number.isFinite(distance) || Math.abs(distance) < EPSILON) throw new Error('Extrusion distance must be finite and non-zero');
  const sourceFace = mesh.faces[faceIndex];
  if (!sourceFace) throw new Error('Face does not exist');
  const normal = faceNormal(mesh, faceIndex);
  const vertices = mesh.vertices.map(vertex => [...vertex] as Vec3), vertexIds = [...mesh.vertexIds!];
  const nextIdMesh = rebuildTopology(mesh);
  const cap = sourceFace.map(index => { vertices.push(add(vertices[index], scale(normal, distance))); const id = allocateId(nextIdMesh); vertexIds.push(id); return vertices.length - 1; });
  const faces = mesh.faces.filter((_face, index) => index !== faceIndex).map(face => [...face]);
  const faceIds = mesh.faceIds!.filter((_id, index) => index !== faceIndex);
  for (let i = 0; i < sourceFace.length; i++) { const next = (i + 1) % sourceFace.length; faces.push([sourceFace[i], sourceFace[next], cap[next], cap[i]]); faceIds.push(allocateId(nextIdMesh)); }
  faces.push(cap); faceIds.push(allocateId(nextIdMesh));
  return finalize(vertices, faces, { ...mesh, nextId: nextIdMesh.nextId }, vertexIds, faceIds, mesh.edges);
}

export function insetFace(mesh: EditableMesh, faceIndex: number, amount: number): EditableMesh {
  validateMesh(mesh);
  if (!Number.isFinite(amount) || amount <= 0 || amount >= 1) throw new Error('Inset amount must be between 0 and 1');
  const sourceFace = mesh.faces[faceIndex];
  if (!sourceFace) throw new Error('Face does not exist');
  const center = scale(sourceFace.reduce<Vec3>((sum, index) => add(sum, mesh.vertices[index]), [0, 0, 0]), 1 / sourceFace.length);
  const vertices = mesh.vertices.map(vertex => [...vertex] as Vec3), vertexIds = [...mesh.vertexIds!], allocator = rebuildTopology(mesh);
  const inner = sourceFace.map(index => { vertices.push(add(mesh.vertices[index], scale(sub(center, mesh.vertices[index]), amount))); vertexIds.push(allocateId(allocator)); return vertices.length - 1; });
  const faces = mesh.faces.filter((_face, index) => index !== faceIndex).map(face => [...face]);
  const faceIds = mesh.faceIds!.filter((_id, index) => index !== faceIndex);
  for (let i = 0; i < sourceFace.length; i++) { const next = (i + 1) % sourceFace.length; faces.push([sourceFace[i], sourceFace[next], inner[next], inner[i]]); faceIds.push(allocateId(allocator)); }
  faces.push(inner); faceIds.push(allocateId(allocator));
  return finalize(vertices, faces, { ...mesh, nextId: allocator.nextId }, vertexIds, faceIds, mesh.edges);
}

/** Face bevel is intentionally a first-pass inset plus cap extrusion. */
export function bevelFace(mesh: EditableMesh, faceIndex: number, insetAmount = 0.12, extrudeDistance = 0.08): EditableMesh {
  const inset = insetFace(mesh, faceIndex, insetAmount);
  return extrudeFace(inset, inset.faces.length - 1, extrudeDistance);
}

/** Split every polygon into quads using shared edge midpoints and one face center. */
export function subdivideMesh(mesh: EditableMesh): EditableMesh {
  validateMesh(mesh);
  if (mesh.faces.length === 0) return rebuildTopology(mesh);
  const result = rebuildTopology(mesh), vertices = result.vertices.map(vertex => [...vertex] as Vec3), vertexIds = [...result.vertexIds!];
  const allocator = rebuildTopology(result), midpointByEdge = new Map<string, number>();
  for (const edge of result.edges!) {
    const a = result.vertexIds!.indexOf(edge.vertexIds[0]), b = result.vertexIds!.indexOf(edge.vertexIds[1]);
    midpointByEdge.set(edgeKey(a, b), vertices.length);
    vertices.push(scale(add(vertices[a], vertices[b]), 0.5)); vertexIds.push(allocateId(allocator));
  }
  const faces: MeshFace[] = [], faceIds: number[] = [];
  result.faces.forEach(face => {
    const center = scale(face.reduce<Vec3>((sum, index) => add(sum, result.vertices[index]), [0, 0, 0]), 1 / face.length);
    const centerIndex = vertices.length; vertices.push(center); vertexIds.push(allocateId(allocator));
    face.forEach((vertex, i) => {
      const next = face[(i + 1) % face.length];
      const midpoint = midpointByEdge.get(edgeKey(vertex, next));
      if (midpoint === undefined) throw new Error('Cannot subdivide: face edge is missing');
      faces.push([vertex, midpoint, centerIndex, midpointByEdge.get(edgeKey(face[(i + face.length - 1) % face.length], vertex))!]);
      faceIds.push(allocateId(allocator));
    });
  });
  return finalize(vertices, faces, { ...result, nextId: allocator.nextId }, vertexIds, faceIds, []);
}
