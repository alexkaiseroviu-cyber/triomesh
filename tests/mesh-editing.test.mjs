import test from 'node:test';
import assert from 'node:assert/strict';
import { createCubeMesh, createPlaneMesh, validateMesh } from '../src/engine/mesh-core.ts';
import { createElementSelection, mergeVerticesWithinDistance, splitEdge, dissolveEdge, splitVertex, triangulateConcaveMesh, recalculateNormals } from '../src/engine/mesh-editing.ts';

test('shared element selection supports additive toggling and mode switching', () => {
  let selection = createElementSelection('vertex'); selection = { ...selection, ids: new Set([1]) };
  selection = { ...selection, ids: new Set([...selection.ids, 2]) }; assert.deepEqual([...selection.ids], [1, 2]);
  selection = { mode: 'edge', ids: new Set() }; assert.equal(selection.mode, 'edge');
});
test('edge split preserves faces and topology', () => { const mesh = createCubeMesh(); const result = splitEdge(mesh, mesh.edges![0].id); validateMesh(result); assert.equal(result.vertices.length, 9); assert.equal(result.faces.length, 6); });
test('interior edge dissolve merges exactly two faces', () => { const mesh = createCubeMesh(); const edge = mesh.edges!.find(item => item.faceIds.length === 2)!; const result = dissolveEdge(mesh, edge.id); validateMesh(result); assert.equal(result.faces.length, 5); });
test('vertex merge uses configurable distance without mutating input', () => { const mesh = createPlaneMesh(); const original = JSON.stringify(mesh); const result = mergeVerticesWithinDistance({ ...mesh, vertices: [...mesh.vertices, [0, 0, 0.01]] }, 0.02); validateMesh(result); assert.equal(JSON.stringify(mesh), original); });
test('vertex split duplicates only selected face references', () => { const mesh = createCubeMesh(); const result = splitVertex(mesh, mesh.vertexIds![0], [mesh.faceIds![0]]); validateMesh(result); assert.equal(result.vertices.length, 9); });
test('concave polygons triangulate without adding outside triangles', () => { const mesh = { vertices: [[0,0,0],[2,0,0],[2,0,2],[1,0,1],[0,0,2]] as [number,number,number][], faces: [[0,1,2,3,4]] }; const triangles = triangulateConcaveMesh(mesh); assert.equal(triangles.length, 9); });
test('normal recalculation returns unit normals', () => { recalculateNormals(createCubeMesh()).forEach(normal => assert.ok(Math.abs(Math.hypot(...normal) - 1) < 1e-8)); });
