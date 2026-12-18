/** Pure logic: no I/O, no framework. Collapses runs of whitespace in a title. */
export function normalizeTitle(title: string): string {
  return title.trim().replace(/\s+/g, " ");
}
