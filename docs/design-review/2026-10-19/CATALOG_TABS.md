# Store directory tabs

- Building detail (page and sheet) no longer embeds recommendation blocks.
- Its existing store/amenity action opens the directory. Default tab is All.
- Visitor tabs: All, For You, Popular. Staff keeps its existing status filters.
- All uses the paginated building POI API. Other tabs use the existing BUILDING recommendation endpoint and preserve rank/click attribution.
- Floor is sent to the recommendation source; floor/category/search are also applied to returned ranked items. No unrelated building POIs are displayed.
- Suggestions are bounded to the returned recommendation set; no fake ranking or fabricated visitor counts.
- Missing photos use initials, not another shop's photo. Available API images/logos are preferred.
- Compact 64px identity, one category/floor line, no repeated reason/open-state badges.
- Per-tab scroll controllers and unchanged All query results are kept while switching; POI details use the existing source and stack navigation.
- Source failures have retry and do not block All. Empty ranked/filtered sets are explicit.

## Loading refinement

- Recommendations share a route-owned controller/result per floor, across both ranked tabs and visits to All. Switching tabs no longer triggers duplicate fetches, even while a request is pending.
- Pull-to-refresh explicitly awaits a new fetch; leaving this route disposes its caches and controllers.
- Directory loading uses matching 64px image/text skeleton geometry with a low-amplitude paint-only opacity pulse, rather than a blank card or repeated spinner.
- Newly fetched recommendations fade in over 140ms; cached tab switches do not animate or layer two full lists. Skeleton pulsing remains unchanged.
- Reduced motion disables pulsing and the transition. No artificial loading delay is added.
- User approved reporting relocation: POI details now place the existing report form behind the top-right overflow menu, labeled "Báo cáo sự cố địa điểm", rather than beneath customer reviews.

## Viewport rendering correction

- Found that the recommendation section was one large Column inside the outer list. Unlike the All tab, this mounted every suggested POI immediately.
- Replaced that section with a true lazy SliverList in the directory CustomScrollView. The header and visual hierarchy remain the same; per-tab PageStorage keys prevent scroll-position sharing.
- Synthetic fixture: 150 recommendations previously mounted 150 FlowPoiRow elements; after the change, only 6–7 are mounted around the 393×850 viewport during repeated tab switches. Tests enforce a maximum of 15. Pagination tests separately verify reaching the final batch.
- These are widget-mount counts, NOT device FPS measurements. The Redmi process logged skipped native Choreographer frames, but its 9-frame gfxinfo sample is too small and does not isolate Flutter tab performance.
- Catalog-only 64dp network thumbnails decode at 192px rather than the shared default 400px. Other image consumers retain their default.
- Keep the existing single recommendation fetch/cache, explicit refresh, floor/category filters and click attribution. Test rapid switches while a fetch completes.

Design reference: approved MobileMockup image with 3 text tabs, blue underline, restrained search and filters, and flat photo-led rows.

## Eight-item batches

- All requests `page=0&size=8`, then successive pages of 8 only on explicit Show more. The server's final page supplies the remainder; IDs are deduplicated without skipping pages.
- Both recommendation tabs start with `limit=8` and independently reveal up to 8 more per tap. Their visible limits survive switching tabs and are scoped to the current filter/search combination.
- Existing recommendation API has NO page/cursor. It accepts a larger ranked prefix (8, 16, 24…) only when needed. The checked-in backend caps that prefix at 20, so current recommendation results typically finish at 8 → 16 → 20. This is not eight-new-record network pagination and cannot expose all building POIs beyond the recommendation cap. All remains fully paginated.
- Merge unseen ranked IDs in order, preserve item-specific click attribution, reuse shared cached results, disable repeated load-more taps and retain existing rows with retry on errors. Append a small skeleton while fetching more.
- Tests cover an initial eight, another eight, final five, the actual server cap's final four, tab isolation, no duplicate requests and retry without clearing existing results.
