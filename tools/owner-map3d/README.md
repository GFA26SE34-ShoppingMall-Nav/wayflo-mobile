# Owner 3D canvas on mobile

Source: wayflo-frontend branch feat/map-3d-blocks-events,
commit 298942ade036f50de4d88d7c34ef4d9f169d3437.

BuildingView3D, Fixtures3D, PoiLabels, Label3D and Scene3D are copied
from this commit. Runtime imports use local files; desktop icons are
omitted because Flutter retains its existing controls. A children slot
connects native camera commands. No web login, tokens, API calls or CDN
are included in this canvas. Flutter sends published map geometry only.

Build from this directory: npm ci, then npm run build.
Commit assets/owner_map3d/scene.js and scene.js.LEGAL.txt with source.
Only rebuild this bundle when its source changes, not for every APK.

The WebView keeps room selection, floor selection and native route
panels; route geometry is rendered by the web RouteTrail. Maps without
valid elevations use the web's ascending 4-metre fallback.
Test on an Android device with current Android System WebView.
Desktop/web use the existing MapLibre renderer; a visible notice
identifies the fallback when WebGL fails on mobile.

Mobile camera controls use OwnerOrbitControls and TouchOrbitControls
from the same Three.js release as the renderer, instead of the copied
view's three-stdlib OrbitControls. This fixes a captured touch-zoom
failure that dereferenced a missing second pointer's x coordinate.
Stale document-level pointer moves are ignored; disposal clears all
pointer state when fitting/resetting the canvas or switching screens.
The camera/touch fix is isolated from the building data and routing APIs.

Run regression tests: node --test touch-controls.test.mjs.
The tests reproduce the legacy error, verify rotate/pinch/cancel,
check incomplete pointers, and verify listener cleanup on floor reset.

The original blue/white palette and lighting are restored by user preference.
An aspect-aware camera fit includes the selected floor's elevation.
POI labels are width-limited, collision-filtered and texture-cached across
camera/hover changes. Selected POIs use the WayFlo blue accent. The pixel
ratio is capped at 1.5; no shadows/postprocessing/GLB downloads are added.
Building geometry, native Flutter UI and route contracts are unchanged.
Test framing/labels and touch handling together:
node --test touch-controls.test.mjs scene-polish.test.mjs

Touch mapping: one finger rotates freely through 360 degrees. Two fingers
zoom and pan along the floor plane. The mobile view has no rotation-mode
toggle or left camera toolbar; floor selection and reset remain available.
A drag/pinch is not treated as an empty-canvas tap or POI click
on release, so the camera does not snap home after a gesture. Mobile
rooms have no desktop hover handlers, avoiding hover hit-testing during
camera moves. The bridge carries dragMode ('pan' or 'rotate').

Mobile overview uses a presentation-only floor spread: the smallest gap is
at least 10 metres, scales with the footprint, and is capped at 24 metres.
Backend elevations/route coordinates remain unchanged. Camera framing fills
more of the viewport while retaining safe margins. All-floor route overview
receives all backend legs; selecting a floor keeps only that floor's guidance.

Native route UI switches viewMode between 2d and 3d without another route
request or remounting WebView. The SVG 2d plan supports one-finger pan,
two-finger zoom/pan and unlimited twist rotation. Guidance rotates the outgoing
backend step toward screen-up using a shortest-arc animation. Manual gestures
pause following; the native reset/focus command resumes it. Labels counter-rotate
for readability. No compass heading or live-position sensor is inferred.
3d preserves
the exploded all-floor overview while advancing instructions. Exiting a route
returns to normal 3d exploration. Endpoint and routing data are shared.

3D guidance retains the chosen mode and selects the current step's floor.
NativeCamera eases the target and spherical heading over 420 ms by the shortest
arc; OrbitControls start pauses follow and native focus/reset resumes it.
Mobile uses the canvas context antialiasing at a DPR capped to 1.5. The extra
multisampled framebuffer is intentionally not mounted in the Flutter WebView:
on Android API 30 it duplicated the full-scene render and could congest the
SurfaceProducer. Desktop source keeps the optional NativeAntialias component
for future measured use; mobile does not pay its render-target cost.

Mobile 3D also combines two-finger twist with the existing dolly/pan gesture.
Twist changes azimuth only, normalizes the +/-180 degree seam per move, and
ignores collapsed finger spans. Manual gestures pause native route follow;
release cannot be interpreted as an empty-map/room tap that recenters the view.
The separate SVG 2D gesture implementation is unchanged.

Mobile routes use a steady, white-cased solid polyline, preserving backend leg
order (including revisits to a floor). Transfers directly join the backend
departure/arrival vertices at display elevations: schematic transfer segments,
not guessed stair ramps. Separate 2d legs are not joined across missing walks.

The mobile 3D scene also incorporates the interior cleanup, shop roofs and
glass storefronts, elevator shafts, escalators, and event kiosks from
wayflo-frontend `feat/backend-update-sync` at `5a795db`. Open
`preview.html` to inspect a sample with all three models and an event kiosk.
Flutter supplies visitor event metadata and opens the native event details.
The live feed supplies store IDs for placement but has no coordinates for
building-wide events.

The original model attributions are packaged beside the local model scripts.
To refresh them from the adjacent web checkout, run
`node pack-fixture-models.mjs` from this directory. The scripts carry
self-contained GLB files so the WebView can load them without file-origin
fetch access or remote requests. The elevator and escalator retain their
procedural shapes until their models load.
