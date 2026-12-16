import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../component/networks/api.dart';
import '../../administration/model/list_subsDiary.dart';
import '../../setting/model/call_logs_by_status_model.dart';
import 'dart:html' as html;

/// ==========================================
/// PDF EXPORT UTILITY FOR CALL HISTORY
/// ==========================================
Future<void> exportCallHistoryPdf(List<CallLogItem> callLogs) async {
  Subsidiaries? subsidiary;
  try {
    var response = await Api().get('subsidiaries/get', sendCompanyId: true);
    if (response.statusCode == 200) {
      SubsDiaryModel subsDiaryModel = SubsDiaryModel.fromJson(response.data);
      if (subsDiaryModel.subsidiaries?.isNotEmpty == true) {
        subsidiary = subsDiaryModel.subsidiaries!.first;
      }
    }
  } catch (e) {
    print("Error fetching subsidiary for call history PDF: $e");
  }

  pw.MemoryImage? logoImage;
  try {
    final imageBytes = await rootBundle.load('assets/cabflow_logo.png');
    logoImage = pw.MemoryImage(imageBytes.buffer.asUint8List());
  } catch (e) {

    print("Error loading asset logo image: $e");
  }

  final pdf = pw.Document();
  pdf.addPage(
    pw.MultiPage(

      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(30),
      footer: (pw.Context context) {
        return pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
             pw.Text('MY CABIFY', style: pw.TextStyle(fontSize: 8)),
            pw.Text(
              '${context.pageNumber}/${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ],
        );
      },
      build: (pw.Context context) {
        return [
          // Logo
          pw.Center(
            child: logoImage != null
                ? pw.Image(logoImage, height: 40, fit: pw.BoxFit.contain)
                : pw.SizedBox(height: 40),
          ),
          pw.SizedBox(height: 8),

          // Header Title
          pw.Center(
            child: pw.Text('CALL HISTORY',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 15),

          // Address & Contact from API
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                      subsidiary?.address?.isNotEmpty == true
                          ? subsidiary!.address!
                          : '1 STONE COURT MEWS, NORTHIAM, RYE TN31 6AF',
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(
                      'MOBILE: ${subsidiary?.emergencyContactNumber?.isNotEmpty == true ? subsidiary!.emergencyContactNumber! : '02082017777'}',
                      style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                      'EMAIL: ${subsidiary?.email?.isNotEmpty == true ? subsidiary!.email! : "cabflow@example.com"}',
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(
                      'TELEPHONE: ${subsidiary?.telephoneNumber?.isNotEmpty == true ? subsidiary!.telephoneNumber! : '02082017777'}',
                      style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 15),
          pw.Divider(color: PdfColors.grey300, thickness: 0.5),
          pw.SizedBox(height: 10),

          // Total Calls
          pw.Text('TOTAL CALLS: ${callLogs.length}',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),

          // Table
          pw.Table.fromTextArray(
            headerAlignment: pw.Alignment.centerLeft,
            cellAlignment: pw.Alignment.centerLeft,
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
            headerDecoration:  pw.BoxDecoration(color: PdfColor.fromHex('#F1F5F9')),
            rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5))),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            headers: ['NAME', 'MOBILE', 'DATE', 'TIME', 'EXTENSION'],
            data: callLogs.map((log) {
              String rawDt = log.datetime ?? '';
              String dateStr = '';
              String timeStr = '';
              if (rawDt.isNotEmpty) {
                try {
                  final parsed = DateTime.parse(rawDt);
                  dateStr = "${parsed.day.toString().padLeft(2, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.year}";
                  timeStr = "${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}";
                } catch (_) {
                  if (rawDt.length >= 16) {
                    dateStr = rawDt.substring(0, 10);
                    timeStr = rawDt.substring(11, 16);
                  } else {
                    dateStr = rawDt;
                  }
                }
              }

              return [
                log.customer?.isNotEmpty == true ? log.customer! : '',
                log.callerId ?? log.dialedNumber ?? '',
                dateStr,
                timeStr,
                log.extensionNumber ?? '',
              ];
            }).toList(),
          ),
        ];
      },
    ),
  );

  final bytes = await pdf.save();

  if (kIsWeb) {
    final blob = html.Blob([bytes], 'application/pdf');
    print("PDF generated successfully");
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, '_blank');
  } else {
    await Printing.layoutPdf(
      onLayout: (format) => bytes,
      name: 'Call_History.pdf',
    );
  }
}
