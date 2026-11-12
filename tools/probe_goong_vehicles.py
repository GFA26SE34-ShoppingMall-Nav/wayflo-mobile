"""Read-only live capability probe; never prints API keys or request URLs.

Run from the mobile repository: python tools/probe_goong_vehicles.py
Uses public sample coordinates, not device GPS. Results are not a certification
of road access restrictions. Invalid vehicle is a control for silent defaults.
"""
import concurrent.futures
import datetime
import hashlib
import json
from pathlib import Path
import re
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
UA = ('Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/120.0.0.0 Safari/537.36')
SAMPLES = {
    'hcm_centre': ('10.7769,106.7009', '10.7845,106.705'),
    'hcm_demo_mall': ('10.7769,106.7009', '10.8433015,106.8425105'),
    'hcm_long_thanh': ('10.8006,106.7475', '10.7616,106.9496'),
}


def load_key():
    config = ROOT / 'env/android-usb.json'
    if config.exists():
        value = json.loads(config.read_text(encoding='utf-8-sig')).get('GOONG_API_KEY')
        if value:
            return value
    source = (ROOT / 'lib/core/constants/goong_config.dart').read_text(encoding='utf-8')
    match = re.search(r"'GOONG_API_KEY',\s*defaultValue:\s*'([^']+)'", source)
    if not match:
        raise SystemExit('No configured Goong API key found.')
    return match.group(1)


def probe(key, sample, path, vehicle):
    # Keep repeat probes modest; the account can return HTTP 429 in bursts.
    time.sleep(0.5)
    origin, destination = SAMPLES[sample]
    result = dict(sample=sample, endpoint=path, vehicle=vehicle)
    query = urllib.parse.urlencode(dict(origin=origin, destination=destination,
                                       vehicle=vehicle, api_key=key))
    request = urllib.request.Request('https://rsapi.goong.io' + path + '?' + query,
                                     headers={'User-Agent': UA})
    try:
        with urllib.request.urlopen(request, timeout=25) as response:
            result['http'] = response.status
            body = response.read()
    except urllib.error.HTTPError as error:
        result['http'] = error.code
        body = error.read()
    except Exception as error:
        result['transport_error'] = type(error).__name__
        return result
    try:
        data = json.loads(body)
    except (ValueError, UnicodeDecodeError):
        result['non_json'] = True
        return result
    # Deliberately whitelist response fields. Do not log raw errors or URLs.
    routes = data.get('routes') or []
    result['routes'] = len(routes)
    if not routes:
        result['api_status'] = str(data.get('status', ''))[:80]
        result['error_code'] = str(data.get('code', ''))[:80]
        return result
    route = routes[0]
    legs = route.get('legs') or []
    points = (route.get('overview_polyline') or {}).get('points', '')
    steps = [step for leg in legs for step in leg.get('steps', [])]
    result.update(
        distance_m=sum(leg.get('distance', {}).get('value', 0) for leg in legs),
        duration_s=sum(leg.get('duration', {}).get('value', 0) for leg in legs),
        geometry_hash=hashlib.sha256(points.encode()).hexdigest()[:16],
        has_geometry=bool(points),
        steps=len(steps),
        travel_modes=sorted({str(step.get('travel_mode')) for step in steps}),
        highway_instruction=any('cao tốc' in str(step.get('html_instructions', '')).lower()
                                for step in steps),
    )
    return result


def main():
    key = load_key()
    jobs = [(sample, path, vehicle) for sample in SAMPLES
            for path in ['/v2/direction', '/Direction']
            for vehicle in ['car', 'bike', 'motorcycle', 'invalid_probe']]
    with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
        futures = [pool.submit(probe, key, *job) for job in jobs]
        results = [future.result() for future in futures]
    output = ROOT / 'build/goong-vehicle-probe.json'
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(dict(
        checked_at_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),
        public_sample_coordinates_only=True, results=results), indent=2), encoding='utf-8')
    for result in results:
        print(json.dumps(result))
    print('Saved: build/goong-vehicle-probe.json')


if __name__ == '__main__':
    main()
