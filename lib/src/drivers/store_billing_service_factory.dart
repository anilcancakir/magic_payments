import 'dart:io' show File, Platform;

import 'package:magic/magic.dart' show MagicPlatform;

import '../contracts/store_billing_service.dart';
import '../enums/manage_via.dart';
import 'revenuecat_store_service.dart';

/// Whether this build declares itself a Mac App Store build, through
/// `--dart-define=MAGIC_PAYMENTS_MAC_APP_STORE=true`.
const bool _declaredMacAppStore = bool.fromEnvironment(
  'MAGIC_PAYMENTS_MAC_APP_STORE',
);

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
/// macOS alone does not answer it, because one Mac build can reach a customer
/// through the App Store and another outside it. This package gives a Mac build
/// the rail when its bundle carries an App Store receipt, or when the build
/// declares itself with `--dart-define=MAGIC_PAYMENTS_MAC_APP_STORE=true`. The
/// declaration is for a store build that starts without a receipt, which would
/// otherwise look like one distributed another way.
///
/// Every parameter exists for tests, so every answer is reachable from a host
/// that is neither a phone nor a browser: a `flutter test` run is always on a
/// desktop, so without them only the `null` branch could ever be exercised.
/// Each defaults to what the running build answers, [isTvOS] through
/// `MagicPlatform.isTvOS` and [executable] through
/// `Platform.resolvedExecutable`.
StoreBillingService? createStoreRail({
  bool? isTvOS,
  bool? isIOS,
  bool? isAndroid,
  bool? isMacOS,
  String? executable,
  bool? isDeclaredMacAppStore,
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
  if ((isMacOS ?? Platform.isMacOS) &&
      ((isDeclaredMacAppStore ?? _declaredMacAppStore) ||
          _hasAppStoreReceipt(executable ?? Platform.resolvedExecutable))) {
    return RevenueCatStoreService(store: ManageVia.appStore);
  }

  return null;
}

/// Whether the Mac app bundle holding [executable] carries an App Store
/// receipt, at `Contents/_MASReceipt/receipt`.
///
/// A Developer ID build and one run from Xcode or `flutter run` start without
/// it. The file is looked for and not validated: it decides whether a purchase
/// is offered, never what a customer is entitled to.
bool _hasAppStoreReceipt(String executable) {
  final String contents = File(executable).parent.parent.path;

  return File('$contents/_MASReceipt/receipt').existsSync();
}
