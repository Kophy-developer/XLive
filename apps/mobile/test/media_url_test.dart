import 'package:flutter_test/flutter_test.dart';
import 'package:xlive_mobile/core/media/media_url.dart';

void main() {
  const uuid = 'ea5e3cce-4899-4828-a647-d3ce7a454f28';
  const cloud = 'https://res.cloudinary.com/dlfzn6m9q/video/upload/f_mp4/x-live/$uuid';
  const host = 'https://xlive-app-bcqre.ondigitalocean.app/uploads/x-live/$uuid';

  test('host x-live streamUrl plays from Cloudinary', () {
    expect(playbackVideoUrl(host), cloud);
    expect(resolveMediaUrl(host, resourceType: 'video'), cloud);
    expect(resolveMediaUrl('/uploads/x-live/$uuid', resourceType: 'video'), cloud);
    expect(resolveMediaUrl('uploads/x-live/$uuid', resourceType: 'video'), cloud);
    expect(resolveMediaUrl('$host.mp4', resourceType: 'video'), cloud);
  });

  test('image resolve leaves host uploads alone', () {
    expect(resolveMediaUrl(host, resourceType: 'image'), host);
  });

  test('real Cloudinary and HLS urls are unchanged in kind', () {
    const existing = 'https://res.cloudinary.com/dlfzn6m9q/video/upload/v1/x-live/$uuid.mp4';
    expect(
      playbackVideoUrl(existing),
      'https://res.cloudinary.com/dlfzn6m9q/video/upload/f_mp4/v1/x-live/$uuid.mp4',
    );
    const hls = 'https://res.cloudinary.com/dlfzn6m9q/video/upload/x-live/$uuid.m3u8';
    expect(playbackVideoUrl(hls), hls);
    const jpg = 'https://res.cloudinary.com/dlfzn6m9q/image/upload/v1/x-live/poster.jpg';
    expect(resolveMediaUrl(jpg, resourceType: 'image'), jpg);
  });

  test('unrelated host files are not rewritten', () {
    const other = 'https://xlive-app-bcqre.ondigitalocean.app/uploads/chat/abc.mp4';
    expect(playbackVideoUrl(other), other);
  });

  test('document and host chat paths are not rewritten to Cloudinary video', () {
    const absolute =
        'https://xlive-app-bcqre.ondigitalocean.app/uploads/chats/6a39/report.pdf';
    expect(resolveMediaUrl(absolute, resourceType: 'document'), absolute);
    expect(
      resolveMediaUrl('/uploads/chats/6a39/report.pdf', resourceType: 'document'),
      'https://xlive-app-bcqre.ondigitalocean.app/uploads/chats/6a39/report.pdf',
    );
    expect(
      resolveMediaUrl('uploads/chats/6a39/report.pdf'),
      'https://xlive-app-bcqre.ondigitalocean.app/uploads/chats/6a39/report.pdf',
    );
    const local = '/var/mobile/Containers/Data/Application/tmp/Report.pdf';
    expect(isLocalMediaPath(local), isTrue);
    expect(resolveMediaUrl(local, resourceType: 'document'), local);
  });

  test('signed Cloudinary URLs are not rewritten', () {
    const signed =
        'https://res.cloudinary.com/dnof89azc/image/upload/s--vGFBuVeq--/v1/x-live/posts/abc/file.mp4?_a=BAMAK';
    expect(resolveMediaUrl(signed, resourceType: 'video'), signed);
    expect(playbackVideoUrl(signed), signed);
  });

  test('fallbackCloudinaryUrl repairs the broken video streamUrl', () {
    const broken =
        'https://res.cloudinary.com/dnof89azc/image/upload/s--vGFBuVeq--/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_bf9c4b3d-aad0-47a1-957b-310ae1863cc2.mp4?_a=BAMAK+kS0';
    const fixed =
        'https://res.cloudinary.com/dnof89azc/video/upload/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_bf9c4b3d-aad0-47a1-957b-310ae1863cc2.mp4.mp4';
    expect(fallbackCloudinaryUrl(broken, kind: 'video'), fixed);
    expect(fallbackCloudinaryUrl(fixed, kind: 'video'), '');
  });

  test('fallbackCloudinaryUrl repairs the broken image streamUrl', () {
    const broken =
        'https://res.cloudinary.com/dnof89azc/image/upload/s--Hxl8jbkT--/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_029ad0ce-44f8-4765-8b16-17989ddef27d.jpg?_a=BAMAK+kS0';
    const fixed =
        'https://res.cloudinary.com/dnof89azc/image/upload/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_029ad0ce-44f8-4765-8b16-17989ddef27d.jpg.jpg';
    expect(fallbackCloudinaryUrl(broken, kind: 'image'), fixed);
    expect(fallbackCloudinaryUrl(fixed, kind: 'image'), '');
  });

  test('fallbackCloudinaryUrl uses the media kind, not the URL type', () {
    const broken =
        'https://res.cloudinary.com/dnof89azc/image/upload/s--vGFBuVeq--/v1/x-live/posts/6b0af638020fc882d32bfa04/posts_6b0af638020fc882d32bfa04_bf9c4b3d-aad0-47a1-957b-310ae1863cc2.mp4';
    expect(fallbackCloudinaryUrl(broken, kind: 'video'), contains('/video/upload/'));
    expect(fallbackCloudinaryUrl(broken, kind: 'image'), contains('/image/upload/'));
  });
}
