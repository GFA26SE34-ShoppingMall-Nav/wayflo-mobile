import { useEffect, useMemo } from "react";
import { useThree } from "@react-three/fiber";
import { Color, Vector2 } from "three";
import { createRouteTrail, routeStrokeGeometry } from "./route-reveal.mjs";

export type RouteTrailData = NonNullable<ReturnType<typeof createRouteTrail>>;

const vertex = `
  uniform float width;
  uniform float viewportHeight;
  varying float distanceAlongRoute;
  void main() {
    // The unit tube's normal points from the centerline to the surface.
    vec4 center = modelViewMatrix * vec4(position - normal, 1.0);
    float depth = projectionMatrix[2][3] == -1.0 ? max(-center.z, 0.01) : 1.0;
    float radius = width * depth / (viewportHeight * projectionMatrix[1][1]);
    center.xyz += normalize(normalMatrix * normal) * radius;
    gl_Position = projectionMatrix * center;
    distanceAlongRoute = uv.x;
  }
`;

const fragment = `
  uniform vec3 color;
  uniform float opacity;
  uniform vec2 progress;
  varying float distanceAlongRoute;
  void main() {
    if (progress.x <= 0.0 || distanceAlongRoute > progress.x) discard;
    gl_FragColor = vec4(color, opacity);
    #include <colorspace_fragment>
  }
`;

const complete = new Vector2(1, 0);
const noRaycast = () => null;

export function RouteStroke({ trail, color, width, depthTest, order, outline, animation }: {
  trail: RouteTrailData;
  color: string;
  width: number;
  depthTest: boolean;
  order: number;
  outline?: number;
  animation?: { progress: Vector2; baseColor?: string; baseWidth?: number };
}) {
  const height = useThree(state => state.size.height);
  const geometry = useMemo(() => routeStrokeGeometry(trail), [trail]);
  useEffect(() => () => geometry.dispose(), [geometry]);

  const uniforms = useMemo(() => {
    const layer = (shade: string, lineWidth: number, opacity: number, progress = complete) => ({
      color: { value: new Color(shade) }, width: { value: lineWidth }, opacity: { value: opacity },
      viewportHeight: { value: Math.max(height, 1) }, progress: { value: progress },
    });
    return {
      route: layer(color, width, 1, animation?.progress),
      base: animation?.baseColor ? layer(animation.baseColor, animation.baseWidth ?? width, 0.45)
        : outline ? layer("#ffffff", outline, 1) : null,
    };
  }, [height, color, width, outline, animation]);

  return <>
    {uniforms.base && <mesh geometry={geometry} frustumCulled={false} raycast={noRaycast} renderOrder={order - 1}>
      <shaderMaterial uniforms={uniforms.base} vertexShader={vertex} fragmentShader={fragment}
        depthTest={depthTest && !animation?.baseColor} depthWrite={false} transparent />
    </mesh>}
    <mesh geometry={geometry} frustumCulled={false} raycast={noRaycast} renderOrder={order}>
      <shaderMaterial uniforms={uniforms.route} vertexShader={vertex} fragmentShader={fragment}
        depthTest={depthTest} depthWrite={false} transparent />
    </mesh>
  </>;
}
