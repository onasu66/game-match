import 'package:flutter/foundation.dart';

/// App Store Guideline 3.1.1: digital goods (points / premium) must use IAP
/// on iOS. Stripe Checkout is for Web / non-iOS when the API enables Stripe.
bool get allowExternalStripeCheckout {
  if (kIsWeb) return true;
  return defaultTargetPlatform != TargetPlatform.iOS;
}

/// Mock purchase UI is hidden on all Release / Profile builds (Store / TestFlight).
/// Debug builds still show it for local testing when the API allows mock purchase.
bool get allowMockPurchaseUi => !kReleaseMode;

bool get isIosStoreBillingRestricted {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.iOS;
}
