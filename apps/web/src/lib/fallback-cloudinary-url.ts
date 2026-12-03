/** Retry target when a Cloudinary post URL 404s because the public_id includes the extension. */
export function fallbackCloudinaryUrl(raw: string | null | undefined, kind: "image" | "video"): string {
  if (!raw) return "";
  const trimmed = raw.trim();
  const match = trimmed.match(
    /^(https?:\/\/res\.cloudinary\.com\/[^/]+)\/(?:image|video|raw)\/(?:upload|authenticated|private)\/(?:s--[^/]+--\/)?(?:v\d+\/)?(.+?)(?:\?.*)?$/i
  );
  if (!match) return "";
  const path = match[2];
  const extMatch = path.match(/\.([a-z0-9]+)$/i);
  if (!extMatch) return "";
  const ext = extMatch[1];
  const doubled = new RegExp(`\\.${ext}\\.${ext}$`, "i").test(path) ? path : `${path}.${ext}`;
  const type = kind === "video" ? "video" : "image";
  const fallback = `${match[1]}/${type}/upload/v1/${doubled}`;
  return fallback === trimmed.split("?")[0] ? "" : fallback;
}
