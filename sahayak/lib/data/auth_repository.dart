import 'dart:async';

import '../core/errors/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/services/analytics_service.dart';
import '../core/storage/session_store.dart';
import 'models.dart';

/// Talks to the auth-service through the gateway. Stores JWTs in [AuthTokenManager]
/// and persists the refresh token through [SessionStore] so sign-in survives restarts.
class AuthRepository {
  AuthRepository(this._api, this._tokens, this._store);

  final ApiClient _api;
  final AuthTokenManager _tokens;
  final SessionStore _store;

  Future<bool>? _pendingRefresh;

  Future<Session> login({
    required String email,
    required String password,
    required bool isSahayak,
  }) async {
    final res = await _api.post(
      ApiEndpoints.login,
      body: {
        'email': email,
        'password': password,
        'role': isSahayak ? 'SAHAYAK' : 'CUSTOMER',
      },
    );
    final session = _startSession(
      res['data'] as Map<String, dynamic>,
      isSahayak ? UserRole.partner : UserRole.customer,
    );
    unawaited(
      AnalyticsService.logLogin(
        isSahayak ? 'partner_password' : 'customer_password',
      ),
    );
    return session;
  }

  /// Signs in with a Google ID token. Partners pending approval still get a
  /// session; the app keeps them out of going-online until they are approved.
  Future<Session> signInWithGoogle({
    required String idToken,
    required bool isSahayak,
  }) async {
    final res = await _api.post(
      ApiEndpoints.googleSignIn,
      body: {'idToken': idToken, 'role': isSahayak ? 'SAHAYAK' : 'CUSTOMER'},
    );
    final session = _startSession(
      res['data'] as Map<String, dynamic>,
      isSahayak ? UserRole.partner : UserRole.customer,
    );
    unawaited(
      AnalyticsService.logLogin(
        isSahayak ? 'partner_google' : 'customer_google',
      ),
    );
    return session;
  }

