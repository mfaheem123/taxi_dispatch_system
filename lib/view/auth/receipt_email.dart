import 'dart:convert' show HtmlEscape;

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../component/networks/api.dart';
import '../administration/model/list_subsDiary.dart';
import '../administration/model/user_model.dart' show Employee;
import '../dashboard_view/models/dashboard_table_model.dart'
    show BookingObjectData;

const HtmlEscape _htmlEscape = HtmlEscape();

String _esc(Object? value) => _htmlEscape.convert((value ?? '').toString());

String _formatReceiptDate(DateTime? rawDate) {
  if (rawDate == null) return '';
  return '${rawDate.year}-${rawDate.month.toString().padLeft(2, '0')}-${rawDate.day.toString().padLeft(2, '0')}';
}

String _returnLegLabel(int index, int totalReturns) =>
    totalReturns > 1 ? 'RETURN ${index + 1}' : 'RETURN';

/// Builds the HTML body for a booking receipt, matching the fields and
/// sections displayed on [BookingReceiptScreen].
String buildBookingReceiptHtml({
  required BookingObjectData bookingItem,
  List<BookingObjectData> returnBookings = const [],
  Subsidiaries? selectedSubsidiary,
}) {
  final subEmail = _esc(selectedSubsidiary?.email ?? '');
  final subMobile = _esc(selectedSubsidiary?.emergencyContactNumber ?? '');
  final subTel = _esc(selectedSubsidiary?.telephoneNumber ?? '');

  final customerName = _esc(bookingItem.name ?? '');
  final customerEmail = _esc(bookingItem.email ?? '');
  final customerMobile = _esc(bookingItem.mobile ?? '');
  final customerTel = _esc(bookingItem.telephone ?? '');

  final statusText = _esc(
    (bookingItem.bookingStatus?.bookingStatus ?? '').toString().toUpperCase(),
  );
  final dateTimeText = _esc(
    '${_formatReceiptDate(bookingItem.pickupDate)} ${bookingItem.pickupTime ?? ''}'
        .trim(),
  );

  final returnDateLines = StringBuffer();
  for (final (i, ret) in returnBookings.indexed) {
    final label = _esc(_returnLegLabel(i, returnBookings.length));
    final dt = _esc(
      '${_formatReceiptDate(ret.pickupDate)} ${ret.pickupTime ?? ''}'.trim(),
    );
    returnDateLines.writeln('<br><b>$label DATETIME:</b> $dt');
  }

  String buildFieldPair(
      String label1,
      String val1,
      String label2,
      String val2,
      ) {
    final left = label1.isEmpty
        ? '<td class="lbl"></td><td class="val"></td>'
        : '<td class="lbl">${_esc(label1)}</td><td class="val">${_esc(val1)}</td>';
    final right = label2.isEmpty
        ? '<td class="lbl"></td><td class="val"></td>'
        : '<td class="lbl">${_esc(label2)}</td><td class="val">${_esc(val2)}</td>';
    return '<tr>$left$right</tr>';
  }

  String buildBookingSection(String title, BookingObjectData b) {
    final ref = _esc((b.referenceNumber ?? b.id ?? '').toString());
    final pickupDoor =
    (b.pickupDoorNumber ?? '').toString().toUpperCase();
    final dropoffDoor =
    (b.dropoffDoorNumber ?? '').toString().toUpperCase();
    final pickup = (b.pickup ?? '').toString();
    final dropoff = (b.dropoff ?? '').toString();
    final journeyType =
    (b.journeyType?.journeyType ?? 'O/W').toString().toUpperCase();
    final account = (b.account?.name ?? '').toString().toUpperCase();
    final vehicleType = (b.vehicleType?.name ?? '').toString();
    final driver = (b.driver?.username ?? '').toString();
    final notesText = (b.notes == null || b.notes!.isEmpty)
        ? ''
        : b.notes!
        .map((n) => n.note ?? '')
        .where((text) => text.trim().isNotEmpty)
        .join(', ')
        .toUpperCase();

    return '''
<div class="section-box">
  <div class="section-header">
    <table class="header-table" width="100%" cellpadding="0" cellspacing="0">
      <tr>
        <td class="section-title">${_esc(title)}</td>
        <td class="section-ref">REFERENCE # <span class="ref-num">$ref</span></td>
      </tr>
    </table>
  </div>
  <div class="section-body">
    <table class="fields-table" width="100%" cellpadding="0" cellspacing="0">
      ${buildFieldPair('PICKUP DOOR #:', pickupDoor, 'DROPOFF DOOR #:', dropoffDoor)}
      ${buildFieldPair('PICKUP:', pickup, 'DROPOFF:', dropoff)}
      ${buildFieldPair('JOURNEY TYPE:', journeyType, 'ACCOUNT:', account)}
      ${buildFieldPair('VEHICLE TYPE:', vehicleType, 'DRIVER:', driver)}
      ${buildFieldPair( '', '','NOTES:', notesText)}
    </table>
  </div>
</div>
''';
  }

  final sectionsBuffer = StringBuffer()
    ..writeln(buildBookingSection('BOOKING', bookingItem));
  for (final (i, ret) in returnBookings.indexed) {
    final label = _returnLegLabel(i, returnBookings.length);
    sectionsBuffer.writeln(buildBookingSection('$label BOOKING', ret));
  }

  final extraReturnFareRows = StringBuffer();
  for (var i = 1; i < returnBookings.length; i += 2) {
    final label1 = '${_returnLegLabel(i, returnBookings.length)} FARES';
    final val1 = '£ ${returnBookings[i].fares ?? '0'}';
    final hasSecond = i + 1 < returnBookings.length;
    final label2 =
    hasSecond ? '${_returnLegLabel(i + 1, returnBookings.length)} FARES' : '';
    final val2 =
    hasSecond ? '£ ${returnBookings[i + 1].fares ?? '0'}' : '';
    extraReturnFareRows.writeln(buildFieldPair(label1, val1, label2, val2));
  }

  final paymentType =
  (bookingItem.paymentType?.name ?? 'CASH').toString().toUpperCase();
  final meetAndGreet = '£ ${bookingItem.meetAndGreet ?? '0'}';
  final parking = '£ ${bookingItem.parkingCharges ?? '0'}';
  final waiting = '£ ${bookingItem.waitingCharges ?? '0'}';
  final extraDrop = '£ ${bookingItem.extraDropCharges ?? '0'}';
  final fares = '£ ${bookingItem.fares ?? '0'}';
  final congestion = '£ ${bookingItem.congestionCharges ?? '0'}';
  final firstReturnFareLabel = returnBookings.isEmpty
      ? ''
      : '${_returnLegLabel(0, returnBookings.length)} FARES';
  final firstReturnFareVal =
  returnBookings.isEmpty ? '' : '£ ${returnBookings[0].fares ?? '0'}';
  final totalCharges = _esc('£ ${bookingItem.totalCharges ?? '0.00'}');

  return '''
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<style>
body {
  font-family: Arial, sans-serif;
  padding: 24px;
  font-size: 13px;
  color: #111827;
  background-color: #ffffff;
}
h2 {
  text-align: center;
  margin: 0 0 6px 0;
  font-size: 28px;
  font-weight: 700;
  letter-spacing: 0.4px;
}
.sub-info {
  text-align: center;
  margin-bottom: 22px;
  font-size: 13px;
  line-height: 1.5;
}
.meta-table {
  width: 100%;
  border-collapse: collapse;
  margin-bottom: 20px;
}
.meta-table td {
  border: none;
  padding: 0;
  vertical-align: top;
  font-size: 13px;
  line-height: 1.55;
}
.section-box {
  margin-bottom: 20px;
}
.section-header {
  background-color: #e5e7eb;
  border-top-left-radius: 8px;
  border-top-right-radius: 8px;
  padding: 8px 12px;
}
.header-table {
  width: 100%;
  border-collapse: collapse;
}
.header-table td {
  border: none;
  padding: 0;
}
.section-title {
  text-align: left;
  font-size: 15px;
  font-weight: 700;
  color: #111827;
}
.section-ref {
  text-align: right;
  font-size: 13px;
  font-weight: 700;
  color: #111827;
}
.ref-num {
  color: #dc2626;
}
.section-body {
  border: 1px solid #d1d5db;
  border-top: none;
  border-bottom-left-radius: 10px;
  border-bottom-right-radius: 10px;
  padding: 10px 12px;
  background-color: #ffffff;
}
.charges-body {
  border-bottom-left-radius: 0;
  border-bottom-right-radius: 0;
}
.fields-table {
  width: 100%;
  border-collapse: collapse;
}
.fields-table td {
  border: none;
  padding: 4px 6px;
  vertical-align: top;
  font-size: 13px;
}
.lbl {
  width: 18%;
  font-weight: 700;
  color: #111827;
}
.val {
  width: 32%;
  font-weight: 600;
  color: #111827;
}
.total-bar {
  width: 100%;
  border-collapse: collapse;
  background-color: #e5e7eb;
  border-bottom-left-radius: 8px;
  border-bottom-right-radius: 8px;
}
.total-bar td {
  border: none;
  padding: 11px 12px;
  font-weight: 700;
  color: #111827;
}
.total-label {
  width: 50%;
  text-align: left;
  font-size: 13px;
}
.total-amount {
  width: 50%;
  text-align: center;
  font-size: 16px;
}

</style>
</head>
<body>

<h2>BOOKING RECEIPT</h2>
<div class="sub-info">
  <div>EMAIL: $subEmail</div>
  <div>MOBILE: $subMobile | TELEPHONE: $subTel</div>
</div>

<table class="meta-table" width="100%" cellpadding="0" cellspacing="0">
  <tr>
    <td align="left" style="padding-right:16px;">
      <b>NAME:</b> $customerName<br>
      <b>EMAIL:</b> $customerEmail<br>
      <b>MOBILE:</b> $customerMobile<br>
      <b>TELEPHONE:</b> $customerTel
    </td>
    <td align="right" style="padding-left:16px;">
      <b>STATUS:</b> <span style="color:#16a34a;font-weight:700;">$statusText</span><br>
      <b>DATETIME:</b> $dateTimeText$returnDateLines
    </td>
  </tr>
</table>

$sectionsBuffer

<div class="section-box" style="margin-bottom:0;">
  <div class="section-header">
    <div class="section-title" style="font-size:18px;">PAYMENT &amp; CHARGES</div>
  </div>
  <div class="section-body charges-body">
    <table class="fields-table" width="100%" cellpadding="0" cellspacing="0">
      ${buildFieldPair('PAYMENT TYPE:', paymentType, 'MEET & GREET:', meetAndGreet)}
      ${buildFieldPair('PARKING:', parking, 'WAITING:', waiting)}
      ${buildFieldPair('EXTRA DROP:', extraDrop, 'FARES:', fares)}
      ${buildFieldPair('CONGESTION:', congestion, firstReturnFareLabel, firstReturnFareVal)}
      $extraReturnFareRows
    </table>
  </div>
  <table class="total-bar" width="100%" cellpadding="0" cellspacing="0">
    <tr>
      <td align="left" class="total-label">TOTAL CHARGES</td>
      <td align="center" class="total-amount">$totalCharges</td>
    </tr>
  </table>
</div>

</body>
</html>
''';
}

