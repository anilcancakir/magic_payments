import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:magic/magic.dart' show MagicPlatform;

import '../contracts/store_billing_service.dart';
import '../enums/manage_via.dart';
import 'revenuecat_store_service.dart';

/// Resolves the STORE rail for the device this build is running on, or `null`
/// where that device has no store.
///
/// ## Why a RUNTIME check lives here, of all places
///
/// The conditional import in `billing_service_factory.dart` cannot separate
/// these platforms. `dart.library.io` is true on iOS, Android, macOS, Windows
/// and Linux, and only iOS, Android and a Mac App Store build can sell, so ONE
/// compiled artifact serves all five and the io arm cannot hand a RevenueCat
/// driver back unconditionally. A desktop build that did would offer a purchase
/// affordance whose only behaviour is to fail.
///
/// So this is the exception the package's own rule names rather than a break of
/// it: what a given build is CAPABLE of is answered by which implementation a
/// factory returns, and this file is that factory. The other axis, WHERE a
/// subscription is managed, is not asked here at all: that answer is the
/// entitlement's `manage_via`, because a subscription bought on an iPhone is
/// still managed in the App Store when the customer opens the web app.
///
/// `null` is the answer a caller acts on, and never a throwing stub: a build
/// with no store does not render an upgrade button rather than rendering one
/// that refuses when tapped.
///
/// ```dart
/// StoreBillingService? createStoreBillingService() => createStoreRail();
/// ```
///
/// The same device answer also names WHICH store the rail sells through, and it
/// is handed to the driver here so the driver itself never asks the platform.
///
/// tvOS reports iOS to `dart:io`, yet `purchases_flutter` ships no tvOS half,
/// so it is asked first and answers `null` like any other device without a
/// store.
///
/// macOS alone does not answer it: StoreKit sells only in a build the App Store
/// installed, so a Mac build gets the rail when [hasAppStoreReceipt] finds the
/// receipt, and `null` when it was distributed any other way.
///
/// [isTvOS], [isIOS], [isAndroid] and [isMacAppStore] exist for tests, so every
/// answer is reachable from a host that is neither a phone nor a browser: a
/// `flutter test` run is always on a desktop, so without them only the `null`
/// branch could ever be exercised. [isTvOS] defaults to
/// `MagicPlatform.isTvOS`.
StoreBillingService? createStoreRail({
  bool? isTvOS,
  bool? isIOS,
  bool? isAndroid,
  bool? isMacAppStore,
}) {
  if (isTvOS ?? MagicPlatform.isTvOS) {
    return null;
  }
  if (isIOS ?? Platform.isIOS) {
    return RevenueCatStoreService(store: ManageVia.appStore);
  }
  if (isAndroid ?? Platform.isAndroid) {
    return RevenueCatStoreService(store: ManageVia.playStore);
  }
  if (isMacAppStore ??
      (Platform.isMacOS && hasAppStoreReceipt(Platform.resolvedExecutable))) {
    return RevenueCatStoreService(store: ManageVia.appStore);
  }

  return null;
}

/// Whether the Mac app bundle holding [executable] carries an App Store
/// receipt, at `Contents/_MASReceipt/receipt`.
///
/// The App Store and TestFlight write it when they install the app. A Developer
/// ID build and one run from Xcode or `flutter run` start without it. The file
/// is looked for and not validated: it decides whether a purchase is offered,
/// never what a customer is entitled to.
@visibleForTesting
bool hasAppStoreReceipt(String executable) {
  final String contents = File(executable).parent.parent.path;

  return File('$contents/_MASReceipt/receipt').existsSync();
}
