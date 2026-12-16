import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The persisted part of a signed-in session. Only the refresh token and the
/// identity needed to route the user are stored; access tokens stay in memory.
class StoredSession {
  const StoredSession({
    required this.refreshToken,
    required this.role,
    required this.id,
    required this.name,
  });

  final String refreshToken;
  final String role;
  final String id;
  final String name;
}

/// Keeps the user signed in across app restarts. Data is written only on
/// sign-in and removed only on an explicit logout or an invalid session.
class SessionStore {
  SessionStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _refreshKey = 'sahayak.refresh_token';
  static const _roleKey = 'sahayak.session_role';
  static const _idKey = 'sahayak.session_id';
  static const _nameKey = 'sahayak.session_name';

  Future<void> save(StoredSession session) async {
    await _storage.write(key: _refreshKey, value: session.refreshToken);
    await _storage.write(key: _roleKey, value: session.role);
    await _storage.write(key: _idKey, value: session.id);
    await _storage.write(key: _nameKey, value: session.name);
  }

  Future<void> updateRefreshToken(String refreshToken) =>
      _storage.write(key: _refreshKey, value: refreshToken);

  Future<StoredSession?> read() async {
    try {
      final refresh = await _storage.read(key: _refreshKey);
      final role = await _storage.read(key: _roleKey);
      final id = await _storage.read(key: _idKey);
      final name = await _storage.read(key: _nameKey);
      if (refresh == null || role == null || id == null) return null;
      return StoredSession(
        refreshToken: refresh,
        role: role,
        id: id,
        name: name ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _roleKey);
    await _storage.delete(key: _idKey);
    await _storage.delete(key: _nameKey);
  }
}
