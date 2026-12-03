import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";

const source = resolve(process.argv[2] ?? "../../../wayflo-frontend/public/models");
const target = fileURLToPath(new URL("../../assets/owner_map3d/models/", import.meta.url));
mkdirSync(target, { recursive: true });

const names = process.argv.slice(3);
for (const name of names.length ? names : ["elevator", "escalator", "glass-doors", "atm"]) {
  const folder = resolve(source, name);
  const model = JSON.parse(readFileSync(resolve(folder, "scene.gltf"), "utf8"));
  const [buffer] = model.buffers;
  if (model.buffers.length !== 1 || !buffer.uri) throw new Error(`Unexpected buffers in ${name}`);
  const binary = [readFileSync(resolve(folder, buffer.uri))];
  let byteLength = binary[0].length;
  for (const image of model.images ?? []) {
    if (!image.uri) continue;
    const bytes = readFileSync(resolve(folder, image.uri));
    const padding = (4 - byteLength % 4) % 4;
    binary.push(Buffer.alloc(padding), bytes);
    image.bufferView = model.bufferViews.length;
    image.mimeType = image.uri.endsWith(".png") ? "image/png" : "image/jpeg";
    model.bufferViews.push({ buffer: 0, byteOffset: byteLength + padding, byteLength: bytes.length });
    delete image.uri;
    byteLength += padding + bytes.length;
  }
  model.buffers = [{ byteLength }];
  const json = Buffer.from(JSON.stringify(model));
  const paddedJson = Buffer.concat([json, Buffer.alloc((4 - json.length % 4) % 4, 0x20)]);
  const paddedBin = Buffer.concat([...binary, Buffer.alloc((4 - byteLength % 4) % 4)]);
  const header = Buffer.alloc(20);
  header.write("glTF");
  header.writeUInt32LE(2, 4);
  header.writeUInt32LE(28 + paddedJson.length + paddedBin.length, 8);
  header.writeUInt32LE(paddedJson.length, 12);
  header.write("JSON", 16);
  const binHeader = Buffer.alloc(8);
  binHeader.writeUInt32LE(paddedBin.length);
  binHeader.write("BIN", 4);
  const encoded = Buffer.concat([header, paddedJson, binHeader, paddedBin]).toString("base64");
  writeFileSync(resolve(target, `${name}.js`), `(window.WayFloFixtureBytes ??= {})["${name}"] = "${encoded}";\n`);
  copyFileSync(resolve(folder, "license.txt"), resolve(target, `${name}.LICENSE.txt`));
}
