import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import 'models.dart';

/// Talks to the auth-service through the gateway. Stores JWTs in [AuthTokenManager].
class AuthRepository {
  AuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final AuthTokenManager _tokens;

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
    return _startSession(
      res['data'] as Map<String, dynamic>,
      isSahayak ? UserRole.partner : UserRole.customer,
    );
  }

  Future<Session> registerCustomer({
    required String name,
    required String mobile,
    required String email,
    required String password,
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
        if (address != null && address.isNotEmpty) 'address': address,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return _startSession(
      res['data'] as Map<String, dynamic>,
      UserRole.customer,
    );
  }

  Session _startSession(Map<String, dynamic> auth, UserRole role) {
    _tokens.setTokens(
      accessToken: auth['accessToken'] as String,
      refreshToken: auth['refreshToken'] as String?,
    );
    final user = auth['user'] as Map<String, dynamic>;
    return Session(
      role: role,
      name: user['name'] as String,
      id: user['id'] as String,
    );
  }
}
