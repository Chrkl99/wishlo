import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/upload_draft.dart';
import 'package:wishlo/features/upload/domain/upload_product.dart';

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

const kopfhoerer = UploadProduct(
  id: 'prod-1',
  title: 'Kabellose Kopfhörer',
  brand: 'Klangwerk',
  gtin: '4000000000068',
  categorySlug: 'tech',
  priceFromCents: 7999,
);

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
    this.catalog = const [kopfhoerer],
    this.uploadUrl,
    this.mockStatus = VideoStatus.live,
    this.onStarted,
  }) : videos = [...?videos];

  /// Wird nach dem Anlegen gerufen (Demo: Beitrag im Feed zeigen).
  final void Function(String id, UploadDraft draft)? onStarted;

  final List<MyVideo> videos;
  final List<UploadProduct> catalog;

  /// null = Mock-Modus (kein Datei-Upload).
  String? uploadUrl;
  VideoStatus mockStatus;

  final started = <Map<String, Object?>>[];
  final sentFiles = <String>[];
  final sentImages = <String>[];
  final deleted = <String>[];
  Object? failStart;
  Object? failSend;
  Object? failLink;
  UploadProduct? linkResult;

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
        productTitle: draft.product!.title,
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
  Future<void> sendImages(
    String uploadUrl,
    List<PickedImage> images, {
    required void Function(double progress) onProgress,
  }) async {
    for (var i = 0; i < images.length; i++) {
      sentImages.add(images[i].path);
      onProgress((i + 1) / images.length);
    }
  }

  @override
  Future<List<MyVideo>> myVideos(String mainProfileId) async => [...videos];

  @override
  Future<void> delete(String videoId) async {
    deleted.add(videoId);
    videos.removeWhere((v) => v.id == videoId);
  }

  @override
  Future<List<UploadProduct>> searchProducts(String query) async {
    final q = query.toLowerCase();
    return catalog
        .where(
          (p) =>
              p.gtin == query ||
              p.title.toLowerCase().contains(q) ||
              (p.brand?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }

  @override
  Future<UploadProduct> productFromLink(String url) async {
    if (failLink != null) throw failLink!;
    final result = linkResult;
    if (result == null) throw const AppFailure.invalidInput('unreadable_page');
    return result;
  }
}
