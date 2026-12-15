


import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../administration/controller/administration_controller.dart';
import '../../administration/model/list_subsDiary.dart';
import '../../setting/model/call_logs_by_status_model.dart';

/// ==========================================
/// PDF EXPORT UTILITY FOR CALL HISTORY
/// ==========================================
Future<void> exportCallHistoryPdf(List<CallLogItem> callLogs) async {
  AdministrationController controller = AdministrationController();
  pw.MemoryImage? logoImage;
  try {
    final imageBytes = await rootBundle.load('assets/cabflow_logo.png');
    logoImage = pw.MemoryImage(imageBytes.buffer.asUint8List());
  } catch (e) {
    print("Error loading asset logo image: $e");
  }

  final subData=  controller.subsDiaryModel;
  // subsDiaryModel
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

          // Address & Contact
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                      subData!.subsidiaries!.isNotEmpty? subData.subsidiaries!.first.address! :
                      '1 STONECOURT MEWS, NORTHIAM, RYE TN31 6AF',
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('MOBILE: ${subData.subsidiaries!.isNotEmpty? subData.subsidiaries!.first.emergencyContactNumber : '02082017777'}', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('EMAIL: ${subData.subsidiaries!.isNotEmpty? subData.subsidiaries!.first.email :  "cabflow@example.com"}', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('TELEPHONE: ${subData.subsidiaries!.isNotEmpty? subData.subsidiaries!.first.telephoneNumber : '02082017777'}', style: const pw.TextStyle(fontSize: 9)),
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
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#F1F5F9')),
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

  await Printing.layoutPdf(
    onLayout: (format) => pdf.save(),
    name: 'Call_History.pdf',
  );
}
