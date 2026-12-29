import 'package:flutter/foundation.dart';

import 'store_promotional_discount.dart';

/// One store product as the STORE prices it for this customer.
///
/// A store build has to show the store's own localized price, not the vendor
/// catalogue's figure: the store decides the currency, the tax and the
/// rounding, and App Review rejects a screen whose price disagrees with the
/// purchase sheet. So this carries the store's answer verbatim.
///
/// Plain fields mirroring the store SDK's product, rather than the SDK type
/// itself, so the contract that returns it does not import a vendor package.
@immutable
class StoreProductOffer {
  /// Creates a [StoreProductOffer].
  const StoreProductOffer({
    required this.priceString,
    required this.currencyCode,
    required this.price,
    this.pricePerMonthString,
    this.subscriptionPeriod,
    this.introPrice,
    this.introPriceString,
    this.introPeriod,
    this.introCycles,
    this.introEligible = false,
    this.promotionalDiscounts = const <StorePromotionalDiscount>[],
  });

  /// The price formatted by the store for the customer's locale and currency,
  /// ready to render (`'₺349,99'`). Render this, never a figure built from
  /// [price].
  final String priceString;

  /// The ISO 4217 code of the currency [price] is in (`'TRY'`).
  final String currencyCode;

  /// The price as a number in [currencyCode]'s major unit, for arithmetic such
  /// as a savings figure; not for display.
  final double price;

  /// What the price comes to a month, formatted by the store SDK
  /// (`'₺108,33'`), ready to render beside a quarterly or annual price. `null`
  /// when the SDK gives none, as for a product that is not a subscription:
  /// leave the figure out then, never build one from [price].
  final String? pricePerMonthString;

  /// The ISO 8601 billing period of a subscription (`'P1M'`, `'P3M'`, `'P1Y'`), or
  /// `null` for a product that does not renew.
  final String? subscriptionPeriod;

  /// The introductory price as a number, or `null` when the product has no
  /// introductory offer.
  final double? introPrice;

  /// The introductory price formatted by the store, or `null` when the product
  /// has no introductory offer.
  final String? introPriceString;

  /// The ISO 8601 length of ONE introductory period (`'P1W'`), or `null` when
  /// the product has no introductory offer.
  final String? introPeriod;

  /// How many [introPeriod]s the introductory price lasts before [price]
  /// applies, or `null` when the product has no introductory offer. On Google
  /// Play, a free trial followed by an introductory price reports only the
  /// trial.
  final int? introCycles;

  /// Whether the store says THIS customer may take the introductory offer.
  ///
  /// `true` only on the store's own confirmation, so a caller shows intro copy
  /// ("free for 14 days, then ...") only when it is `true` and the plain price
  /// otherwise: an unknown answer, a failed read and an ineligible customer all
  /// read `false`, because promising a trial the customer cannot get misleads
  /// them. Having an [introPrice] says the product HAS an offer, not that this
  /// customer may take it.
  final bool introEligible;

  /// The product's promotional offers, in the store's order. Empty where the
  /// store has none, and always empty on Google Play.
  final List<StorePromotionalDiscount> promotionalDiscounts;
}
