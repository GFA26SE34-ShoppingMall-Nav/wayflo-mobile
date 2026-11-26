import { useEffect, useState } from "react";
import { GLTFLoader, type GLTF } from "three/examples/jsm/loaders/GLTFLoader.js";

type ModelName = "elevator" | "escalator" | "glass-doors" | "atm";
const sceneUrl = (document.currentScript as HTMLScriptElement | null)?.src ?? document.baseURI;
const bytes = window as Window & { WayFloFixtureBytes?: Partial<Record<ModelName, string>> };
const models = new Map<ModelName, Promise<GLTF | null>>();

function loadModel(name: ModelName) {
  const existing = models.get(name);
  if (existing) return existing;
  // Local script loading works in both file-based WebViews. GLB parsing does
  // not need to grant file-origin fetch access to the canvas.
  const pending = new Promise<GLTF | null>((resolve) => {
    const script = document.createElement("script");
    const file = name === "glass-doors" ? "glass-doors-mobile" : name;
    script.src = new URL(`models/${file}.js`, sceneUrl).href;
    script.onerror = () => { console.warn(`WayFlo fixture ${name}: local asset could not load`); script.remove(); resolve(null); };
    script.onload = () => {
      const encoded = bytes.WayFloFixtureBytes?.[name];
      if (bytes.WayFloFixtureBytes) delete bytes.WayFloFixtureBytes[name];
      script.remove();
      if (!encoded) { console.warn(`WayFlo fixture ${name}: packed model is missing`); resolve(null); return; }
      try {
        const binary = atob(encoded);
        const buffer = new Uint8Array(binary.length);
        for (let index = 0; index < binary.length; index++) buffer[index] = binary.charCodeAt(index);
        new GLTFLoader().parseAsync(buffer.buffer, "").then((model) => {
          console.info(`WayFlo fixture ${name}: loaded`);
          resolve(model);
        }, () => { console.warn(`WayFlo fixture ${name}: GLB parsing failed`); resolve(null); });
      } catch {
        console.warn(`WayFlo fixture ${name}: packed model could not decode`);
        resolve(null);
      }
    };
    document.head.append(script);
  });
  models.set(name, pending);
  return pending;
}

export function useFixtureModel(name: ModelName, enabled: boolean) {
  const [model, setModel] = useState<GLTF | null>(null);
  useEffect(() => {
    if (!enabled) return;
    let active = true;
    loadModel(name).then((result) => { if (active) setModel(result); });
    return () => { active = false; };
  }, [name, enabled]);
  return enabled ? model : null;
}