Future<Subsidiaries?> _resolveReceiptSubsidiary(int? subsidiaryId) async {
  try {
    final response = await Api().get('subsidiaries/get', sendCompanyId: true);
    if (response != null && response.statusCode == 200) {
      final subsDiaryModel = SubsDiaryModel.fromJson(response.data);
      final list = subsDiaryModel.subsidiaries ?? const <Subsidiaries>[];
      if (subsidiaryId != null) {
        final idx = list.indexWhere((s) => s.id == subsidiaryId);
        if (idx != -1) return list[idx];
      }
      if (list.isNotEmpty) return list.first;
    }
  } catch (e) {
    debugPrint('Error fetching subsidiary for receipt email: $e');
  }
  return null;
}

Future<bool> sendBookingReceiptEmail({
  required String recipientEmail,
  required BookingObjectData bookingItem,
  List<BookingObjectData> returnBookings = const [],
}) async {
  final cleanEmail = recipientEmail.trim();
  if (cleanEmail.isEmpty) {
    BotToast.showText(text: 'PLEASE ENTER EMAIL');
    return false;
  }

  try {
    final selectedSubsidiary =
        await _resolveReceiptSubsidiary(bookingItem.subsidiaryId);
    final dynamic storedUserData = Api().sp.read<dynamic>('userData');
    final dynamic storedSubId =
        storedUserData is Map ? storedUserData['subsidiary_id'] : null;
    final dynamic rawSubId = selectedSubsidiary?.id ??
        bookingItem.subsidiaryId ??
        Employee.selectedEmployee?.subsidiaryId ??
        storedSubId;
    final subsidiaryId =
        rawSubId is int ? rawSubId : int.tryParse(rawSubId?.toString() ?? '');

    final receiptHtml = buildBookingReceiptHtml(
      bookingItem: bookingItem,
      returnBookings: returnBookings,
      selectedSubsidiary: selectedSubsidiary,
    );

    final ref =
        (bookingItem.referenceNumber ?? bookingItem.id ?? '').toString().toUpperCase();
    final Map<String, dynamic> formData = {
      if (subsidiaryId != null) 'subsidiary_id': subsidiaryId,
      'to': cleanEmail,
      'subject': ref.isNotEmpty ? 'BOOKING RECEIPT #$ref' : 'BOOKING RECEIPT',
      'html': receiptHtml,
    };

    final response = await Api().post(
      formData,
      'emails/send',
      sendCompanyId: true,
      auth: true,
    );

    final resMap = response?.data is Map ? response!.data as Map : null;
    final bool apiRejected = resMap != null &&
        (resMap['status'] == false ||
            resMap['status']?.toString() == 'false' ||
            resMap['success'] == false ||
            resMap['success']?.toString() == 'false');

    if (response != null && response.statusCode == 200 && !apiRejected) {
      BotToast.showText(text: 'RECEIPT EMAIL SENT SUCCESSFULLY!');
      return true;
    }

    BotToast.showText(
      text: resMap?['message']?.toString() ?? 'FAILED TO SEND EMAIL',
    );
    return false;
  } catch (e) {
    debugPrint('Send Booking Receipt Email Error: $e');
    BotToast.showText(text: 'SOMETHING WENT WRONG WHILE SENDING EMAIL');
    return false;
  }
}
