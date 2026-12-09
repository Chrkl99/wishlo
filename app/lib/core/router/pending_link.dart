import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pending_link.g.dart';

/// Merkt sich einen geteilten Link (`/l/<token>`), der vor Anmeldung oder
/// Onboarding geöffnet wurde, damit die App danach genau dorthin springt.
class PendingLink extends ChangeNotifier {
  String? _location;

  String? get location => _location;

  void remember(String location) {
    if (_location == location) return;
    _location = location;
    notifyListeners();
  }

  /// Liefert den Link einmal und vergisst ihn dann.
  String? take() {
    final l = _location;
    if (l != null) {
      _location = null;
      notifyListeners();
    }
    return l;
  }
}

@Riverpod(keepAlive: true)
PendingLink pendingLink(Ref ref) {
  final link = PendingLink();
  ref.onDispose(link.dispose);
  return link;
}
