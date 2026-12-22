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

Mobile 3D floor presentation: the all-floor overview shows no floor badges and no
floating POI/event labels. Selecting a floor shows that floor's logo-and-name
POI labels and frames that floor alone. The multi-floor route overview still
shows the route floors and any intervening floor needed for context.
Label collision handling remains enabled, without
switching to a logo-only style at distant zoom. Run `node --test
floor-presentation.test.mjs scene-polish.test.mjs` for the floor/label policy.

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

The web's blue/white palette, materials and lighting are shared with mobile.
An aspect-aware camera fit includes the selected floor's elevation.
POI labels are width-limited, collision-filtered and texture-cached across
camera/hover changes. Selected POIs use the WayFlo blue accent. The pixel
ratio is fixed at 1.25 on mobile with a lightweight FXAA output filter. The local reflection environment and baked
wall AO are retained; mobile does not allocate GPU shadow maps or contact
shadow passes. Desktop keeps its 1–1.75 range and high/low quality controls.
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

Mobile overview uses the web's presentation-only floor spread of 2.2.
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
Mobile does not enable context MSAA or the old multisampled NativeAntialias
component. `NativeFxaa` owns the positive-priority render callback: it renders
the building once into a non-multisampled target and applies one full-screen
filter. It does not add a second default building render. The target uses an
opaque map background, then the final shader converts linear output to sRGB.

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

Transport models load independently of `chrome`: hiding desktop controls on
mobile must not disable the web elevator/escalator assets. Elevator animation
uses the web overview conditions (no isolated floor, tour, or active route).
The same rule applies to storefront doors, signs, wall/glass edges,
ceiling lights, canopies and baked wall AO. `chrome` controls web overlays and
pointer hover only; it must not select a different building appearance.

The deployed web screenshots are the visual reference when they differ from
the adjacent frontend checkout. Do not mount procedural `Decor3D` lobby
benches in the mobile Owner renderer: those generated seats are absent in the
user's deployed-web reference. Ceiling lights and baked shadows remain enabled.

Mobile uses the web palette, tile/terrazzo materials (including during
guidance), lit circulation floors and environment/key/fill lighting. Wall and
slab emissive overrides are removed. The canvas background/fog uses the
dashboard background color.
Door assets remain locally packed; procedural doors are a loading/error
fallback only. Fixture load/decode failures emit a diagnostic without payloads.
Verify both overview and an isolated floor after rebuilding the bundle and
restarting Flutter; hot reload alone may retain the previous WebView assets.

When an escalator has no valid upper-floor connection, keep its procedural
fixture after the detailed asset loads. Only replace fixtures that have a
finite positive rise, matching the detailed model's placement requirements.
Run `node --test escalator-visibility.test.mjs` for this regression.

On the published WayFlo Mall map, middle-floor escalator lanes are split into
two contiguous CAD polygons. Raw anchor matching misses the 3 m limit although
the footprints align. `escalator-layout.ts` joins only collinear, adjacent pieces
of matching width for display, then pairs those footprints across floors. It
does not change API spaces, selection IDs or backend navigation. Confirmed
upper-only landings do not create extra short procedural ramps after the asset
loads; genuinely unconnected fixtures still retain their fallback.
Run `node --test escalator-layout.test.cjs escalator-visibility.test.mjs`.

Native performance: keep the canvas mounted across gestures instead of
remounting it after an interaction-triggered quality downgrade. Fixed 1.25 DPR
draws about 49% fewer pixels than 1.75 without resizing during gestures. Mobile cabins move between floors in overview mode. Fixed landings and rails
are batched across the building; each cabin has its own baked material batches.
Only cabin transforms update, without evaluating door animation tracks. The original animated
assets and desktop behavior are preserved. Flat storefront glass uses one
transparent pass. Verify batching bounds, visibility and UVs with
`node --test static-model.test.mjs`, and measure rotation on a connected device.

Storefront glass uses tinted alpha transparency instead of physical transmission
on mobile: transmission otherwise renders the opaque building into an extra
refraction target. An on-device controlled orbit at the same camera setup went
from 342 draw calls / 773192 triangles to 179 / 394115; median frame interval
went from 50 ms to 16.8 ms, with 95th percentile still about 66.7 ms. This is
one Redmi Note 8 measurement, not a constant-60-FPS guarantee.

