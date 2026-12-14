import 'package:purchases_flutter/purchases_flutter.dart';

import '../core/config.dart';

/// Plans through Google Play, via RevenueCat. The plan itself is switched on by the
/// SERVER when RevenueCat's webhook arrives; the app just starts the purchase.
class Billing {
  Billing._();
  static final I = Billing._();
  bool _configured = false;

  bool get available => _configured;

  Future<void> init(String userId) async {
    if (AppConfig.revenueCatKey.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(AppConfig.revenueCatKey)..appUserID = userId);
      _configured = true;
    } catch (_) {
      _configured = false;
    }
  }

  /// Weekly and monthly packages from the "current" offering in RevenueCat.
  Future<List<Package>> packages() async {
    if (!_configured) return const [];
    final offerings = await Purchases.getOfferings();
    final pk = offerings.current?.availablePackages ?? const <Package>[];
    final order = {PackageType.weekly: 0, PackageType.monthly: 1};
    return [...pk]..sort((a, b) => (order[a.packageType] ?? 9).compareTo(order[b.packageType] ?? 9));
  }

  /// Returns true when Google Play confirmed the purchase.
  Future<bool> buy(Package p) async {
    try {
      final result = await Purchases.purchase(PurchaseParams.package(p));
      return result.customerInfo.entitlements.active.containsKey(AppConfig.entitlementId);
    } on PurchasesError catch (e) {
      if (e.code == PurchasesErrorCode.purchaseCancelledError) return false;
      rethrow;
    }
  }

  Future<bool> restore() async {
    if (!_configured) return false;
    final info = await Purchases.restorePurchases();
    return info.entitlements.active.containsKey(AppConfig.entitlementId);
  }
}
