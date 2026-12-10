import 'dart:async';

import '../core/auth/google_sign_in_service.dart';
import '../core/network/api_client.dart';
import '../core/services/push_service.dart';
import '../core/storage/session_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_repository.dart';
import 'app_data_providers.dart' show userProfileProvider;
import 'auth_repository.dart';
import 'models.dart';
import 'notifications_repository.dart';
import 'repository.dart';

final authTokenManagerProvider = Provider<AuthTokenManager>(
  (ref) => AuthTokenManager(),
);

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(tokenManager: ref.watch(authTokenManagerProvider));
  ref.onDispose(client.close);
  return client;
});

final repositoryProvider = Provider<SahayakRepository>(
  (ref) => ApiSahayakRepository(ref.watch(apiClientProvider)),
);

final googleSignInServiceProvider = Provider<GoogleSignInService>(
  (ref) => GoogleSignInService(),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final repository = AuthRepository(
    client,
    ref.watch(authTokenManagerProvider),
    ref.watch(sessionStoreProvider),
  );
  // On a 401, refresh once through this repository and retry the request.
  client.onUnauthorized = repository.refreshAccessToken;
  return repository;
});

final categoriesProvider = FutureProvider<List<ServiceCategory>>(
  (ref) => ref.watch(repositoryProvider).getCategories(),
);

/// The signed-in user's saved coordinates, used for server-side distance. Null when unknown.
final viewerLocationProvider = FutureProvider<({double lat, double lng})?>((ref) async {
  if (ref.watch(sessionProvider.select((s) => s.isGuest))) return null;
  try {
    final p = await ref.watch(userProfileProvider.future);
    final lat = p.latitude;
    final lng = p.longitude;
    return lat == null || lng == null ? null : (lat: lat, lng: lng);
  } catch (_) {
    return null;
  }
});

/// Pass `null` for all Sahayaks, or a category id.
final sahayaksProvider = FutureProvider.family<List<Sahayak>, String?>((
  ref,
  categoryId,
) async {
  final here = await ref.watch(viewerLocationProvider.future);
  return ref
      .watch(repositoryProvider)
      .getSahayaks(categoryId: categoryId, lat: here?.lat, lng: here?.lng);
});

final sahayakProvider = FutureProvider.family<Sahayak, String>((ref, id) async {
  final here = await ref.watch(viewerLocationProvider.future);
  return ref
      .watch(repositoryProvider)
      .getSahayak(id, lat: here?.lat, lng: here?.lng);
});

// ---------------------------------------------------------------- Session

class SessionNotifier extends Notifier<Session> {
  @override
  Session build() => const Session(role: UserRole.guest);

  void signInCustomer({required String id, required String name}) =>
      _set(Session(role: UserRole.customer, name: name, id: id));

  void signInPartner({required String id, required String name}) =>
      _set(Session(role: UserRole.partner, name: name, id: id));

  void setSession(Session session) => _set(session);

  void updateName(String name) {
    if (state.isGuest) return;
    state = Session(
      role: state.role,
      name: name,
      id: state.id,
      profileComplete: state.profileComplete,
      approved: state.approved,
    );
  }

  /// Applies a session produced by the profile flow without re-registering the device.
  void applyAccountStatus(Session session) {
    state = session;
  }

  /// Re-reads profile completion and partner approval from the server.
  Future<Session> refreshAccount() async {
    if (state.isGuest) return state;
    state = await ref.read(authRepositoryProvider).refreshAccountStatus(state);
    return state;
  }

  /// Restores the saved session at launch. Resolves to the restored session, or a guest session.
  Future<Session> restore() async {
    final session = await ref.read(authRepositoryProvider).restoreSession();
    if (session == null) {
      state = const Session(role: UserRole.guest);
    } else {
      _set(session);
    }
    return state;
  }

  Future<void> signOut() async {
    state = const Session(role: UserRole.guest);
    try {
      await ref.read(pushServiceProvider).unregisterDevice();
    } catch (_) {
      // Sign-out must succeed even when the device is offline.
    }
    await ref.read(authRepositoryProvider).clearSession();
  }

  void _set(Session session) {
    state = session;
    if (!session.isGuest) {
      unawaited(ref.read(pushServiceProvider).registerDevice());
    }
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session>(
  SessionNotifier.new,
);

final pushServiceProvider = Provider<PushService>(
  (ref) => PushService(ref.watch(apiClientProvider)),
);

// ---------------------------------------------------------- Notifications

/// Loads the signed-in user's notifications and re-polls while the app is open,
/// so admin broadcasts appear without a restart.
class NotificationsNotifier extends AsyncNotifier<List<AppNotification>> {
  static const Duration pollInterval = Duration(seconds: 45);

  NotificationsRepository get _repo =>
      NotificationsRepository(ref.watch(apiClientProvider));

  @override
  Future<List<AppNotification>> build() async {
    if (ref.watch(sessionProvider).isGuest) return const [];
    final timer = Timer.periodic(pollInterval, (_) => ref.invalidateSelf());
    ref.onDispose(timer.cancel);
    return _repo.list();
  }

  Future<void> markRead(String id) async {
    await _repo.markRead(id);
    ref.invalidateSelf();
  }

  Future<void> markAllRead() async {
    await _repo.markAllRead();
    ref.invalidateSelf();
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, List<AppNotification>>(
      NotificationsNotifier.new,
    );

/// Number of unread notifications. Drives the header bell dot.
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsProvider).valueOrNull ?? const [];
  return items.where((n) => n.unread).length;
});

/// Partner online/offline toggle.
class OnlineNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle() => state = !state;
}

final partnerOnlineProvider = NotifierProvider<OnlineNotifier, bool>(
  OnlineNotifier.new,
);
