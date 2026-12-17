import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/upload_draft.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

const portraitVideo = PickedVideo(
  path: '/tmp/clip.mp4',
  duration: Duration(seconds: 45),
  width: 1080,
  height: 1920,
);

const landscapeVideo = PickedVideo(
  path: '/tmp/wide.mp4',
  duration: Duration(seconds: 20),
  width: 1920,
  height: 1080,
);

const shopLink = 'https://shop.example/kopfhoerer';
const shopLink2 = 'https://zweiter.example/p/1';
const brokenLink = 'https://kaputt.example/x';
const brandLink = 'https://marke.example/eva?code=EVA10';

/// Was die Edge Function `shop-links` für bekannte Links liefert.
const linkResults = {
  shopLink: ShopLinkCheck(
    inputUrl: shopLink,
    status: LinkCheckStatus.ok,
    merchant: 'shop.example',
    title: 'Kabellose Kopfhörer',
    priceCents: 7999,
    currency: 'EUR',
  ),
  shopLink2: ShopLinkCheck(
    inputUrl: shopLink2,
    status: LinkCheckStatus.ok,
    merchant: 'zweiter.example',
    title: 'Kabellose Kopfhörer',
    priceCents: 7499,
    currency: 'EUR',
  ),
  brandLink: ShopLinkCheck(
    inputUrl: brandLink,
    status: LinkCheckStatus.ok,
    merchant: 'marke.example',
    title: 'Klangwerk Kopfhörer',
  ),
};

class FakeMediaPicker implements MediaPicker {
  FakeMediaPicker([this.next = portraitVideo]);

  PickedVideo? next;
  final picks = <VideoOrigin>[];

  @override
  Future<PickedVideo?> pick(VideoOrigin origin) async {
    picks.add(origin);
    return next;
  }

  /// Fotos, die [pickImages] liefert (Demo: drei Platzhalterbilder).
  List<PickedImage> nextImages = const [
    PickedImage(path: 'demo-photo:home:0', width: 1080, height: 1350),
    PickedImage(path: 'demo-photo:home:1', width: 1080, height: 1350),
    PickedImage(path: 'demo-photo:home:2', width: 1080, height: 1350),
  ];

  @override
  Future<List<PickedImage>> pickImages() async => nextImages;
}

class FakeUploadRepository implements UploadRepository {
  FakeUploadRepository({
    List<MyVideo>? videos,
    this.uploadUrl,
    this.mockStatus = VideoStatus.review,
    this.acceptAnyLink = false,
    this.onStarted,
  }) : videos = [...?videos];

  /// Wird nach dem Anlegen gerufen (Demo: Beitrag im Feed zeigen).
  final void Function(String id, UploadDraft draft)? onStarted;

  final List<MyVideo> videos;

  /// Demo: unbekannte Links gelten als lesbar (Beispielpreis je Shop).
  final bool acceptAnyLink;

  /// null = Mock-Modus (kein Datei-Upload).
  String? uploadUrl;
  VideoStatus mockStatus;

  final started = <Map<String, Object?>>[];
  final sentFiles = <String>[];
  final sentImages = <String>[];
  final deleted = <String>[];
  Object? failStart;
  Object? failSend;
  Object? failCheck;
  final checked = <List<String>>[];

  @override
  Future<UploadStart> start(UploadDraft draft) async {
    if (failStart != null) throw failStart!;
    started.add(draft.toRequest());
    final status = uploadUrl == null ? mockStatus : VideoStatus.processing;
    videos.insert(
      0,
      MyVideo(
        id: 'v-new-${started.length}',
        status: status,
        createdAt: DateTime.now(),
        productTitle: draft.checkFor(draft.cleanLinks.first)?.title ?? '',
        kind: draft.kind!,
        caption: draft.caption,
      ),
    );
    onStarted?.call('v-new-${started.length}', draft);
    return UploadStart(
      videoId: 'v-new-${started.length}',
      uploadUrl: uploadUrl,
      mock: uploadUrl == null,
      status: uploadUrl == null ? mockStatus : null,
    );
  }

  @override
  Future<void> sendFile(
    String uploadUrl,
    PickedVideo video, {
    required void Function(double progress) onProgress,
  }) async {
    if (failSend != null) {
      final e = failSend!;
      failSend = null;
      throw e;
    }
    onProgress(0.5);
    onProgress(1);
    sentFiles.add(video.path);
  }

  @override
  Future<VideoStatus?> sendImages(
    String uploadUrl,
    List<PickedImage> images, {
    required void Function(double progress) onProgress,
  }) async {
    for (var i = 0; i < images.length; i++) {
      sentImages.add(images[i].path);
      onProgress((i + 1) / images.length);
    }
    return null;
  }

  @override
  Future<List<MyVideo>> myVideos(String mainProfileId) async => [...videos];

  @override
  Future<void> delete(String videoId) async {
    deleted.add(videoId);
    videos.removeWhere((v) => v.id == videoId);
  }

  @override
  Future<List<ShopLinkCheck>> checkLinks(
    VideoKind kind,
    List<String> urls,
  ) async {
    if (failCheck != null) throw failCheck!;
    checked.add(urls);
    return [
      for (final u in urls)
        switch (linkResults[u]) {
          final ShopLinkCheck c when kind == VideoKind.wishlo => c,
          final ShopLinkCheck c => ShopLinkCheck(
            inputUrl: c.inputUrl,
            status: c.status,
            merchant: c.merchant,
            title: c.title,
          ),
          null when acceptAnyLink => ShopLinkCheck(
            inputUrl: u,
            status: LinkCheckStatus.ok,
            merchant: Uri.parse(u).host.replaceFirst('www.', ''),
            title: 'Produkt von ${Uri.parse(u).host.replaceFirst('www.', '')}',
            priceCents: kind == VideoKind.wishlo
                ? 1999 + (u.length % 40) * 100
                : null,
            currency: kind == VideoKind.wishlo ? 'EUR' : null,
          ),
          null => ShopLinkCheck(
            inputUrl: u,
            status: LinkCheckStatus.failed,
            merchant: Uri.parse(u).host,
            error: LinkError.unreadablePage,
          ),
        },
    ];
  }
}
