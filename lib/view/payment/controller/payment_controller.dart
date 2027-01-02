import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../alert/payment_alert.dart';
import '../../../component/networks/api.dart';
import '../../../utils/open_new_tab.dart';
import '../../dashboard_view/Controller/dashboard_controller.dart';
import '../../administration/model/user_model.dart';
import '../model/payment_link_model.dart';

class PaymentController extends GetxController {
  PaymentLinkModel? paymentLinkModel;
  RxString paymentUrl = ''.obs;
  RxString stripeCustomerId = ''.obs;
  RxBool isGeneratingLink = false.obs;
  RxBool isSendingSms = false.obs;
  RxBool isSendingEmail = false.obs;

  /// Resolves the active total fare from the booking form.
  double getEffectiveFare(DashboardController dashboardController) {
    final String slugText = dashboardController.slugController.text.trim();
    final double slugFare = double.tryParse(slugText) ?? 0.0;
    final double totalFare = double.tryParse(dashboardController.fixedFare.value.trim()) ?? 0.0;
    if (totalFare > 0 && slugFare >= 0) {
      return totalFare > slugFare ? totalFare : slugFare;
    }
    return slugFare > 0 ? slugFare : 0.0;
  }

  /// Validates booking fields sequentially in the required order and returns the
  /// first error message, or `null` when all fields are valid.
  String? validatePaymentFields(
    DashboardController dashboardController, {
    bool requirePickupDropoff = true,
  }) {
    if (requirePickupDropoff) {
      if (dashboardController.pickupController.text.trim().isEmpty) {
        return 'Please Enter Pickup First';
      }
      if (dashboardController.dropOffController.text.trim().isEmpty) {
        return 'Please Enter Dropoff';
      }
    }
    final bool hasEmail =
        dashboardController.emailController.text.trim().isNotEmpty;
    final bool hasMobile =
        dashboardController.mobileController.text.trim().isNotEmpty;
    if (!hasEmail && !hasMobile) {
      return 'Please Enter Mobile or Email';
    }
    if (getEffectiveFare(dashboardController) <= 0) {
      return 'Fare must be greater than zero';
    }
    return null;
  }

  /// Validates fields, posts to `service/pay`, binds the returned Stripe URL,
  /// and opens [PaymentLinkAlert].
  Future<void> openPaymentLinkAlert(
    BuildContext context,
    DashboardController dashboardController, {
    bool requirePickupDropoff = true,
    Future<bool> Function(String? stripeCustomerId)? onSaveBooking,
  }) async {
    final String? validationError = validatePaymentFields(
      dashboardController,
      requirePickupDropoff: requirePickupDropoff,
    );
    if (validationError != null) {
      BotToast.showText(text: validationError);
      return;
    }
    if (isGeneratingLink.value) return;

    final String email = dashboardController.emailController.text.trim();
    final String mobile = dashboardController.mobileController.text.trim();
    final double fare = getEffectiveFare(dashboardController);
    final String formattedFare = fare.toStringAsFixed(2);
    final dynamic subsidiaryId =
        dashboardController.selectSubsidiariesValue?.id ??
            Api().sp.read('userData')?['subsidiary_id'];

    try {
      isGeneratingLink.value = true;

      final formData = dio.FormData.fromMap({
        if (email.isNotEmpty) 'email': email,
        'fare': formattedFare,
        if (mobile.isNotEmpty) 'mobile': mobile,
        if (subsidiaryId != null) 'subsidiary_id': subsidiaryId.toString(),
      });

      final response = await Api().post(
        formData,
        'service/pay',
        multiPart: true,
        sendCompanyId: true,
      );

      if (response != null && response.statusCode == 200) {
        final Map<String, dynamic>? raw = _asJsonMap(response.data);
        if (raw != null) {
          paymentLinkModel = PaymentLinkModel.fromJson(raw);
        }

        final String url = paymentLinkModel?.url?.trim() ?? '';
        if (paymentLinkModel?.status == true && url.isNotEmpty) {
          paymentUrl.value = url;
          stripeCustomerId.value = paymentLinkModel?.stripeCustomerId ?? '';
          update();

          if (!context.mounted) return;
          showDialog(
            context: context,
            builder: (dialogContext) => PaymentLinkAlert(
              fareAmount: formattedFare,
              paymentUrl: url,
              onOpenLink: () => openPaymentUrl(url),
              onCopy: () => copyPaymentUrl(url),
              onSendSms: () => sendSmsAndSaveBooking(
                dialogContext,
                dashboardController,
                url,
                onSaveBooking: onSaveBooking,
              ),
              onSendEmail: () => sendEmailAndSaveBooking(
                dialogContext,
                dashboardController,
                url,
                onSaveBooking: onSaveBooking,
              ),
            ),
          );
        } else {
          final String msg = raw?['message']?.toString() ??
              'Failed to Generate Payment Link';
          BotToast.showText(text: msg);
        }
      }
    } catch (e) {
      BotToast.showText(text: 'Failed to generate payment link');
    } finally {
      isGeneratingLink.value = false;
    }
  }

  /// Opens the generated payment link in a new browser tab (or external app).
  Future<void> openPaymentUrl(String url) async {
    final String target = url.trim();
    if (target.isEmpty) {
      BotToast.showText(text: 'Payment Link not Available');
      return;
    }
    try {
      await openInNewTab(target);
    } catch (e) {
      BotToast.showText(text: 'Could not open payment link');
    }
  }

  /// Copies the generated payment link to the clipboard.
  Future<void> copyPaymentUrl(String url) async {
    final String target = url.trim();
    if (target.isEmpty) {
      BotToast.showText(text: 'Payment link not available');
      return;
    }
    await Clipboard.setData(ClipboardData(text: target));
    BotToast.showText(text: 'Payment link copied');
  }

