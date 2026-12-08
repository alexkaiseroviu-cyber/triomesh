import test from 'node:test';
import assert from 'node:assert/strict';
import { createCubeMesh, extrudeFace, faceNormal, insetFace, bevelFace, triangulateMesh, validateMesh } from '../src/engine/mesh-core.ts';

test('cube has a valid closed six-face topology', () => {
  const cube = createCubeMesh();
  validateMesh(cube);
  assert.equal(cube.vertices.length, 8);
  assert.equal(cube.faces.length, 6);
  assert.equal(triangulateMesh(cube).length, 36);
});

test('face normal is unit length and points outward', () => {
  const cube = createCubeMesh();
  const normal = faceNormal(cube, 1);
  assert.ok(Math.abs(Math.hypot(...normal) - 1) < 1e-8);
  assert.ok(normal[2] > 0.99);
});

test('extrude creates a cap and one side face per boundary edge', () => {
  const result = extrudeFace(createCubeMesh(), 1, 0.75);
  validateMesh(result);
  assert.equal(result.vertices.length, 12);
  assert.equal(result.faces.length, 10);
  assert.equal(result.faces.at(-1)?.length, 4);
});

test('inset creates an inner face and a continuous boundary ring', () => {
  const result = insetFace(createCubeMesh(), 1, 0.2);
  validateMesh(result);
  assert.equal(result.vertices.length, 12);
  assert.equal(result.faces.length, 10);
  assert.equal(result.faces.at(-1)?.length, 4);
});

test('invalid operations fail without mutating source geometry', () => {
  const cube = createCubeMesh();
  assert.throws(() => extrudeFace(cube, 99, 1));
  assert.throws(() => insetFace(cube, 0, 1));
  assert.equal(cube.vertices.length, 8);
  assert.equal(cube.faces.length, 6);
});

test('bevelFace produces a valid denser mesh', () => {
  const result = bevelFace(createCubeMesh(), 0, 0.15, 0.1);
  validateMesh(result);
  assert.ok(result.vertices.length > 8);
  assert.ok(result.faces.length > 6);
});
