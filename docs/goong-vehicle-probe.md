# Goong vehicle capability experiment

This is a developer capability probe, not a released vehicle selector. Existing
home navigation and rerouting still use the default `car` profile. No routing
production logic or UI was changed for this experiment.

## Method

- Used the API key configured for Android USB, without printing credentials.
- Used public sample coordinates only, never device GPS.
- Queried both `/v2/direction` and `/Direction` with `car`, `bike`,
  `motorcycle`, and an intentionally invalid vehicle control.
- Three samples: short central HCMC trip, centre to the seeded Demo Mall,
  and an eastern HCMC to Long Thanh sample.
- Compared HTTP status, route geometry hashes, distance, duration, parsed steps,
  and presence of the words `cao tốc` in instructions. That last check is only
  an observation about instruction text, not proof of road restrictions.

## Observed results

| Public sample | car | bike |
| --- | --- | --- |
| Centre | 1,984 m / 380 s | 1,984 m / 395 s |
| Centre to Demo Mall | 23,272 m / 3,658 s | 22,440 m / 4,005 s |
| Eastern HCMC to Long Thanh | 27,026 m / 2,596 s | 41,226 m / 6,581 s |

- `bike` is accepted by both endpoints. For the latter two samples its geometry
  differs from `car`; it is not simply an ignored parameter on these samples.
- In those two samples, `car` instructions contain `cao tốc`; `bike`
  instructions do not. This does not certify access legality.
- `motorcycle` returned HTTP 400 in five requests; one returned HTTP 429.
- The invalid control returned HTTP 400 on both endpoints in all samples.
- A second HTTP 429 occurred for the Long Thanh V2 `car` request; the table's
  car value for that sample is from `/Direction`. Other table values were
  reproduced on both endpoints.
- Both successful profiles report `DRIVING`, so `travel_mode` alone does not
  resolve whether `bike` officially means motorbike or bicycle.

## Actual Flutter service verification

The opt-in test `live car and bike profiles parse separate demo-mall routes`
calls the app's real `GoongDirectionsService` with the configured key. Both
profiles returned nonempty geometry and usable step guidance:

- `car`: 23,272 m, 3,658 s, 23 parsed steps.
- `bike`: 22,440 m, 4,005 s, 20 parsed steps.

A mocked transport contract test also verifies that V2 failure preserves
`vehicle=bike` when falling back to `/Direction`, rather than switching to car.
The suite passed 7 tests, with 1 unrelated opt-in live test skipped.

## Decision for design

Two-profile routing is technically feasible with the current service. However,
the official Directions documentation calls `bike` a bicycle in its parameter
table while its overview advertises motorcycles. Do not present this as
verified motorcycle routing solely because the API accepts `bike`.

Prepare space for a two-option vehicle selector, but release the motorcycle
label only after resolving the profile meaning with authoritative provider
documentation or confirmation. Until then retain a neutral preview with
distance and duration, without claiming a route is suitable for every vehicle.

If implemented after validation, store the selected profile for the whole
navigation session, pass it on initial route and reroute calls, cancel/ignore
stale results when switching, and never replace a failed bike route with car.

Sources:
- https://help.goong.io/kb/rest-api-v2/directions-rest-api-v2/directions-v2/
- https://document.goong.io/tutorial-Direction.html

## Reproduce

Run from the mobile repository:

```
python tools/probe_goong_vehicles.py
```

Summaries are written to ignored `build/goong-vehicle-probe.json`. The probe is
rate limited locally and does not retry 429 automatically. This generated
report includes a UTC timestamp; no credentials or raw request URLs are saved.

For the actual Flutter parser, run the existing test suite with
`--dart-define-from-file=env/android-usb.json` and
`--dart-define=GOONG_VEHICLE_LIVE_PROBE=true`.
