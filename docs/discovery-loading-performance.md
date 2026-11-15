# Discovery loading changes

## Scope

- Home fetches one building page (20) instead of draining every page before
  rendering markers. Additional pages are requested explicitly from the map.
- Search requests 20 results, paginates POIs near the list end, and offers an
  independent continuation for building results. Existing results remain visible.
- No event requests are made just for opening search. After a keyword result,
  events load separately for at most three buildings; more groups are opt-in.
- Discovery GET responses have a two-minute, bounded in-memory cache, keyed by
  API host, query parameters and authorization. Concurrent identical reads share
  a network request. Writes and explicit pull-to-refresh invalidate cached reads.
- Search/history-producing calls, reviews and errors are not response-cached.
  Returning from a detail screen retains the search route and scroll position.

## Measurement and verification

Development/profile builds emit `[API #N] METHOD PATH Nms status=...` for network
requests and `[API cache] PATH` for hits. No headers, tokens, response bodies or
search text are logged. These logs measure request latency, not frame rendering.

Automated tests verify the following deterministic request counts (not physical
device benchmark results):

| Scenario | Before | After |
| --- | --- | --- |
| Home initial building load | All pages, sequential | One page |
| Opening search with 10 building contexts | 10 event reads | 0 event reads |
| First keyword, same contexts | Already loaded all events | 3 independent event reads |
| Two simultaneous identical discovery GETs | Two network requests | One network request |
| Repeat a successful read within TTL | Another request | Cache hit |

Tests also cover expired cache, failure recovery, account separation, auth retry,
building continuation, delayed events not blocking search, refresh, stale query
responses, detail/back navigation, keyboard and larger text layouts.

For a real-device comparison, use the profile APK, run the same keyword and scroll
sequence once cold and once warm, and compare API logs and Flutter frame timings.
Do not infer FPS improvements from API request counts alone.

## Remaining limitation

The existing `/buildings/{id}/events/live` API returns a complete event list for
one building. This change batches buildings, not individual events. Event-level
pagination or global server-side event search requires a separate backend API.
The legacy all-building method remains for callers outside Home/search (for
example saved places); those screens are outside this change.
