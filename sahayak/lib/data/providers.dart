import '../core/network/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_repository.dart';
import 'auth_repository.dart';
import 'mock_data.dart';
import 'models.dart';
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

  void signInCustomer([String name = MockData.customerName]) => state = Session(
    role: UserRole.customer,
    name: name,
    id: MockData.customerId,
  );

  void signInPartner([String name = 'Ramesh Kumar']) => state = Session(
    role: UserRole.partner,
    name: name,
    id: MockData.partnerId,
  );

  void setSession(Session session) => state = session;

  void signOut() => state = const Session(role: UserRole.guest);
}

final sessionProvider = NotifierProvider<SessionNotifier, Session>(
  SessionNotifier.new,
);

// ---------------------------------------------------------- Notifications

class NotificationsNotifier extends Notifier<List<AppNotification>> {
  NotificationsNotifier(this._seed);
  final List<AppNotification> _seed;

  @override
  List<AppNotification> build() => _seed;

  void markAllRead() =>
      state = [for (final n in state) n.copyWith(unread: false)];

  void push(AppNotification n) => state = [n, ...state];
}

final customerNotificationsProvider =
    NotifierProvider<NotificationsNotifier, List<AppNotification>>(
      () => NotificationsNotifier(MockData.customerNotifications),
    );

final partnerNotificationsProvider =
    NotifierProvider<NotificationsNotifier, List<AppNotification>>(
      () => NotificationsNotifier(MockData.partnerNotifications),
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
