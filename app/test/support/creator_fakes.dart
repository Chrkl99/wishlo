import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/creator/data/creator_repository.dart';
import 'package:wishlo/features/creator/domain/creator_earnings.dart';
import 'package:wishlo/features/creator/domain/creator_status.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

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
    CreatorEarnings? earnings,
  }) : earningsResult = earnings ?? sampleEarnings;

  CreatorEarnings earningsResult;
  int earningsLoads = 0;

  @override
  Future<CreatorEarnings> earnings() async {
    earningsLoads++;
    return earningsResult;
  }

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

/// Einnahmen mit einem Wishlo- und einem gesponserten Video.
final sampleEarnings = CreatorEarnings(
  commissionBp: 7000,
  minPayoutCents: 2500,
  returnDays: 30,
  totals: const EarningsTotals(
    clicks: 120,
    purchases: 4,
    openCents: 840,
    confirmedCents: 2940,
    payableCents: 2100,
    paidCents: 0,
  ),
  videos: const [
    VideoEarnings(
      videoId: 'v-espresso',
      kind: VideoKind.wishlo,
      caption: 'Perfekter Espresso',
      clicks: 80,
      purchases: 4,
      openCents: 840,
      confirmedCents: 2940,
    ),
    VideoEarnings(
      videoId: 'v-waffel',
      kind: VideoKind.sponsored,
      productTitle: 'Waffeleisen',
      clicks: 40,
    ),
  ],
  payouts: [
    CreatorPayout(month: DateTime(2026, 11), amountCents: 3150, status: 'paid'),
  ],
);
