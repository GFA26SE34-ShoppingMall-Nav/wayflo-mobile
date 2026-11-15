"use client";

import { ContactShadows, Environment, Lightformer } from "@react-three/drei";
import { useFrame, useThree } from "@react-three/fiber";
import { useEffect, useLayoutEffect, useRef, useState } from "react";
import * as THREE from "three";

// Hiển thị nâng cao của cảnh 3D cả toà (ánh sáng môi trường, bóng đổ, ambient occlusion). Ưu tiên hiệu năng:
// - Môi trường ánh sáng và bóng dưới chân toà chỉ vẽ MỘT lần; bóng đổ của tường tính một lần rồi giữ (cảnh đứng yên,
//   chỉ camera di chuyển), tính lại khi `shadowKey` đổi (đổi tầng, giãn tầng, chọn phòng).
// - Không dùng hậu kỳ (ambient occlusion…): lớp hậu kỳ làm cảnh tối hơn so với lúc thao tác, gây chớp sáng / tối. Chiều sâu
//   đến từ bóng đổ, ánh sáng môi trường và bóng dưới chân toà; khử răng cưa bằng MSAA có sẵn của canvas.
// - Cảnh chỉ vẽ khi có thao tác (frameloop="demand"), nên đứng yên thì không tốn gì thêm.

export type SceneQuality = "high" | "low";

/** Cường độ của ánh sáng môi trường và đèn chính. Cảnh không ánh xạ tông màu (giữ đúng màu danh mục), nên tổng ánh sáng
 *  phải vừa đủ, nếu không sàn sáng bị cháy trắng. Đèn nền của BuildingView3D giảm tương ứng khi bật hiệu ứng. */
const ENV_INTENSITY = 0.55;
const KEY_INTENSITY = 1.25;
/** Tự tắt hiệu ứng khi đang xoay / phóng to mà trung vị thời gian một khung hình vượt mức này (ms) qua đủ số khung. */
const SLOW_FRAME_MS = 45;
const SAMPLE_FRAMES = 40;

/** Khung bao của toà nhà trong toạ độ cảnh (mét, y hướng lên). */
export type SceneBounds = { cx: number; cz: number; reach: number; bottomY: number; topY: number };

/** Ánh sáng chính, có bóng đổ; bóng tính lại chỉ khi `shadowKey` đổi. */
function KeyLight({ bounds, shadowKey, shadows }: { bounds: SceneBounds; shadowKey: string; shadows: boolean }) {
  const light = useRef<THREE.DirectionalLight>(null);
  const get = useThree((state) => state.get);
  const { cx, cz, reach, topY } = bounds;

  useLayoutEffect(() => {
    const current = light.current;
    if (!current) return;
    current.target.position.set(cx, 0, cz);
    current.target.updateMatrixWorld();
    // Khung chiếu bóng ôm vừa toà nhà: càng sát thì mỗi điểm ảnh của bản đồ bóng càng nhỏ (bóng nét hơn).
    const camera = current.shadow.camera;
    const half = reach * 0.75;
    camera.left = -half;
    camera.right = half;
    camera.top = half;
    camera.bottom = -half;
    camera.near = 0.5;
    camera.far = reach * 4 + topY;
    camera.updateProjectionMatrix();
  }, [cx, cz, reach, topY]);

  useEffect(() => {
    if (!shadows) return;
    // Cảnh đứng yên: không tính lại bóng mỗi khung hình, chỉ tính một lần khi nội dung đổi.
    const { gl, invalidate } = get();
    gl.shadowMap.autoUpdate = false;
    gl.shadowMap.needsUpdate = true;
    invalidate();
  }, [get, shadowKey, cx, cz, reach, shadows]);

  return (
    <directionalLight
      ref={light}
      position={[cx + reach * 0.9, topY + reach * 1.5, cz + reach * 0.55]}
      intensity={KEY_INTENSITY}
      castShadow={shadows}
      shadow-mapSize={[2048, 2048]}
      shadow-bias={-0.0004}
      shadow-normalBias={0.04}
      shadow-radius={4}
    />
  );
}

