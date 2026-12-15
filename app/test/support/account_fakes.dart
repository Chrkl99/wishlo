import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/settings/data/account_repository.dart';
import 'package:wishlo/features/settings/domain/account.dart';

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({
    this.blockers = const [],
    this.needsReauth = false,
    List<ModerationNotice>? notices,
    List<MyReport>? reports,
  }) : notices = notices ?? [],
       reports = reports ?? [];

  final List<MyReport> reports;

  @override
  Future<List<MyReport>> myReports() async => List.of(reports);

  List<DeletionBlocker> blockers;

  /// Erster Löschversuch verlangt erneute Anmeldung.
  bool needsReauth;
  final List<ModerationNotice> notices;
  var deleteCalls = 0;
  var deleted = false;
  final appeals = <String, String>{};

  @override
  String? get email => 'anna@example.com';

  @override
  Future<List<DeletionBlocker>> deletionBlockers() async => blockers;

  @override
  Future<DeletionResult> deleteAccount() async {
    deleteCalls++;
    if (blockers.isNotEmpty) return DeletionBlocked(blockers);
    if (needsReauth) {
      needsReauth = false;
      return const ReauthRequired();
    }
    deleted = true;
    return const AccountDeleted();
  }

  @override
  Future<String> exportData() async => '{"format":"wishlo-export-1"}';

  @override
  Future<List<ModerationNotice>> moderationNotices() async => List.of(notices);

  @override
  Future<void> appeal(String actionId, String text) async {
    if (text.trim().length < 3) throw const AppFailure.invalidInput('text');
    appeals[actionId] = text;
    final i = notices.indexWhere((n) => n.id == actionId);
    final n = notices[i];
    notices[i] = ModerationNotice(
      id: n.id,
      targetType: n.targetType,
      action: n.action,
      reason: n.reason,
      preview: n.preview,
      createdAt: n.createdAt,
      canAppeal: false,
      appealText: text,
      appealStatus: AppealStatus.open,
    );
  }
}

class FakeExportSharer {
  final shared = <(String, String)>[];

  Future<void> call(String json, String subject) async =>
      shared.add((json, subject));
}
