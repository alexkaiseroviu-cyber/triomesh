import {
  type EditableMesh,
  type MeshFace,
  type Vec3,
  analyzeMesh,
  buildTopology,
  edgeKey,
  faceNormal,
  finalize,
  rebuildTopology,
  validateMesh,
  add,
  scale,
  allocateId,
} from './mesh-core.ts';

export type ElementMode = 'vertex' | 'edge' | 'face';
export type ElementSelection = { mode: ElementMode; ids: Set<number> };

export function createElementSelection(mode: ElementMode, ids: Iterable<number> = []): ElementSelection {
  return { mode, ids: new Set(ids) };
}

export function updateElementSelection(selection: ElementSelection, id: number, additive = false): ElementSelection {
  const ids = additive ? new Set(selection.ids) : new Set<number>();
  if (additive && ids.has(id)) ids.delete(id); else ids.add(id);
  return { mode: selection.mode, ids };
}

export function clearElementSelection(selection: ElementSelection): ElementSelection {
  return { mode: selection.mode, ids: new Set() };
}

export function switchElementMode(selection: ElementSelection, mode: ElementMode): ElementSelection {
  return { mode, ids: new Set() };
}

function indexForVertex(mesh: EditableMesh, id: number): number {
  const index = rebuildTopology(mesh).vertexIds!.indexOf(id);
  if (index < 0) throw new Error('Vertex does not exist');
  return index;
}
function edgeForId(mesh: EditableMesh, id: number) {
  const edge = rebuildTopology(mesh).edges!.find(item => item.id === id);
  if (!edge) throw new Error('Edge does not exist');
  return edge;
}

export function mergeVerticesWithinDistance(mesh: EditableMesh, distance: number, vertexIds?: Iterable<number>): EditableMesh {
  validateMesh(mesh);
  if (!Number.isFinite(distance) || distance < 0) throw new Error('Merge distance must be non-negative');
  let result = rebuildTopology(mesh);
  const allowed = vertexIds ? new Set(vertexIds) : new Set(result.vertexIds);
  let changed = true;
  while (changed) {
    changed = false;
    for (let a = 0; a < result.vertices.length && !changed; a++) for (let b = a + 1; b < result.vertices.length; b++) {
      if (!allowed.has(result.vertexIds![a]) || !allowed.has(result.vertexIds![b])) continue;
      const p = result.vertices[a], q = result.vertices[b];
      if (Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]) <= distance) {
        const keep = result.vertexIds![a], remove = result.vertexIds![b];
        const { mergeVertices } = requireMerge();
        result = mergeVertices(result, keep, remove); changed = true; break;
      }
    }
  }
  return result;
}

// Avoid a circular public export dependency while keeping this module usable from Expo's ESM bundler.
function requireMerge(): { mergeVertices: (mesh: EditableMesh, keep: number, remove: number) => EditableMesh } {
  return { mergeVertices: (mesh, keep, remove) => {
    const source = rebuildTopology(mesh), keepIndex = source.vertexIds!.indexOf(keep), removeIndex = source.vertexIds!.indexOf(remove);
    if (keepIndex < 0 || removeIndex < 0 || keep === remove) throw new Error('Vertices do not exist');
    const vertices = source.vertices.filter((_v, i) => i !== removeIndex).map(v => [...v] as Vec3);
    const map = (i: number) => i === removeIndex ? (keepIndex < removeIndex ? keepIndex : keepIndex - 1) : i < removeIndex ? i : i - 1;
    const faces: MeshFace[] = []; const faceIds: number[] = [];
    source.faces.forEach((face, i) => { const mapped = face.map(index => index === removeIndex ? (keepIndex < removeIndex ? keepIndex : keepIndex - 1) : map(index)); if (new Set(mapped).size >= 3) { faces.push(mapped); faceIds.push(source.faceIds![i]); } });
    const edges = source.edges!.flatMap(edge => { const a = edge.vertexIds[0] === remove ? keep : edge.vertexIds[0]; const b = edge.vertexIds[1] === remove ? keep : edge.vertexIds[1]; return a === b ? [] : [{ ...edge, vertexIds: [a, b] as [number, number] }]; });
    return finalize(vertices, faces, source, source.vertexIds!.filter(id => id !== remove), faceIds, edges);
  } };
}

export function splitEdge(mesh: EditableMesh, edgeId: number, ratio = 0.5): EditableMesh {
  validateMesh(mesh); if (!Number.isFinite(ratio) || ratio <= 0 || ratio >= 1) throw new Error('Split ratio must be between 0 and 1');
  const source = rebuildTopology(mesh), edge = edgeForId(source, edgeId), a = source.vertexIds!.indexOf(edge.vertexIds[0]), b = source.vertexIds!.indexOf(edge.vertexIds[1]);
  const vertices = source.vertices.map(v => [...v] as Vec3); vertices.push([source.vertices[a][0] * (1 - ratio) + source.vertices[b][0] * ratio, source.vertices[a][1] * (1 - ratio) + source.vertices[b][1] * ratio, source.vertices[a][2] * (1 - ratio) + source.vertices[b][2] * ratio]);
  const vertexIds = [...source.vertexIds!, allocateId(source)];
  const faces = source.faces.map(face => { const out: number[] = []; for (let i = 0; i < face.length; i++) { const next = (i + 1) % face.length; out.push(face[i]); if (edgeKey(face[i], face[next]) === edgeKey(a, b)) out.push(vertices.length - 1); } return out; });
  return finalize(vertices, faces, source, vertexIds, source.faceIds, source.edges);
}