  Future<bool> _saveBookingForPayment(
    DashboardController dashboardController, {
    Future<bool> Function(String? stripeCustomerId)? onSaveBooking,
  }) async {
    final String rawCustomerId = stripeCustomerId.value.trim();
    final String? customerId = rawCustomerId.isNotEmpty ? rawCustomerId : null;

    if (onSaveBooking != null) {
      final bool saved = await onSaveBooking(customerId);
      if (saved) stripeCustomerId.value = '';
      return saved;
    }

    if (dashboardController.jourValue == 'R/N' &&
        dashboardController.pickupTwoWayController.text.isEmpty &&
        dashboardController.dropOffTwoWayController.text.isEmpty) {
      BotToast.showText(text: 'Please chose waiting return');
      return false;
    }

    final int? bookingId = (dashboardController.jobDetails == null ||
            dashboardController.cliJobHit == true ||
            dashboardController.isPickBooking == true)
        ? null
        : int.tryParse(dashboardController.jobDetails!.id ?? '');

    final bool saved = await dashboardController.dashBoardApiValidation(
      id: bookingId,
      stripeCustomerId: customerId,
    );
    if (!saved) return false;

    stripeCustomerId.value = '';
    dashboardController.refreshPostAllFields();
    return true;
  }

  /// Validates and saves the booking (same flow as SAVE [HOME] -> `bookings/add`,
  /// or [onSaveBooking] when provided), then sends the payment link via `POST sms/send-sms`.
  Future<void> sendSmsAndSaveBooking(
    BuildContext dialogContext,
    DashboardController dashboardController,
    String url, {
    Future<bool> Function(String? stripeCustomerId)? onSaveBooking,
  }) async {
    if (isSendingSms.value) return;

    final String paymentLink = url.trim();
    if (paymentLink.isEmpty) {
      BotToast.showText(text: 'Payment link not available');
      return;
    }

    final String mobile = dashboardController.mobileController.text.trim();
    if (mobile.isEmpty) {
      BotToast.showText(text: 'Please write mobile');
      return;
    }

    try {
      isSendingSms.value = true;

      final bool saved = await _saveBookingForPayment(
        dashboardController,
        onSaveBooking: onSaveBooking,
      );
      if (!saved) return;

      final smsFormData = dio.FormData.fromMap({
        'mobile': jsonEncode([mobile]),
        'custom_message': 'THIS IS YOUR PAYMENT LINK: $paymentLink',
      });

      final smsResponse = await Api().post(
        smsFormData,
        'sms/send-sms',
        multiPart: true,
        sendCompanyId: true,
      );

      if (smsResponse != null && smsResponse.statusCode == 200) {
        final Map<String, dynamic>? raw = _asJsonMap(smsResponse.data);
        final bool ok =
            raw?['status'] == true || raw?['status']?.toString() == 'true';
        final String msg = raw?['message']?.toString() ??
            (ok ? 'SMS sent successfully' : 'Failed to send SMS');
        BotToast.showText(text: msg);
        if (ok && dialogContext.mounted) {
          Navigator.of(dialogContext).pop();
        }
      }
    }
    catch (e) {
      BotToast.showText(text: 'Failed to send SMS');
    } finally {
      isSendingSms.value = false;
    }
  }

  /// Validates and saves the booking (same flow as SAVE [HOME] -> `bookings/add`,
  /// or [onSaveBooking] when provided), then sends the payment link via `POST emails/send`.
  Future<void> sendEmailAndSaveBooking(
    BuildContext dialogContext,
    DashboardController dashboardController,
    String url, {
    Future<bool> Function(String? stripeCustomerId)? onSaveBooking,
  }) async {
    if (isSendingEmail.value) return;

    final String paymentLink = url.trim();
    if (paymentLink.isEmpty) {
      BotToast.showText(text: 'Payment link not available');
      return;
    }

    final String email = dashboardController.emailController.text.trim();
    if (email.isEmpty) {
      BotToast.showText(text: 'Please write email');
      return;
    }

    try {
      isSendingEmail.value = true;

      final bool saved = await _saveBookingForPayment(
        dashboardController,
        onSaveBooking: onSaveBooking,
      );
      if (!saved) return;

      var subsidiaryId = Employee.selectedEmployee?.subsidiaryId
          ?? Api().sp.read('userData')?['subsidiary_id']
          ?? 3;

      final emailFormData = {
        'subsidiary_id': subsidiaryId is int ? subsidiaryId : int.tryParse(subsidiaryId.toString()) ?? 3,
        'to': [email],
        'subject': 'Payment Link',
        'text': 'THIS IS YOUR PAYMENT LINK: $paymentLink',
      };

      final emailResponse = await Api().post(
        emailFormData,
        'emails/send',
        sendCompanyId: true,
      );

      if (emailResponse != null && emailResponse.statusCode == 200) {
        final Map<String, dynamic>? raw = _asJsonMap(emailResponse.data);
        final bool ok =
            raw?['status'] == true || raw?['status']?.toString() == 'true' || emailResponse.statusCode == 200;
        final String msg = raw?['message']?.toString() ??
            (ok ? 'Email sent successfully!' : 'Failed to send email');
        BotToast.showText(text: msg);
        if (ok && dialogContext.mounted) {
          Navigator.of(dialogContext).pop();
        }
      }
    } catch (e) {
      debugPrint("Error sending email: $e");
      BotToast.showText(text: 'Failed to send email');
    } finally {
      isSendingEmail.value = false;
    }
  }


  Map<String, dynamic>? _asJsonMap(dynamic data) {
    final dynamic decoded = data is String ? jsonDecode(data) : data;
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return null;
  }
}
