import 'package:wishlo/core/analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';
import 'package:wishlo/features/upload/domain/upload_draft.dart';
import 'package:wishlo/features/upload/presentation/upload_controller.dart';

import '../../support/upload_fakes.dart';

void main() {
  late FakeUploadRepository repo;
  late FakeMediaPicker picker;
  late ProviderContainer container;

  setUp(() {
    repo = FakeUploadRepository();
    picker = FakeMediaPicker();
    container = ProviderContainer(
      overrides: [
        uploadRepositoryProvider.overrideWithValue(repo),
        mediaPickerProvider.overrideWithValue(picker),
        analyticsProvider.overrideWithValue(MockAnalytics()),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    container.listen(uploadControllerProvider, (_, _) {});
  });

  UploadController ctrl() => container.read(uploadControllerProvider.notifier);
  UploadState state() => container.read(uploadControllerProvider);

  Future<void> fillAll() async {
    await ctrl().pick(VideoOrigin.gallery);
    ctrl()
      ..setKind(VideoKind.wishlo)
      ..setLink(0, shopLink)
      ..setCategory('tech');
    await ctrl().checkLinks();
  }

  test(
    'Schritte gehen nur weiter, wenn der aktuelle vollständig ist',
    () async {
      expect(ctrl().next(), isFalse);
      picker.next = landscapeVideo;
      await ctrl().pick(VideoOrigin.camera);
      expect(state().sourceProblem, SourceProblem.landscape);
      expect(ctrl().next(), isFalse);

      picker.next = portraitVideo;
      await ctrl().pick(VideoOrigin.gallery);
      expect(state().sourceProblem, isNull);
      expect(ctrl().next(), isTrue);
      expect(ctrl().next(), isTrue, reason: 'Schnitt ist gültig');
      expect(state().step, UploadStep.links);
      expect(ctrl().next(), isFalse, reason: 'keine Videoart');
      ctrl()
        ..setKind(VideoKind.wishlo)
        ..setLink(0, shopLink);
      expect(ctrl().next(), isFalse, reason: 'Link nicht geprüft');
      await ctrl().checkLinks();
      expect(state().draft.checkFor(shopLink)?.priceCents, 7999);
      expect(ctrl().next(), isTrue);
      expect(ctrl().next(), isFalse, reason: 'Kategorie fehlt');
      ctrl().setCategory('tech');
      expect(ctrl().next(), isTrue);
      expect(state().step, UploadStep.publish);
      ctrl().back();
      expect(state().step, UploadStep.details);
    },
  );

  test('Mock-Modus: kein Datei-Upload, wartet sofort auf Prüfung', () async {
    await fillAll();
    await ctrl().publish();
    expect(state().phase, PublishPhase.done);
    expect(state().result, VideoStatus.review);
    expect(repo.started, hasLength(1));
    expect(repo.sentFiles, isEmpty);
  });

  test(
    'Mit Upload-URL: Datei senden mit Fortschritt, danach "wird verarbeitet"',
    () async {
      repo.uploadUrl = 'https://upload.example/abc';
      await fillAll();
      final progress = <double>[];
      container.listen(
        uploadControllerProvider,
        (_, next) => progress.add(next.progress),
      );
      await ctrl().publish();
      expect(repo.sentFiles, [portraitVideo.path]);
      expect(progress, containsAllInOrder([0.5, 1.0]));
      expect(state().result, VideoStatus.processing);
    },
  );

  test('Neuer Versuch nach Abbruch legt kein zweites Video an', () async {
    repo
      ..uploadUrl = 'https://upload.example/abc'
      ..failSend = const AppFailure.network();
    await fillAll();
    await ctrl().publish();
    expect(state().phase, PublishPhase.failed);
    expect(state().error, isA<NetworkFailure>());

    await ctrl().publish();
    expect(state().phase, PublishPhase.done);
    expect(repo.started, hasLength(1));
    expect(repo.sentFiles, hasLength(1));
  });

  test('Tageslimit kommt als Fehler an', () async {
    repo.failStart = const AppFailure.rateLimited();
    await fillAll();
    await ctrl().publish();
    expect(state().error, isA<RateLimitedFailure>());
    expect(repo.started, isEmpty);
  });

  test('Links: Hinweise pro Link, kaputte Links prüft schon die App', () async {
    await ctrl().pick(VideoOrigin.gallery);
    ctrl()
      ..setKind(VideoKind.wishlo)
      ..setLink(0, brokenLink)
      ..addLink()
      ..setLink(1, 'kein link')
      ..addLink()
      ..addLink();
    expect(state().draft.links, hasLength(3), reason: 'höchstens 3');
    await ctrl().checkLinks();
    expect(repo.checked, [
      [brokenLink],
    ]);
    expect(state().draft.checkFor('kein link')?.error, LinkError.invalidUrl);
    expect(state().draft.checkFor(brokenLink)?.isOk, isFalse);
    expect(state().draft.hasValidLinks, isFalse);

    ctrl().removeLink(1);
    ctrl().setLink(1, shopLink);
    await ctrl().checkLinks();
    expect(state().draft.hasValidLinks, isTrue);

    repo.failCheck = const AppFailure.notAllowed();
    ctrl().setLink(1, shopLink2);
    await ctrl().checkLinks();
    expect(state().checkError, isA<NotAllowedFailure>());
    expect(state().checking, isFalse);
  });

  test('Abbrechen in der Auswahl ändert nichts', () async {
    picker.next = null;
    await ctrl().pick(VideoOrigin.camera);
    expect(state().draft.source, isNull);
  });

  test('Foto-Beitrag: mehrere Bilder, entfernen, hochladen', () async {
    repo.uploadUrl = 'https://upload.example/x';
    await ctrl().pickImages();
    expect(state().draft.isPhotoPost, isTrue);
    expect(state().draft.images, hasLength(3));
    ctrl().removeImage(1);
    expect(state().draft.images, hasLength(2));
    expect(ctrl().next(), isTrue);
    expect(ctrl().next(), isTrue, reason: 'kein Schnitt bei Fotos');
    ctrl()
      ..setKind(VideoKind.wishlo)
      ..setLink(0, shopLink)
      ..setCategory('home');
    await ctrl().checkLinks();
    await ctrl().publish();
    expect(state().phase, PublishPhase.done);
    expect(repo.sentImages, ['demo-photo:home:0', 'demo-photo:home:2']);
    expect(repo.sentFiles, isEmpty);
    expect(repo.started.single['mediaType'], 'photos');
    expect(repo.started.single['imageCount'], 2);
  });

  test('Video wählen ersetzt Fotos', () async {
    await ctrl().pickImages();
    await ctrl().pick(VideoOrigin.gallery);
    expect(state().draft.isPhotoPost, isFalse);
    expect(state().draft.images, isEmpty);
  });
}
