/// Why a named promotional offer was not applied, as
/// `PromotionalOfferException.reason` reports it.
enum PromotionalOfferRefusal {
  /// The store has no promotional offers (Google Play).
  unsupported,

  /// The product being bought has no promotional offer of that identifier.
  notFound,

  /// The store says this customer may not take the offer. Apple allows one only
  /// to somebody with an existing or expired subscription in the app.
  ineligible,
}
