import 'package:flutter_test/flutter_test.dart';
import 'package:magic_payments/magic_payments.dart';

void main() {
  group('BillingErrorCode', () {
    test('names every failure a billing screen can tell the customer apart', () {
      // Pinned as the whole list: a caller switches on these exhaustively, with
      // no default, so a member added or removed stops their build and ships
      // only in a major release. A new reason inside one is a subtype of
      // BillingException, as PromotionalOfferException is.
      expect(BillingErrorCode.values, const [
        BillingErrorCode.notConfigured,
        BillingErrorCode.notIdentified,
        BillingErrorCode.identityMismatch,
        BillingErrorCode.managedElsewhere,
        BillingErrorCode.unmappedActiveProduct,
        BillingErrorCode.productUnavailable,
        BillingErrorCode.pending,
        BillingErrorCode.receiptInUse,
        BillingErrorCode.alreadyOwned,
        BillingErrorCode.paymentDeclined,
        BillingErrorCode.paymentRequiresAction,
        BillingErrorCode.network,
        BillingErrorCode.store,
        BillingErrorCode.unknown,
      ]);
    });
  });
}
