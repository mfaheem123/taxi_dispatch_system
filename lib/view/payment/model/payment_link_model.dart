class PaymentLinkModel {
  bool? status;
  String? url;
  String? stripeCustomerId;
  dynamic paymentIntent;

  PaymentLinkModel({
    this.status,
    this.url,
    this.stripeCustomerId,
    this.paymentIntent,
  });

  factory PaymentLinkModel.fromJson(Map<String, dynamic> json) =>
      PaymentLinkModel(
        status: json["status"] == true || json["status"]?.toString() == "true",
        url: json["url"]?.toString(),
        stripeCustomerId: json["stripe_customer_id"]?.toString(),
        paymentIntent: json["payment_intent"],
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "url": url,
        "stripe_customer_id": stripeCustomerId,
        "payment_intent": paymentIntent,
      };
}
