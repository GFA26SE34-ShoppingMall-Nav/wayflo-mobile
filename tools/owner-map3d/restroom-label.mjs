export const isRestroom = space => space.spaceType === 'restroom' || space.amenityKind === 'RESTROOM';

const icon = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect width="32" height="32" rx="7" fill="#007AFF"/><g fill="white"><circle cx="10" cy="7" r="2.5"/><path d="M6 11h8v9h-2v8H8v-8H6z"/><circle cx="23" cy="7" r="2.5"/><path d="M20 11h6l3 11h-4v6h-4v-6h-4z"/></g><path d="M16 5v23" stroke="white" opacity=".5"/></svg>';
export const restroomIcon = `data:image/svg+xml,${encodeURIComponent(icon)}`;