export function dissolveEdge(mesh: EditableMesh, edgeId: number): EditableMesh {
  validateMesh(mesh); const source = rebuildTopology(mesh), edge = edgeForId(source, edgeId);
  if (edge.faceIds.length !== 2) throw new Error('Only manifold interior edges can be dissolved');
  const a = source.vertexIds!.indexOf(edge.vertexIds[0]), b = source.vertexIds!.indexOf(edge.vertexIds[1]);
  const fi = edge.faceIds.map(id => source.faceIds!.indexOf(id));
  const first = source.faces[fi[0]], second = source.faces[fi[1]];
  const walk = (face: MeshFace, from: number, to: number) => { const start = face.indexOf(from), out: number[] = []; for (let i = 0; i < face.length; i++) { const v = face[(start + i) % face.length]; if (v !== from && v !== to) out.push(v); } return out; };
  const merged = [...walk(first, a, b), ...walk(second, b, a)];
  if (new Set(merged).size < 3) throw new Error('Dissolve would create a degenerate face');
  const faces = source.faces.filter((_f, i) => !fi.includes(i)); faces.push(merged);
  const ids = source.faceIds!.filter((_id, i) => !fi.includes(i)); ids.push(allocateId(source));
  return finalize(source.vertices, faces, source, source.vertexIds, ids, source.edges);
}

export function splitVertex(mesh: EditableMesh, vertexId: number, faceIds: Iterable<number>): EditableMesh {
  validateMesh(mesh); const source = rebuildTopology(mesh), index = indexForVertex(source, vertexId), selected = new Set(faceIds);
  const vertices = source.vertices.map(v => [...v] as Vec3); vertices.push([...source.vertices[index]] as Vec3);
  const newIndex = vertices.length - 1, newId = allocateId(source), faces = source.faces.map((face, i) => selected.has(source.faceIds![i]) ? face.map(v => v === index ? newIndex : v) : [...face]);
  return finalize(vertices, faces, source, [...source.vertexIds!, newId], source.faceIds, source.edges);
}

export function recalculateNormals(mesh: EditableMesh): Vec3[] { validateMesh(mesh); return mesh.faces.map((_face, i) => faceNormal(mesh, i)); }

export function triangulateConcaveMesh(mesh: EditableMesh): number[] {
  validateMesh(mesh); const output: number[] = [];
  mesh.faces.forEach(face => {
    const normal = faceNormal(mesh, mesh.faces.indexOf(face)); const axis = Math.abs(normal[0]) > Math.abs(normal[2]) ? 0 : 2;
    const points = face.map(index => ({ index, x: mesh.vertices[index][axis === 0 ? 1 : 0], y: mesh.vertices[index][axis === 0 ? 2 : 2] }));
    const area = points.reduce((sum, p, i) => { const q = points[(i + 1) % points.length]; return sum + p.x * q.y - q.x * p.y; }, 0); const ccw = area > 0;
    const inside = (p: typeof points[number], a: typeof points[number], b: typeof points[number], c: typeof points[number]) => { const s = (a.x - c.x) * (p.y - c.y) - (a.y - c.y) * (p.x - c.x); const t = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x); const u = (c.x - b.x) * (p.y - b.y) - (c.y - b.y) * (p.x - b.x); return (s >= -1e-8 && t >= -1e-8 && u >= -1e-8) || (s <= 1e-8 && t <= 1e-8 && u <= 1e-8); };
    const remaining = [...points]; while (remaining.length > 3) { let clipped = false; for (let i = 0; i < remaining.length; i++) { const a = remaining[(i + remaining.length - 1) % remaining.length], b = remaining[i], c = remaining[(i + 1) % remaining.length]; const turn = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x); if ((ccw && turn <= 0) || (!ccw && turn >= 0)) continue; if (remaining.some((p, j) => j !== i && j !== (i + 1) % remaining.length && j !== (i + remaining.length - 1) % remaining.length && inside(p, a, b, c))) continue; output.push(a.index, b.index, c.index); remaining.splice(i, 1); clipped = true; break; } if (!clipped) throw new Error('Cannot triangulate polygon: invalid or self-intersecting face'); } output.push(remaining[0].index, remaining[1].index, remaining[2].index);
  }); return output;
}

export function edgeSelectionTopology(mesh: EditableMesh, selection: ElementSelection) { if (selection.mode !== 'edge') throw new Error('Selection is not in edge mode'); return buildTopology(mesh).edges.filter(edge => selection.ids.has(edge.id)); }
export function selectedFaceNormals(mesh: EditableMesh, selection: ElementSelection) { if (selection.mode !== 'face') throw new Error('Selection is not in face mode'); const source = rebuildTopology(mesh); return source.faces.flatMap((_, i) => selection.ids.has(source.faceIds![i]) ? [faceNormal(source, i)] : []); }
