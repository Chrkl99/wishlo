import 'package:wishlo/core/analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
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
    ctrl().selectProduct(kopfhoerer);
    ctrl().setAd(false);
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
      expect(state().step, UploadStep.product);
      expect(ctrl().next(), isFalse, reason: 'kein Produkt');
      ctrl().selectProduct(kopfhoerer);
      expect(ctrl().next(), isTrue);
      expect(state().draft.categorySlug, 'tech');
      expect(ctrl().next(), isFalse, reason: 'Werbe-Frage offen');
      ctrl().setAd(true);
      expect(ctrl().next(), isTrue);
      expect(state().step, UploadStep.publish);
      ctrl().back();
      expect(state().step, UploadStep.details);
    },
  );

  test('Mock-Modus: kein Datei-Upload, Ergebnis sofort', () async {
    await fillAll();
    await ctrl().publish();
    expect(state().phase, PublishPhase.done);
    expect(state().result, VideoStatus.live);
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

  test('Abbrechen in der Auswahl ändert nichts', () async {
    picker.next = null;
    await ctrl().pick(VideoOrigin.camera);
    expect(state().draft.source, isNull);
  });
}
