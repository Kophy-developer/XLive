import assert from "node:assert/strict";
import { test } from "node:test";
import { fallbackCloudinaryUrl } from "./fallback-cloudinary-url.ts";

const brokenVideo =
  "https://res.cloudinary.com/dnof89azc/image/upload/s--vGFBuVeq--/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_bf9c4b3d-aad0-47a1-957b-310ae1863cc2.mp4?_a=BAMAK+kS0";
const fixedVideo =
  "https://res.cloudinary.com/dnof89azc/video/upload/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_bf9c4b3d-aad0-47a1-957b-310ae1863cc2.mp4.mp4";
const brokenImage =
  "https://res.cloudinary.com/dnof89azc/image/upload/s--Hxl8jbkT--/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_029ad0ce-44f8-4765-8b16-17989ddef27d.jpg?_a=BAMAK+kS0";
const fixedImage =
  "https://res.cloudinary.com/dnof89azc/image/upload/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_029ad0ce-44f8-4765-8b16-17989ddef27d.jpg.jpg";

test("rebuilds the broken video streamUrl without a signature", () => {
  assert.equal(fallbackCloudinaryUrl(brokenVideo, "video"), fixedVideo);
});

test("rebuilds the broken image streamUrl without a signature", () => {
  assert.equal(fallbackCloudinaryUrl(brokenImage, "image"), fixedImage);
});

test("uses the media kind, not the URL resource type", () => {
  assert.equal(fallbackCloudinaryUrl(brokenVideo, "image").includes("/image/upload/"), true);
  assert.equal(fallbackCloudinaryUrl(brokenVideo, "video").includes("/video/upload/"), true);
});

test("is a no-op once the URL is already correct", () => {
  assert.equal(fallbackCloudinaryUrl(fixedVideo, "video"), "");
  assert.equal(fallbackCloudinaryUrl(fixedImage, "image"), "");
});

test("ignores non-Cloudinary URLs", () => {
  assert.equal(fallbackCloudinaryUrl("https://example.com/video.mp4", "video"), "");
  assert.equal(fallbackCloudinaryUrl("", "video"), "");
});
