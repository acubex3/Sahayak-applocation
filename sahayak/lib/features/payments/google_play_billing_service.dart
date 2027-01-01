import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class PlayBillingException implements Exception {
  const PlayBillingException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GooglePlayBillingService {
  GooglePlayBillingService({InAppPurchase? store})
    : _store = store ?? InAppPurchase.instance;

  static final GooglePlayBillingService instance = GooglePlayBillingService();

  static const _productIds = <String, String>{
    'SUBSCRIPTION:WEEKLY': 'sahayak_partner_weekly',
    'SUBSCRIPTION:MONTHLY': 'sahayak_partner_monthly',
    'SUBSCRIPTION:SINGLE': 'sahayak_partner_single',
    'LIVE_WORK_POST_SUBSCRIPTION:WEEKLY': 'sahayak_live_work_post_weekly',
    'LIVE_WORK_POST_SUBSCRIPTION:MONTHLY': 'sahayak_live_work_post_monthly',
    'LIVE_WORK_POST_SUBSCRIPTION:SINGLE': 'sahayak_live_work_post_single',
    'LIVE_WORK_ACCEPT_SUBSCRIPTION:WEEKLY': 'sahayak_live_work_accept_weekly',
    'LIVE_WORK_ACCEPT_SUBSCRIPTION:MONTHLY': 'sahayak_live_work_accept_monthly',
    'LIVE_WORK_ACCEPT_SUBSCRIPTION:SINGLE': 'sahayak_live_work_accept_single',
  };

  final InAppPurchase _store;
  bool _purchaseInProgress = false;

  static String productIdFor(String purpose, String planType) {
    final productId = _productIds['$purpose:$planType'];
    if (productId == null) {
      throw FormatException('Unsupported Google Play plan: $purpose/$planType');
    }
    return productId;
  }

  Future<Map<String, ProductDetails>> queryProducts(
    Set<String> productIds,
  ) async {
    _requireAndroid();
    try {
      final response = await _queryAvailableProducts(
        productIds,
      ).timeout(const Duration(seconds: 8));
      if (response.error != null) {
        throw PlayBillingException(
          response.error!.message.isEmpty
              ? 'Could not load Google Play plan prices.'
              : response.error!.message,
        );
      }
      return {
        for (final product in response.productDetails) product.id: product,
      };
    } on PlatformException catch (error) {
      throw PlayBillingException(
        error.message ?? 'Could not load Google Play plan prices.',
      );
    } on MissingPluginException {
      throw const PlayBillingException(
        'Google Play billing is unavailable on this device.',
      );
    } on TimeoutException {
      throw const PlayBillingException(
        'Google Play billing did not respond. Please try again.',
      );
    }
  }

  Future<ProductDetailsResponse> _queryAvailableProducts(
    Set<String> productIds,
  ) async {
    if (!await _store.isAvailable()) {
      throw const PlayBillingException('Google Play billing is unavailable.');
    }
    return _store.queryProductDetails(productIds);
  }

  Future<PurchaseDetails?> purchaseProduct(String productId) async {
    _requireAndroid();
    if (_purchaseInProgress) {
      throw const PlayBillingException(
        'Another purchase is already in progress.',
      );
    }
    _purchaseInProgress = true;
    StreamSubscription<List<PurchaseDetails>>? subscription;
    try {
      final products = await queryProducts({productId});
      final product = products[productId];
      if (product == null) {
        throw const PlayBillingException(
          'This plan is not configured in Google Play yet.',
        );
      }

      final result = Completer<PurchaseDetails?>();
      subscription = _store.purchaseStream.listen(
        (purchases) {
          for (final purchase in purchases.where(
            (item) => item.productID == productId,
          )) {
            if (result.isCompleted) continue;
            switch (purchase.status) {
              case PurchaseStatus.pending:
                break;
              case PurchaseStatus.purchased:
              case PurchaseStatus.restored:
                result.complete(purchase);
              case PurchaseStatus.canceled:
                result.complete(null);
              case PurchaseStatus.error:
                result.completeError(
                  PlayBillingException(
                    purchase.error?.message ??
                        'Google Play could not complete the purchase.',
                  ),
                );
            }
          }
        },
        onError: (Object error) {
          if (!result.isCompleted) {
            result.completeError(
              PlayBillingException('Google Play purchase failed: $error'),
            );
          }
        },
      );

      final started = await _store.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
        autoConsume: false,
      );
      if (!started) {
        throw const PlayBillingException(
          'Google Play did not start the purchase.',
        );
      }
      final purchase = await result.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => throw const PlayBillingException(
          'Purchase is still pending. Check your plan access before trying again.',
        ),
      );
      if (purchase != null &&
          purchase.verificationData.serverVerificationData.trim().isEmpty) {
        throw const PlayBillingException(
          'Google Play returned incomplete purchase details.',
        );
      }
      return purchase;
    } on PlatformException catch (error) {
      throw PlayBillingException(
        error.message ?? 'Google Play purchase could not be completed.',
      );
    } on MissingPluginException {
      throw const PlayBillingException(
        'Google Play billing is unavailable on this device.',
      );
    } finally {
      await subscription?.cancel();
      _purchaseInProgress = false;
    }
  }

  static void _requireAndroid() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw const PlayBillingException(
        'Google Play billing is available only in the Android app.',
      );
    }
  }
}

final googlePlayBillingServiceProvider = Provider<GooglePlayBillingService>(
  (ref) => GooglePlayBillingService.instance,
);
