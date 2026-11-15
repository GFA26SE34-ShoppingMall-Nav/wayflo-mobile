# Indoor explorer refinement

- Implement the approved MobileMockup hierarchy in the existing Building3DPage rather than replace the published map with a mock image.
- Retain actual map geometry, labels, owner colors, floor data, 2D/3D rendering, QR, POI selection, indoor navigation and Staff actions.
- Remove repeated outdoor address from the explore dock. Use a compact contextual heading, neutral count, 44dp search and flat compact POI rows. Existing brand images remain; unrecognized names use initials without assigning another brand's logo.
- Keep the lazy list, bottom-sheet drag/collapse/hide behavior; add explicit expand/collapse controls and a Show all footer. Show all expands the current in-map directory, not a map download or a different route.
- Group map controls and add a visible "Tổng quát 3D" label. This selects the existing whole-building multi-floor model, switches to 3D, fits its camera and collapses the list. It is not an exterior photo or newly synthesized model.
- "Vừa màn hình" only fits the current view and does not change the floor or 2D/3D mode. Floors remain individually selectable.
- Overflow menu keeps the existing 3D help; QR and authorized Staff controls remain available. Do not expose the browsing overview action while navigating an active route.
- Tests cover overview vs fit behavior, returning to a single floor, panel expansion, old dismiss gestures, Staff route preservation, 320dp/large text and landscape. Widget screenshot uses a clearly synthetic blank canvas to check Flutter chrome only; it does not verify the WebGL map or physical-device frame rate.
