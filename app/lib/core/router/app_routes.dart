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
  static String child(String id) => '/profile/children/$id';
  static String person(String id) => '/u/$id';
  static const settings = '/settings';

  /// Geteilte Wunschliste (gleicher Pfad wie in der Web-Ansicht).
  static String sharedList(String token) => '/l/$token';
  static bool isSharedList(String location) => location.startsWith('/l/');
}
