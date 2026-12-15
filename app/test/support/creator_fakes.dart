import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/creator/data/creator_repository.dart';
import 'package:wishlo/features/creator/domain/creator_status.dart';

/// Angenommene Creatorin mit 70 % (Standard in den Tests: Upload erlaubt).
const acceptedCreator = CreatorStatus(
  state: CreatorApplicationState.accepted,
  canUpload: true,
  displayName: 'Anna',
  commissionBp: 7000,
);

class FakeCreatorRepository implements CreatorRepository {
  FakeCreatorRepository({
    this.status = acceptedCreator,
    this.autoAccept = false,
  });

  CreatorStatus status;

  /// Demo: Bewerbung wird sofort angenommen.
  final bool autoAccept;
  final applications = <CreatorApplication>[];

  @override
  Future<CreatorStatus> myStatus() async => status;

  @override
  Future<void> apply(CreatorApplication application) async {
    if (status.state == CreatorApplicationState.pending) {
      throw const AppFailure.conflict('pending');
    }
    if (!application.acceptGuidelines || !application.acceptTerms) {
      throw const AppFailure.invalidInput('consent');
    }
    applications.add(application);
    status = autoAccept
        ? CreatorStatus(
            state: CreatorApplicationState.accepted,
            canUpload: true,
            displayName: application.displayName,
            commissionBp: 7000,
          )
        : CreatorStatus(
            state: CreatorApplicationState.pending,
            displayName: application.displayName,
            appliedAt: DateTime(2026, 12, 15),
          );
  }
}
