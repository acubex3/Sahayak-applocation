import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/core/network/api_client.dart';
import 'package:sahayak/data/app_data_providers.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/data/signup.dart';

class _SignupApi extends ApiClient {
  _SignupApi({this.failUpload = false}) : super(tokenManager: AuthTokenManager());

  final bool failUpload;
  Map<String, dynamic>? registration;
  String? uploadToken;
  String? uploadedPath;

  @override
  Future<Map<String, dynamic>> post(String path,
      {Map<String, dynamic>? body, String? idempotencyKey}) async {
    registration = body;
    return {
      'data': {
        'accessToken': 'registration-token',
        'user': {'id': '12345678-0000-0000-0000-000000000000'},
      }
    };
  }

  @override
  Future<Map<String, dynamic>> postFile(String path,
      {required String filePath,
      String fileField = 'file',
      Map<String, String> fields = const {},
      String? accessToken,
      bool retried = false}) async {
    uploadToken = accessToken;
    uploadedPath = filePath;
    if (failUpload) throw const NetworkException();
    return {'data': {'photoUrl': '/uploads/photo.jpg'}};
  }
}

class _ProfileApi extends ApiClient {
  _ProfileApi() : super(tokenManager: AuthTokenManager(), baseUrl: 'https://example.test/api/v1');

  @override
  Future<Map<String, dynamic>> get(String path,
          {Map<String, String>? queryParams}) async =>
      {
        'data': {
          'id': 'partner-id',
          'name': 'Partner',
          'address': 'Optional business address',
          'latitude': 12.9,
          'longitude': 77.5,
          'photoUrl': '/uploads/photo.jpg',
        }
      };
}

void main() {
  final draft = PartnerSignupDraft(
    fullName: 'Partner',
    mobile: '9876543210',
    email: 'partner@example.test',
    photoPath: 'photo.jpg',
    categoryId: 'electrician',
    locationLabel: 'Detected location',
    latitude: 12.9,
    longitude: 77.5,
    dateOfBirth: DateTime(1990),
    termsAccepted: true,
  );

  test('registration uploads the selected photo and retains detected location',
      () async {
    final api = _SignupApi();
    addTearDown(api.close);
    final result = await ApiSignupRepository(api).registerPartner(draft, 'password', phoneToken: 'token');
    expect(api.registration?['address'], 'Detected location');
    expect(api.uploadedPath, 'photo.jpg');
    expect(api.uploadToken, 'registration-token');
    expect(result.photoUploadFailed, isFalse);
    expect(api.tokenManager.isAuthenticated, isFalse);
  });

  test('photo failure reports created account rather than retrying registration',
      () async {
    final api = _SignupApi(failUpload: true);
    addTearDown(api.close);
    final result = await ApiSignupRepository(api).registerPartner(draft, 'password', phoneToken: 'token');
    expect(result.status, RegistrationStatus.pendingApproval);
    expect(result.photoUploadFailed, isTrue);
  });

  test('existing partner profile displays stored coordinates and photo URL',
      () async {
    final api = _ProfileApi();
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWith((ref) => api),
    ]);
    addTearDown(api.close);
    addTearDown(container.dispose);
    final profile = await container.read(sahayakProfileProvider.future);
    expect(profile.locationLabel, 'Current location (12.9000, 77.5000)');
    expect(profile.photoPath, startsWith('https://example.test/api/v1/auth/partners/partner-id/photo'));
  });

  test('multipart photo uses registration token and image content type', () async {
    final directory = await Directory.systemTemp.createTemp('sahayak-photo-test-');
    final photo = File('${directory.path}${Platform.pathSeparator}photo.jpg');
    await photo.writeAsBytes([1, 2, 3]);
    addTearDown(() async {
      await photo.delete();
      await directory.delete();
    });
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer registration-token');
      expect(request.body.toLowerCase(), contains('content-type: image/jpeg'));
      return http.Response('{"data":{}}', 200);
    });
    final api = ApiClient(tokenManager: AuthTokenManager(), httpClient: client);
    addTearDown(api.close);
    await api.postFile('/profile/photo',
        filePath: photo.path, accessToken: 'registration-token');
  });
}