Camera gestures: one-finger horizontal rotation is normalized to viewport
width (portrait screens no longer require a very long swipe); azimuth remains
unlimited and 3D tilt permits an underside view. Two-finger pinch zooms toward
the pinch midpoint, and two-finger drag still pans. Camera distance and focus
radius are bounded using the visible building/floor and aspect-aware fit, so
extreme zoom-out cannot cross the far clip plane. Collapsed pinches do not
produce zero/infinite dolly factors. Android pointer bursts accumulate deltas
until the next render frame instead of updating camera matrices for every
event. `touch-controls.test.mjs` covers rotation, off-centre pinch and bounds.
3D pan/zoom uses the view plane so off-centre pinch also stays anchored near
the horizon; floor-plane zoom in OrbitControls otherwise retains the old pivot
at low camera angles. The 2D plan retains its own floor controls. The off-centre
anchor was checked on-device as well as in the low-angle regression test.
The minimum orbit distance is 0.3 m, not a percentage of building size (the
previous rule stopped this map at about 4.1 m). At each new pinch, a single
scene raycast picks the depth beneath the pinch midpoint and rebases the orbit
target along the existing view direction, without moving/turning the camera.
This lets repeated pinches approach the chosen details rather than stopping
at the old building-centre plane. No geometry picking runs on pointer moves.

Android composition: the Owner WebView explicitly uses Hybrid Composition,
avoiding the SurfaceTexture/virtual-display path for its WebGL surface. The
3D page scopes `LiquidGlassPerformanceScope` to disable backdrop sampling
over the changing native view; tint, borders and controls stay in place. 2D
and other pages retain their existing blur. Context antialiasing is disabled
in the adaptive profile: the target Android phone otherwise allocates 4x MSAA in its default
framebuffer. Desktop antialiasing remains enabled. Native text/DOM labels keep
their own resolution. `NativeQuality` renders at up to 1.75 DPR during gestures,
then restores screen resolution (up to 3 DPR / 2.4 million pixels) after camera
damping settles. It reapplies the desired resolution after Canvas updates.

iOS selects full graphics through the Flutter scene payload. This profile
keeps the screen DPR during gestures, uses WebGL context antialiasing, and
keeps detailed doors at all zoom levels. Like Kiosk, it uses the full lighting
setup with cast shadows, contact shadows and indoor distance fog disabled.
It renders on demand and skips the adaptive resolution and FXAA passes.

Surface quality: `CameraDepthRig` tightens near/far clipping around the visible
building to retain depth-buffer precision in overview. The previous 0.1–3092 m
range caused broken/stippled seams between close CAD surfaces on the test map.
Near clipping stays small inside/near the building bounds so detail zoom is
retained. In the adaptive profile, FXAA smooths raster edges during gestures. At rest the scene target
uses up to 4x MSAA when supported and bypasses FXAA to preserve fine details;
the default WebGL framebuffer remains single-sampled. Native lighting uses a
lower ambient fill and directional key to retain floor/wall contrast. Tests cover
interior/overview visibility and exactly one building render per output frame:
`node --test camera-depth.test.mjs native-fxaa.test.mjs`.
Quality budgets and GPU sample limits: `node --test native-quality.test.mjs`.

Static elevator stacks share one prepared asset/material set across shafts.
Cabins, landing frames and guide rails are baked into batches for the whole
visible stack instead of repeating a material batch at every landing. This
does not reduce their triangles or change placement; animated/shadowed desktop
views retain their existing component. Validate the complete floor/shaft
transforms with `node --test static-elevator-model.test.cjs`.

`npm run build` generates `glass-doors-mobile.js` offline from the original
catalog. Only the repeated closed-door metal index buffer is simplified with
locked borders and relative geometric error <= 0.001 (6076 to 3010 triangles
on the current source asset); materials, vertex/UV/normal buffers and scene
transforms stay unchanged. Glass and the original catalog/attribution remain
packaged. No simplifier/WASM runs in the WebView. Validate with
`node --test optimize-door-model.test.mjs` after changing model assets.