  Future<Session> registerCustomer({
    required String name,
    required String mobile,
    required String email,
    required String password,
    required String dateOfBirth,
    required bool termsAccepted,
    required String phoneToken,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    final res = await _api.post(
      ApiEndpoints.registerCustomer,
      body: {
        'name': name,
        'mobile': mobile,
        'email': email,
        'password': password,
        'dateOfBirth': dateOfBirth,
        'termsAccepted': termsAccepted,
        'phoneToken': phoneToken,
        if (address != null && address.isNotEmpty) 'address': address,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    final session = _startSession(
      res['data'] as Map<String, dynamic>,
      UserRole.customer,
    );
    unawaited(AnalyticsService.logSignUp('customer'));
    return session;
  }

  /// Restores a saved session at launch. Returns null when there is nothing
  /// valid to restore. Network failures keep the saved identity so the app
  /// still opens offline; only a rejected refresh token signs the user out.
  Future<Session?> restoreSession() async {
    StoredSession? stored;
    try {
      stored = await _store.read();
    } catch (_) {
      return null;
    }
    if (stored == null) return null;
    final role = stored.role == 'partner'
        ? UserRole.partner
        : UserRole.customer;
    final fallback = Session(role: role, name: stored.name, id: stored.id);
    _tokens.setTokens(accessToken: '', refreshToken: stored.refreshToken);
    try {
      final refreshed = await _refreshTokens();
      if (!refreshed) return null;
      return await _loadProfile(role, fallback);
    } on AuthException {
      await clearSession();
      return null;
    } on NetworkException {
      return fallback;
    } on ServerException {
      return fallback;
    }
  }

  /// Fails with a conflict when the number already has an account, before any SMS is sent.
  Future<void> checkMobileAvailable(String mobile) async {
    await _api.post(ApiEndpoints.checkMobile, body: {'mobile': mobile});
  }

  /// [phoneToken] is the Firebase ID token proving the user owns the registered mobile.
  Future<void> resetPassword({
    required String phoneToken,
    required String newPassword,
  }) async {
    await _api.post(
      ApiEndpoints.resetPassword,
      body: {'phoneToken': phoneToken, 'newPassword': newPassword},
    );
  }

  /// Sends a one-time code to [mobile] for completing the profile.
  Future<void> sendMobileOtp(String mobile) async {
    await _api.post(ApiEndpoints.mobileChangeOtp, body: {'mobile': mobile});
  }

  /// Uploads the Sahayak ID proof and returns the reference to store on the profile.
  Future<String> uploadIdProof(String filePath) async {
    final res = await _api.postFile(
      ApiEndpoints.profileDocuments,
      filePath: filePath,
    );
    return (res['data'] as Map<String, dynamic>)['reference'] as String;
  }

  /// Finishes a Google-created account. Everyone needs mobile, OTP, date of
  /// birth and accepted terms; Sahayaks also need category and location.
  Future<Session> completeProfile({
    required UserRole role,
    required String mobile,
    required String otp,
    required String dateOfBirth,
    String? address,
    double? latitude,
    double? longitude,
    String? categoryId,
    String? shopName,
    String? idProofUrl,
    bool termsAccepted = false,
  }) async {
    final res = await _api.post(
      ApiEndpoints.profileComplete,
      body: {
        'mobile': mobile,
        'code': otp,
        'dateOfBirth': dateOfBirth,
        if (address != null && address.isNotEmpty) 'address': address,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (categoryId != null) 'categoryId': categoryId,
        if (shopName != null && shopName.isNotEmpty) 'shopName': shopName,
        if (idProofUrl != null) 'idProofUrl': idProofUrl,
        'termsAccepted': termsAccepted,
      },
    );
    return _sessionFromUser(res['data'] as Map<String, dynamic>, role);
  }

  /// Re-reads the account from the server. Refreshing first makes the access
  /// token pick up a newer admin approval.
  Future<Session> refreshAccountStatus(Session current) async {
    final role = current.role;
    final refreshed = await refreshAccessToken();
    if (!refreshed) throw const AuthException('Please sign in again.');
    return _loadProfile(role, current);
  }

  Future<Session> _loadProfile(UserRole role, Session fallback) async {
    try {
      final res = await _api.get(ApiEndpoints.profile);
      return _sessionFromUser(res['data'] as Map<String, dynamic>, role);
    } on NetworkException {
      return fallback;
    } on ServerException {
      return fallback;
    }
  }

  /// Refreshes the access token. Concurrent callers share one request because
  /// refresh tokens rotate; a second parallel refresh would invalidate the first.
  Future<bool> refreshAccessToken() {
    return _pendingRefresh ??= _refreshTokens().whenComplete(() {
      _pendingRefresh = null;
    });
  }

  Future<bool> _refreshTokens() async {
    final current = _tokens.refreshToken;
    if (current == null || current.isEmpty) return false;
    final res = await _api.post(
      ApiEndpoints.refreshToken,
      body: {'refreshToken': current},
    );
    final data = res['data'] as Map<String, dynamic>;
    _tokens.setTokens(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String?,
    );
    final newRefresh = data['refreshToken'] as String?;
    if (newRefresh != null) await _store.updateRefreshToken(newRefresh);
    return true;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.post(
      ApiEndpoints.changePassword,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  /// Schedules account deletion and returns the date it takes effect.
  Future<String?> requestAccountDeletion() async {
    final res = await _api.post(ApiEndpoints.accountDeletion);
    final data = res['data'] as Map<String, dynamic>?;
    return data?['scheduledFor'] as String?;
  }

  /// Returns the signed-in user's personal data as a JSON-ready map.
  Future<Map<String, dynamic>> exportMyData() async {
    final res = await _api.get(ApiEndpoints.accountExport);
    return (res['data'] as Map<String, dynamic>?) ?? {};
  }

  /// An empty [name] clears the nominee.
  Future<void> updateNominee({
    required String name,
    String? relation,
    String? mobile,
  }) async {
    await _api.put(
      ApiEndpoints.accountNominee,
      body: {'name': name, 'relation': relation, 'mobile': mobile},
    );
  }

  /// [type] is one of GRIEVANCE, CORRECTION, ACCESS or OTHER.
  Future<void> submitPrivacyRequest({
    required String type,
    required String message,
  }) async {
    await _api.post(
      ApiEndpoints.privacyRequests,
      body: {'type': type, 'message': message},
    );
  }

  Future<void> clearSession() async {
    _tokens.clear();
    await _store.clear();
  }

  Session _startSession(Map<String, dynamic> auth, UserRole role) {
    final refresh = auth['refreshToken'] as String?;
    _tokens.setTokens(
      accessToken: auth['accessToken'] as String,
      refreshToken: refresh,
    );
    final session = _sessionFromUser(
      auth['user'] as Map<String, dynamic>,
      role,
    );
    if (refresh != null) {
      unawaited(
        _store.save(
          StoredSession(
            refreshToken: refresh,
            role: role == UserRole.partner ? 'partner' : 'customer',
            id: session.id,
            name: session.name,
          ),
        ),
      );
    }
    return session;
  }

  Session _sessionFromUser(Map<String, dynamic> user, UserRole role) {
    return Session(
      role: role,
      name: user['name'] as String,
      id: user['id'] as String,
      profileComplete: user['profileComplete'] as bool? ?? true,
      approved:
          role != UserRole.partner ||
          (user['approvalStatus'] as String? ?? 'APPROVED') == 'APPROVED',
    );
  }
}
