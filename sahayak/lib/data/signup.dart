import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exceptions.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/validators/validators.dart';
import 'providers.dart';

/// Data collected across the three Sahayak signup steps.
/// The password is NOT kept here; it only lives in the last screen's field.
class PartnerSignupDraft {
  const PartnerSignupDraft({
    this.fullName = '',
    this.mobile = '',
    this.email = '',
    this.photoPath,
    this.categoryId = '',
    this.shopName = '',
    this.businessAddress = '',
    this.locationLabel = '',
    this.latitude,
    this.longitude,
    this.idProofPath,
    this.idProofName,
    this.idProofSize,
    this.dateOfBirth,
    this.termsAccepted = false,
    this.phoneToken,
    this.verifiedMobile,
  });

  final String fullName;
  final String mobile;
  final String email;
  final String? photoPath;
  final String categoryId;
  final String shopName;
  final String businessAddress;
  final String locationLabel;
  final double? latitude;
  final double? longitude;
  final String? idProofPath;
  final String? idProofName;
  final int? idProofSize;
  final DateTime? dateOfBirth;
  final bool termsAccepted;

  /// Firebase token proving [verifiedMobile] (10-digit) was confirmed by OTP.
  final String? phoneToken;
  final String? verifiedMobile;

  bool get phoneVerified =>
      phoneToken != null && verifiedMobile != null && verifiedMobile == normalizedMobile;

  bool get isEmpty =>
      fullName.isEmpty &&
      mobile.isEmpty &&
      email.isEmpty &&
      photoPath == null &&
      shopName.isEmpty &&
      businessAddress.isEmpty &&
      idProofPath == null;

  /// 10-digit number sent to the backend (backend must validate again).
  String? get normalizedMobile => Validators.normalizeIndianMobile(mobile);

  PartnerSignupDraft copyWith({
    String? fullName,
    String? mobile,
    String? email,
    String? photoPath,
    bool clearPhoto = false,
    String? categoryId,
    String? shopName,
    String? businessAddress,
    String? locationLabel,
    double? latitude,
    double? longitude,
    String? idProofPath,
    String? idProofName,
    int? idProofSize,
    bool clearIdProof = false,
    DateTime? dateOfBirth,
    bool? termsAccepted,
    String? phoneToken,
    String? verifiedMobile,
    bool clearPhoneToken = false,
  }) => PartnerSignupDraft(
    phoneToken: clearPhoneToken ? null : (phoneToken ?? this.phoneToken),
    verifiedMobile: clearPhoneToken ? null : (verifiedMobile ?? this.verifiedMobile),
    fullName: fullName ?? this.fullName,
    mobile: mobile ?? this.mobile,
    email: email ?? this.email,
    photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
    categoryId: categoryId ?? this.categoryId,
    shopName: shopName ?? this.shopName,
    businessAddress: businessAddress ?? this.businessAddress,
    locationLabel: locationLabel ?? this.locationLabel,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    idProofPath: clearIdProof ? null : (idProofPath ?? this.idProofPath),
    idProofName: clearIdProof ? null : (idProofName ?? this.idProofName),
    idProofSize: clearIdProof ? null : (idProofSize ?? this.idProofSize),
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    termsAccepted: termsAccepted ?? this.termsAccepted,
  );
}

class PartnerSignupNotifier extends Notifier<PartnerSignupDraft> {
  @override
  PartnerSignupDraft build() => const PartnerSignupDraft();

  void update(PartnerSignupDraft Function(PartnerSignupDraft d) change) =>
      state = change(state);

  void reset() => state = const PartnerSignupDraft();
}

final partnerSignupProvider =
    NotifierProvider<PartnerSignupNotifier, PartnerSignupDraft>(
      PartnerSignupNotifier.new,
    );

enum RegistrationStatus { active, pendingApproval, otpRequired }

class RegistrationResult {
  const RegistrationResult(this.status, this.reference, {this.photoUploadFailed = false});
  final RegistrationStatus status;
  final String reference;
  final bool photoUploadFailed;
}

/// Contract for the signup endpoint. The real implementation must:
/// validate every field again, hash the password, store the photo and ID proof
/// in private storage (never public URLs), and report the account status.
abstract class SignupRepository {
  Future<RegistrationResult> registerPartner(
    PartnerSignupDraft draft,
    String password, {
    required String phoneToken,
    void Function(double progress)? onProgress,
  });
}

/// Posts the partner draft to `/auth/sahayak/register` through the gateway.
/// The returned registration token is used only for the photo upload.
class ApiSignupRepository implements SignupRepository {
  ApiSignupRepository(this._api);

  final ApiClient _api;

  @override
  Future<RegistrationResult> registerPartner(
    PartnerSignupDraft draft,
    String password, {
    required String phoneToken,
    void Function(double progress)? onProgress,
  }) async {
    if (draft.latitude == null || draft.longitude == null) {
      throw const ValidationException('Please detect your shop location.');
    }
    final dob = draft.dateOfBirth;
    if (dob == null) {
      throw const ValidationException('Please enter your date of birth.');
    }
    onProgress?.call(0.3);
    final res = await _api.post(
      ApiEndpoints.registerSahayak,
      body: {
        'name': draft.fullName.trim(),
        'mobile': draft.normalizedMobile ?? draft.mobile.trim(),
        'email': draft.email.trim(),
        'password': password,
        'categoryId': draft.categoryId,
        'shopName': draft.shopName.trim(),
        'address': draft.businessAddress.trim().isNotEmpty
            ? draft.businessAddress.trim()
            : draft.locationLabel.trim(),
        'latitude': draft.latitude,
        'longitude': draft.longitude,
        'dateOfBirth': Validators.formatDate(dob),
        'termsAccepted': draft.termsAccepted,
        'phoneToken': phoneToken,
      },
    );
    final data = res['data'] as Map<String, dynamic>;
    final user = data['user'] as Map<String, dynamic>;
    final id = user['id'] as String;
    var photoUploadFailed = false;
    if (draft.photoPath != null) {
      try {
        await _api.postFile(
          ApiEndpoints.profilePhoto,
          filePath: draft.photoPath!,
          accessToken: data['accessToken'] as String,
        );
      } on AppException {
        photoUploadFailed = true;
      }
    }
    onProgress?.call(1);
    return RegistrationResult(
      RegistrationStatus.pendingApproval,
      'SAH-REG-${id.substring(0, 8).toUpperCase()}',
      photoUploadFailed: photoUploadFailed,
    );
  }
}

final signupRepositoryProvider = Provider<SignupRepository>(
  (ref) => ApiSignupRepository(ref.watch(apiClientProvider)),
);
