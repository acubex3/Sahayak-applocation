import 'dart:async';

import '../core/network/api_client.dart';
import '../core/services/push_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_repository.dart';
import 'auth_repository.dart';
import 'models.dart';
import 'notifications_repository.dart';
import 'repository.dart';

final authTokenManagerProvider = Provider<AuthTokenManager>(
  (ref) => AuthTokenManager(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(tokenManager: ref.watch(authTokenManagerProvider));
  ref.onDispose(client.close);
  return client;
});

final repositoryProvider = Provider<SahayakRepository>(
  (ref) => ApiSahayakRepository(ref.watch(apiClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(authTokenManagerProvider),
  ),
);

final categoriesProvider = FutureProvider<List<ServiceCategory>>(
  (ref) => ref.watch(repositoryProvider).getCategories(),
);

/// Pass `null` for all Sahayaks, or a category id.
final sahayaksProvider = FutureProvider.family<List<Sahayak>, String?>(
  (ref, categoryId) =>
      ref.watch(repositoryProvider).getSahayaks(categoryId: categoryId),
);

final sahayakProvider = FutureProvider.family<Sahayak, String>(
  (ref, id) => ref.watch(repositoryProvider).getSahayak(id),
);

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
    state = Session(role: state.role, name: name, id: state.id);
  }

  void signOut() {
    unawaited(ref.read(pushServiceProvider).unregisterDevice());
    state = const Session(role: UserRole.guest);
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

/// Partner online/offline toggle.
class OnlineNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle() => state = !state;
}

final partnerOnlineProvider = NotifierProvider<OnlineNotifier, bool>(
  OnlineNotifier.new,
);
