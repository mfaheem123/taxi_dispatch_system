import 'package:dashboard_new1/component/text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../component/alert_close_button.dart';
import '../component/color.dart';
import '../component/customButton.dart';
import '../component/textStyle.dart';
import '../view/invoices/controller/account_invoice_controller.dart';

class StripePayment {
  static void show() {
    final InvoiceController controller = Get.isRegistered<InvoiceController>()
        ? Get.find<InvoiceController>()
        : Get.put(InvoiceController());

    final double totalAmount = double.tryParse(
      controller.updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.amount
          ?.toString() ??
          "",
    ) ??
        0.0;

    final String email = controller.updateInvoiceByIdModel?.accountInvoice
        ?.accountInvoice?.account?.email ??
        "";
    final String mobile = controller.updateInvoiceByIdModel?.accountInvoice
        ?.accountInvoice?.account?.mobile ??
        "";
    final amountCtrl = TextEditingController(text: totalAmount.toStringAsFixed(2));
    final mobileCtrl = TextEditingController(text: mobile);
    final emailCtrl = TextEditingController(text: email);
    int stripRadio = 0;
    bool isGeneratingLink = false;
    String? errorMessage;
    String? generatedLink;
    bool isCopied = false;
    bool isSending = false;

    Get.dialog(
      Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        backgroundColor: Colors.transparent,
        child: StatefulBuilder(
          builder: (context, setState) {
            final isSms = stripRadio == 0;

            return Container(
              width: 450,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: DynamicColors.gryClr.withOpacity(0.5),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                    ),
                    child: Row(
                      children: [
                        Text("STRIPE PAYMENT", style: titleDesign()),
                        const Spacer(),
                        const FocusTraversalOrder(
                          order: NumericFocusOrder(999),
                          child: AlertCloseButton(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 1),
                  const SizedBox(height: 15),

                  // Amount and Radio Row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: CustomTextField(
                            controller: amountCtrl,
                            borderRadius: 5,
                            inputFormatters: [UpperCaseTextFormatter()],
                          ),
                        ),
                        const SizedBox(width: 50),
                        Radio<int>(
                          value: 0,
                          groupValue: stripRadio,
                          activeColor: DynamicColors.primaryClr,
                          onChanged: (int? v) {
                            if (v != null) setState(() => stripRadio = v);
                          },
                        ),
                        Text(
                          "SMS",
                          style: outFitRegular(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(width: 10),
                        Radio<int>(
                          value: 1,
                          groupValue: stripRadio,
                          activeColor: DynamicColors.primaryClr,
                          onChanged: (int? v) {
                            if (v != null) setState(() => stripRadio = v);
                          },
                        ),
                        Text(
                          "EMAIL",
                          style: outFitRegular(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  // SMS -> MOBILE field, EMAIL -> EMAIL field + Generate Link + Link Box
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: isSms
                                  ? CustomTextField(
                                key: const ValueKey('sms_field'),
                                controller: mobileCtrl,
                                hintText: "MOBILE",
                                borderRadius: 5,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                              )
                                  : CustomTextField(
                                key: const ValueKey('email_field'),
                                controller: emailCtrl,
                                hintText: "EMAIL",
                                borderRadius: 5,
                                inputFormatters: [UpperCaseTextFormatter()],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: DynamicColors.primaryClr,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                ),
                                onPressed: isGeneratingLink
                                    ? null
                                    : () async {
                                  setState(() {
                                    isCopied = false;
                                    isGeneratingLink = true;
                                    errorMessage = null;
                                    generatedLink = null;
                                  });

                                  final link = await controller
                                      .sendAccountInvoiceStripe();

                                  setState(() {
                                    isGeneratingLink = false;
                                    if (link != null && link.isNotEmpty) {
                                      generatedLink = link;
                                    } else {
                                      errorMessage = "ERROR GENERATING PAYMENT LINK";
                                    }
                                  });
                                },
                                child: isGeneratingLink
                                    ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                    : Text(
                                  "GENERATE LINK",
                                  style: outFitRegular(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            errorMessage!,
                            style: const TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        ],
                        if (generatedLink != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () async {
                                  await Clipboard.setData(ClipboardData(text: generatedLink!));
                                  setState(() => isCopied = true);
                                  Future.delayed(const Duration(seconds: 2), () {
                                    if (context.mounted) {
                                      setState(() => isCopied = false);
                                    }
                                  });
                                },
                                child: Text(
                                  isCopied ? "COPIED!" : "CLICK AND COPY PAYMENT LINK",
                                  style: outFitRegular(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: isCopied ? Colors.green : const Color(0xFF1B90B8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),
                  const Divider(),

                  // Bottom Send Button
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        CustomButton(
                          width: 80,
                          height: 28,
                          verticalPadding: 0.0,
                          btnText: "SEND",
                          btnColor: DynamicColors.primaryClr,
                          borderRadius: 4,
                          style: mozillaTextSemiBoldText(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          onTap: isSending
                              ? null
                              : () async {
                            final link = generatedLink?.trim() ?? '';
                            if (link.isEmpty) {
                              setState(() => errorMessage = "Please generate a payment link first.");
                              return;
                            }

                            setState(() {
                              isSending = true;
                              errorMessage = null;
                            });

                            final bool sent = isSms
                                ? await controller.sendInvoicePaymentSms(
                              mobile: mobileCtrl.text,
                              paymentLink: link,
                            )
                                : await controller.sendInvoicePaymentEmail(
                              email: emailCtrl.text,
                              paymentLink: link,
                            );

                            if (!context.mounted) return;

                            if (sent) {
                              Get.back(); // Do NOT call setState after closing
                              return;
                            }

                            setState(() => isSending = false);
                          },

                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      barrierDismissible: true,
    ).then((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        amountCtrl.dispose();
        mobileCtrl.dispose();
        emailCtrl.dispose();
      });
    });
  }
}
