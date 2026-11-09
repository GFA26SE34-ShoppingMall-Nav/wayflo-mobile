import { brandAssetKey } from "./brand-assets.mjs";
import adidas from "../../assets/images/brands/adidas.png";
import apple from "../../assets/images/brands/apple.png";
import coach from "../../assets/images/brands/coach.png";
import hm from "../../assets/images/brands/hm.png";
import levis from "../../assets/images/brands/levis.png";
import massimodutti from "../../assets/images/brands/massimodutti.png";
import nike from "../../assets/images/brands/nike.png";
import northface from "../../assets/images/brands/northface.png";
import pullbear from "../../assets/images/brands/pullbear.png";
import sephora from "../../assets/images/brands/sephora.png";
import uniqlo from "../../assets/images/brands/uniqlo.png";
import zara from "../../assets/images/brands/zara.png";

const textures: Record<string, string> = { adidas, apple, coach, hm, levis, massimodutti, nike, northface, pullbear, sephora, uniqlo, zara };

export function brandTexture(name?: string) {
  const key = brandAssetKey(name);
  return key ? textures[key] : null;
}
