/// Alle Pfade an einer Stelle.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const verifyCode = '/login/code';
  static const onboarding = '/onboarding';
  static const feed = '/feed';
  static const upload = '/upload';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const friends = '/profile/friends';
  static const addChild = '/profile/children/new';
  static const myVideos = '/profile/videos';
  static const creatorApply = '/settings/creator/apply';
  static const creatorEarnings = '/settings/creator/earnings';
  static String child(String id) => '/profile/children/$id';
  static String person(String id) => '/u/$id';
  static String traits(String profileId) => '/traits/$profileId';
  static const search = '/search';
  static String product(String id) => '/product/$id';
  static const earmarks = '/earmarks';
  static const settings = '/settings';
  static const blocked = '/settings/blocked';
  static const moderation = '/settings/moderation';
  static const myReports = '/settings/reports';
  static const deleteAccount = '/settings/delete-account';
  static const chats = '/chats';
  static String chat(String id) => '/chats/$id';
  static const groups = '/groups';
  static String group(String id) => '/groups/$id';

  /// Einladung in eine Geschenkgruppe (gleicher Pfad wie im Web).
  static String joinGroup(String token) => '/g/$token';
  static bool isGroupInvite(String location) => location.startsWith('/g/');

  /// Geteilte Wunschliste (gleicher Pfad wie in der Web-Ansicht).
  static String sharedList(String token) => '/l/$token';
  static bool isSharedList(String location) => location.startsWith('/l/');

  /// Einladung, ein Kinder- oder Kontaktprofil mitzupflegen.
  static String manageInvite(String token) => '/m/$token';
  static bool isManageInvite(String location) => location.startsWith('/m/');

  /// Links, die vor Anmeldung/Onboarding gemerkt und danach geöffnet werden.
  static bool isPendingLink(String location) =>
      isSharedList(location) ||
      isGroupInvite(location) ||
      isManageInvite(location);
}
