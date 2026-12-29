/// How a promotional discount is charged, which decides the sentence a screen
/// writes around its price.
enum StoreDiscountPaymentMode {
  /// Nothing is charged for the discount's periods.
  freeTrial,

  /// The discounted price is charged once every period, for each of them:
  /// "X a month for three months". An up-front discount lasting exactly one
  /// billing period is the same charge and reads as this mode too.
  payAsYouGo,

  /// The discounted price is charged once, for the whole duration: "X for six
  /// months".
  payUpFront,
}
