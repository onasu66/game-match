import 'package:flutter/foundation.dart';

/// App Store Guideline 3.1.1: digital goods (points / premium) must use IAP
/// on iOS. Stripe Checkout and mock purchase are for Web / non-iOS or local debug.
bool get allowExternalStripeCheckout {
  if (kIsWeb) return true;
  return defaultTargetPlatform != TargetPlatform.iOS;
}

/// Mock purchase UI is hidden on iOS release/profile (TestFlight / App Store).
/// Debug on a simulator/device still shows it for local testing.
bool get allowMockPurchaseUi {
  if (kIsWeb) return true;
  if (defaultTargetPlatform != TargetPlatform.iOS) return true;
  return !kReleaseMode;
}

bool get isIosStoreBillingRestricted {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.iOS;
}
