export type MapKioskSpace = {
  spaceId: string;
  anchorX: number;
  anchorY: number;
  kioskId?: string | null;
  kioskName?: string | null;
};

export const isMapKiosk = (space: MapKioskSpace) =>
  Boolean(space.kioskId && space.kioskName?.trim());

export const kioskIcon = `data:image/svg+xml,${encodeURIComponent(
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><rect width="24" height="24" rx="6" fill="#007aff"/><g fill="none" stroke="white" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M6 5h12v10H6zM12 15v4m-4 0h8"/><path d="m10 10 2 2 3-4"/></g></svg>'
)}`;