/** Ánh sáng môi trường dựng tại chỗ (không tải ảnh HDR từ mạng, kiosk chạy không cần internet): các tấm đèn trần như trong
 *  trung tâm thương mại, cộng ánh trời xanh nhạt từ một phía. Chỉ vẽ một lần. */
function MallLighting() {
  return (
    <Environment frames={1} resolution={128} environmentIntensity={ENV_INTENSITY}>
      <color attach="background" args={["#5d6878"]} />
      {[-6, -2, 2, 6].map((x) =>
        [-4, 0, 4].map((z) => <Lightformer key={`${x}${z}`} form="rect" intensity={1.2} position={[x, 8, z]} rotation-x={Math.PI / 2} scale={[2.6, 1.2, 1]} />),
      )}
      <Lightformer form="rect" intensity={0.8} color="#dbeafe" position={[0, 3, -12]} scale={[24, 6, 1]} />
    </Environment>
  );
}

type Controls = THREE.EventDispatcher<{ start: object; end: object }> & object;

/** true trong lúc người xem đang kéo xoay / phóng to camera (sự kiện start / end của OrbitControls). */
function useCameraMoving(enabled = true) {
  const controls = useThree((state) => state.controls) as Controls | null;
  const [moving, setMoving] = useState(false);
  useEffect(() => {
    if (!controls || !enabled) return;
    const start = () => setMoving(true);
    const end = () => setMoving(false);
    controls.addEventListener("start", start);
    controls.addEventListener("end", end);
    return () => {
      controls.removeEventListener("start", start);
      controls.removeEventListener("end", end);
    };
  }, [controls, enabled]);
  return moving;
}

/** Đo thời gian khung hình CHỈ trong lúc người xem đang xoay / phóng to (cảnh vẽ theo thao tác nên lúc đứng yên không có
 *  khung hình nào; bộ đo đếm khung hình liên tục sẽ hiểu nhầm là máy chậm). Chậm kéo dài thì báo `onSlow` một lần. */
function InteractionMonitor({ moving, onSlow }: { moving: boolean; onSlow: () => void }) {
  const samples = useRef<number[]>([]);
  const reported = useRef(false);
  useEffect(() => {
    if (!moving) samples.current = [];
  }, [moving]);
  useFrame((_, delta) => {
    if (!moving || reported.current) return;
    samples.current.push(delta * 1000);
    if (samples.current.length < SAMPLE_FRAMES) return;
    const sorted = [...samples.current].sort((a, b) => a - b);
    samples.current = [];
    if (sorted[Math.floor(sorted.length / 2)] > SLOW_FRAME_MS) {
      reported.current = true;
      onSlow();
    }
  });
  return null;
}

export default function SceneEffects({ quality, bounds, shadowKey, background, onSlow, shadows = true }: { quality: SceneQuality; bounds: SceneBounds; shadowKey: string; background?: string; onSlow?: () => void; shadows?: boolean }) {
  const moving = useCameraMoving(shadows || Boolean(onSlow));
  const invalidate = useThree((state) => state.invalidate);
  // Thả tay: vẽ lại một khung để hậu kỳ (AO, SMAA) hiện lên ngay.
  useEffect(() => {
    if (!moving) invalidate();
  }, [moving, invalidate]);
  if (quality === "low") return null;
  const { cx, cz, reach, bottomY, topY } = bounds;
  return (
    <>
      <MallLighting />
      {onSlow && <InteractionMonitor moving={moving} onSlow={onSlow} />}
      <KeyLight bounds={bounds} shadowKey={shadowKey} shadows={shadows} />
      {/* Bóng mềm dưới chân toà, vẽ một lần. */}
      {shadows && <ContactShadows frames={1} position={[cx, bottomY - 0.05, cz]} scale={reach * 2.6} far={Math.max(topY - bottomY, 6)} blur={2.6} opacity={0.32} resolution={512} color="#1e293b" />}
      {/* Sương rất nhẹ theo khoảng cách: phần xa nhạt đi, chồng tầng dễ đọc chiều sâu. Chỉ khi có nền màu (khung quản trị). */}
      {background && <fog attach="fog" args={[background, reach * 1.6, reach * 5]} />}
    </>
  );
}

