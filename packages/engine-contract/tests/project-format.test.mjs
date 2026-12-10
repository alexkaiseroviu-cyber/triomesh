import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
const schemaUrl = new URL("../project-format.schema.json", import.meta.url);
test("schema declares the versioned TRIOMESH project envelope", async () => {
 const schema=JSON.parse(await readFile(schemaUrl,"utf8"));
 assert.equal(schema.$schema,"https://json-schema.org/draft/2020-12/schema");
 assert.equal(schema.properties.format.const,"triomesh-project");
 assert.equal(schema.properties.version.const,1);
 assert.deepEqual(schema.required,["format","version","scene"]);
});
test("schema requires scene objects with stable identities", async () => {
 const schema=JSON.parse(await readFile(schemaUrl,"utf8")); const scene=schema.properties.scene;
 assert.ok(scene.required.includes("objects")); assert.equal(scene.properties.objects.type,"array");
 assert.ok(scene.properties.objects.items.required.includes("id"));
 assert.equal(scene.properties.objects.items.properties.id.type,"string");
});
