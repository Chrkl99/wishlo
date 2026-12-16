import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/verify_code_screen.dart';
import '../../features/chat/presentation/chat_screen.dart';
import '../../features/chat/presentation/chats_screen.dart';
import '../../features/feed/presentation/feed_screen.dart';
import '../../features/gift_group/presentation/group_screen.dart';
import '../../features/gift_group/presentation/groups_screen.dart';
import '../../features/gift_group/presentation/join_group_screen.dart';
import '../../features/creator/presentation/creator_apply_screen.dart';
import '../../features/creator/presentation/creator_earnings_screen.dart';
import '../../features/kids/presentation/create_child_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/friends_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/search/presentation/earmarks_screen.dart';
import '../../features/search/presentation/product_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/settings/presentation/blocked_screen.dart';
import '../../features/settings/presentation/delete_account_screen.dart';
import '../../features/settings/presentation/moderation_screen.dart';
import '../../features/settings/presentation/my_reports_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/upload/presentation/my_videos_screen.dart';
import '../../features/wishlist/presentation/child_wishes_screen.dart';
import '../../features/wishlist/presentation/person_profile_screen.dart';
import '../../features/wishlist/presentation/shared_list_screen.dart';
import '../../features/upload/presentation/upload_screen.dart';
import '../../features/profile/presentation/manage_invite_screen.dart';
import '../../features/profile/presentation/traits_screen.dart';
import 'app_gate.dart';
import 'app_routes.dart';
import 'app_shell.dart';
import 'pending_link.dart';

part 'app_router.g.dart';

/// Ziel für einen Pfad abhängig vom App-Status; null = bleiben.
/// Geteilte Links (`/l/<token>`, `/g/<token>`) werden vor Anmeldung/Onboarding
/// gemerkt und danach geöffnet.
@visibleForTesting
String? redirectFor(AppGate gate, String location, [PendingLink? pending]) {
  final inLogin = location.startsWith(AppRoutes.login);
  if (gate != AppGate.ready && AppRoutes.isPendingLink(location)) {
    pending?.remember(location);
  }
  switch (gate) {
    case AppGate.loading:
    case AppGate.error:
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    case AppGate.signedOut:
      return inLogin ? null : AppRoutes.login;
    case AppGate.needsOnboarding:
      return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
    case AppGate.ready:
      final onEntry =
          inLogin ||
          location == AppRoutes.splash ||
          location == AppRoutes.onboarding;
      return onEntry ? (pending?.take() ?? AppRoutes.feed) : null;
  }
}

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final gate = ValueNotifier<AppGate>(ref.read(appGateProvider));
  ref.listen(appGateProvider, (_, next) => gate.value = next);
  ref.onDispose(gate.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: gate,
    redirect: (context, state) => redirectFor(
      gate.value,
      state.matchedLocation,
      ref.read(pendingLinkProvider),
    ),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'code',
            builder: (_, state) => VerifyCodeScreen(
              email: state.uri.queryParameters['email'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/l/:token',
        builder: (_, state) =>
            SharedListScreen(token: state.pathParameters['token']!),
      ),
      GoRoute(
        path: '/g/:token',
        builder: (_, state) =>
            JoinGroupScreen(token: state.pathParameters['token']!),
      ),
      GoRoute(
        path: '/m/:token',
        builder: (_, state) =>
            ManageInviteScreen(token: state.pathParameters['token']!),
      ),
      GoRoute(
        path: '/groups/:id',
        builder: (_, state) =>
            GroupScreen(groupId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chats/:id',
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(path: 'blocked', builder: (_, _) => const BlockedScreen()),
          GoRoute(
            path: 'moderation',
            builder: (_, _) => const ModerationScreen(),
          ),
          GoRoute(path: 'reports', builder: (_, _) => const MyReportsScreen()),
          // Creator-Bereich hinter dem Zahnrad
          GoRoute(
            path: 'creator/apply',
            builder: (_, _) => const CreatorApplyScreen(),
          ),
          GoRoute(
            path: 'creator/earnings',
            builder: (_, _) => const CreatorEarningsScreen(),
          ),
          GoRoute(
            path: 'delete-account',
            builder: (_, _) => const DeleteAccountScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/traits/:id',
        builder: (_, state) =>
            TraitsScreen(profileId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/u/:id',
        builder: (_, state) =>
            PersonProfileScreen(profileId: state.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.search, builder: (_, _) => const SearchScreen()),
      // Hochladen: ＋ oben links in Entdecken (nicht mehr in der Leiste)
      GoRoute(path: AppRoutes.upload, builder: (_, _) => const UploadScreen()),
      GoRoute(
        path: '/product/:id',
        builder: (_, state) =>
            ProductScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.earmarks,
        builder: (_, _) => const EarmarksScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.feed,
                builder: (_, _) => const FeedScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chats,
                builder: (_, _) => const ChatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.groups,
                builder: (_, _) => const GroupsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'friends',
                    builder: (_, _) => const FriendsScreen(),
                  ),
                  GoRoute(
                    path: 'children/new',
                    builder: (_, _) => const CreateChildScreen(),
                  ),
                  GoRoute(
                    path: 'videos',
                    builder: (_, _) => const MyVideosScreen(),
                  ),
                  GoRoute(
                    path: 'children/:id',
                    builder: (_, state) => ChildWishesScreen(
                      profileId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
