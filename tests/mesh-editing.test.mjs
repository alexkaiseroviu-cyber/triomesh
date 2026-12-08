import test from 'node:test';
import assert from 'node:assert/strict';
import { createCubeMesh, createPlaneMesh, validateMesh } from '../src/engine/mesh-core.ts';
import {
  createElementSelection,
  updateElementSelection,
  switchElementMode,
  clearElementSelection,
  mergeVerticesWithinDistance,
  splitEdge,
  dissolveEdge,
  splitVertex,
  triangulateConcaveMesh,
  recalculateNormals,
} from '../src/engine/mesh-editing.ts';

test('element selection supports replace, additive toggle, clear, and mode switching', () => {
  let selection = createElementSelection('vertex');
  selection = updateElementSelection(selection, 1);
  selection = updateElementSelection(selection, 2, true);
  assert.deepEqual([...selection.ids], [1, 2]);
  selection = updateElementSelection(selection, 1, true);
  assert.deepEqual([...selection.ids], [2]);
  selection = switchElementMode(selection, 'edge');
  assert.equal(selection.mode, 'edge');
  assert.equal(selection.ids.size, 0);
  assert.equal(clearElementSelection(selection).ids.size, 0);
});

test('edge split preserves faces and produces valid topology', () => {
  const mesh = createCubeMesh();
  const result = splitEdge(mesh, mesh.edges[0].id);
  validateMesh(result);
  assert.equal(result.vertices.length, 9);
  assert.equal(result.faces.length, 6);
  assert.equal(result.edges.length, 13);
  assert.equal(result.edges.some(edge => edge.id === mesh.edges[0].id), false);
});

test('interior edge dissolve merges exactly two adjacent faces', () => {
  const mesh = createCubeMesh();
  const edge = mesh.edges.find(item => item.faceIds.length === 2);
  assert.ok(edge);
  const result = dissolveEdge(mesh, edge.id);
  validateMesh(result);
  assert.equal(result.faces.length, 5);
  assert.equal(result.edges.length, 11);
  assert.equal(result.edges.some(item => item.id === edge.id), false);
});

test('vertex merge uses configurable distance without mutating input', () => {
  const mesh = createPlaneMesh();
  const original = JSON.stringify(mesh);
  const source = { vertices: [...mesh.vertices, [mesh.vertices[0][0] + 0.01, mesh.vertices[0][1], mesh.vertices[0][2]]], faces: mesh.faces.map(face => [...face]) };
  const result = mergeVerticesWithinDistance(source, 0.02);
  validateMesh(result);
  assert.equal(result.vertices.length, 4);
  assert.equal(JSON.stringify(mesh), original);
});

test('vertex split duplicates only selected face references', () => {
  const mesh = createCubeMesh();
  const result = splitVertex(mesh, mesh.vertexIds[0], [mesh.faceIds[0]]);
  validateMesh(result);
  assert.equal(result.vertices.length, 9);
  assert.equal(result.faces.length, 6);
  assert.equal(result.edges.length, 14);
});

test('concave polygons triangulate into n-2 triangles', () => {
  const mesh = {
    vertices: [[0, 0, 0], [2, 0, 0], [2, 0, 2], [1, 0, 1], [0, 0, 2]],
    faces: [[0, 1, 2, 3, 4]],
  };
  const triangles = triangulateConcaveMesh(mesh);
  assert.equal(triangles.length, 9);
});

test('normal recalculation returns unit normals', () => {
  recalculateNormals(createCubeMesh()).forEach(normal => {
    assert.ok(Math.abs(Math.hypot(...normal) - 1) < 1e-8);
  });
});
