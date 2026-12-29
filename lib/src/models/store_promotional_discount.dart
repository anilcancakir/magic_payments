import 'package:flutter/foundation.dart';

import '../enums/store_discount_payment_mode.dart';

/// One promotional offer of a subscription, as the App Store prices it for this
/// storefront.
///
/// That a product HAS the discount says nothing about who may take it: the
/// app's backend decides who is offered it, and the store refuses the purchase
/// of somebody it does not consider eligible.
@immutable
class StorePromotionalDiscount {
  /// Creates a [StorePromotionalDiscount].
  const StorePromotionalDiscount({
    required this.identifier,
    required this.priceString,
    required this.price,
    required this.period,
    required this.cycles,
    required this.paymentMode,
  });

  /// The offer identifier set in App Store Connect, which `purchase` takes as
  /// `promotionalOfferId`.
  final String identifier;

  /// The discounted price formatted by the store, ready to render.
  final String priceString;

  /// The discounted price as a number in the product's currency, for
  /// arithmetic; not for display.
  final double price;

  /// The ISO 8601 length of ONE discounted period (`'P1M'`).
  final String period;

  /// How many [period]s the discount lasts before the full price applies.
  final int cycles;

  /// How [price] is charged. The SDK reports no payment mode, so this is
  /// derived: a zero price is free; a discount with more than one cycle, or one
  /// [period] as long as the billing period, is pay as you go; any other is
  /// paid up front.
  final StoreDiscountPaymentMode paymentMode;
}
