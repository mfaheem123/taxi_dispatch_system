import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/view/reports/controller/report_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../component/textStyle.dart';
import 'activity_model.dart';

class EmployeeActivityReportContent extends StatefulWidget {
  final EmployeeShiftHistory? employeeShiftHistory;
  final List<EmployeeShiftHistory>? shiftHistories;

  const EmployeeActivityReportContent({super.key, this.employeeShiftHistory, this.shiftHistories});

  @override
  State<EmployeeActivityReportContent> createState() => _EmployeeActivityReportContentState();
}

class _EmployeeActivityReportContentState extends State<EmployeeActivityReportContent> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleArrowKeys(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!_scrollController.hasClients) {
      return KeyEventResult.ignored;
    }

    final currentOffset = _scrollController.offset;
    final maxScroll = _scrollController.position.maxScrollExtent;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _scrollController.jumpTo(
        (currentOffset + _scrollStep).clamp(0.0, maxScroll),
      );
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _scrollController.jumpTo(
        (currentOffset - _scrollStep).clamp(0.0, maxScroll),
      );
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }


  String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return "-";
    DateTime? parsed = DateTime.tryParse(dateTimeStr);
    if (parsed == null) return "-";

    String date =
        "${parsed.day.toString().padLeft(2, '0')}-${parsed.month.toString().padLeft(2, "0")}-${parsed.year.toString().substring(2)}";
    String time =
        "${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}";
    return "$date $time";
  }
  double calculatedTotalSeconds = 0;

  String _formatWorkingHours(dynamic workingHoursInput) {
    if (workingHoursInput == null) return "-";
    double milliSeconds;
    if (workingHoursInput is num) {
      milliSeconds = workingHoursInput.toDouble();
    } else {
      final str = workingHoursInput.toString().trim();
      if (str.isEmpty) return "-";
      milliSeconds = double.tryParse(str) ?? 0;
    }

    double seconds = milliSeconds / 1000;
    int hours = seconds ~/ 3600;
    int minutes = ((seconds % 3600) ~/ 60).toInt();

    if (hours > 0 && minutes > 0) {
      return "$hours hours $minutes minutes";
    } else if (hours > 0) {
      return "$hours hours";
    } else {
      return "$minutes minutes";
    }
  }


  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ReportController>()
        ? Get.find<ReportController>()
        : null;

    final List<EmployeeShiftHistory> reportData = widget.shiftHistories ??
        (widget.employeeShiftHistory != null
            ? [widget.employeeShiftHistory!]
            : (controller?.employeeReportModel?.employeeShiftHistory ?? []));
    // final reportData = controller.employeeShiftHistoryAll;
    final bool showTotalRow = reportData.isNotEmpty;
    final double totalWorkingMillis = reportData.fold<double>(
      0.0,
          (sum, item) => sum + (double.tryParse(item.workingHours ?? '') ?? 0.0),
    );

    return  Focus(
      autofocus: true,
      focusNode: _focusNode,
      onKeyEvent: _handleArrowKeys,
      child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => _focusNode.requestFocus(),
          child: Scaffold(
            backgroundColor: Colors.white,
            body: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsetsGeometry.symmetric(horizontal: 40, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/cabflow_logo.png', height: 45),
                  const SizedBox(height: 8),
                  Center(
                      child: Text("EMPLOYEE ACTIVITY",
                          style: outFitRegular(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ))
                  ),
                  SizedBox(height: 30),

                  Table(
                    border: TableBorder.all(
                        color: Colors.black.withOpacity(0.2), width: 1),
                    columnWidths: const {
                      0: FlexColumnWidth(1.2), // LoginDatetime
                      1: FlexColumnWidth(1.2), // Logout Datetime
                      2: FlexColumnWidth(1.0), // Bookings Created
                      3: FlexColumnWidth(1.0), // Bookings Dispatched
                      4: FlexColumnWidth(1.0), // Bookings Cancelled
                      5: FlexColumnWidth(0.9), // Calls Answered
                      6: FlexColumnWidth(1.1), // Working Hours
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _buildTableCell("LOGIN DATETIME", isHeader: true),
                          _buildTableCell("LOGOUT DATETIME", isHeader: true),
                          _buildTableCell("BOOKINGS CREATED", isHeader: true),
                          _buildTableCell("BOOKINGS DISPATCHED", isHeader: true),
                          _buildTableCell("BOOKINGS CANCELLED", isHeader: true),
                          _buildTableCell("CALLS ANSWERED", isHeader: true),
                          _buildTableCell("WORKING HOURS", isHeader: true),
                        ],
                      ),
                      ...reportData.map((item) {
                        return TableRow(
                          children: [
                            _buildTableCell(_formatDateTime(item.loginDatetime)),
                            _buildTableCell(_formatDateTime(item.logoutDatetime)),
                            _buildTableCell((item.bookingsCreated ?? 0).toString()),
                            _buildTableCell(
                                (item.bookingsDispatched ?? 0).toString()),
                            _buildTableCell((item.bookingsCancelled ?? 0).toString()),
                            _buildTableCell((item.callsAnswered ?? 0).toString()),
                            _buildTableCell((_formatWorkingHours(item.workingHours).toUpperCase())),
                          ],
                        );
                      }).toList(),
                      if (showTotalRow)
                        TableRow(
                          decoration: BoxDecoration(color: Colors.grey.shade100),
                          children: [
                            _buildTableCell("TOTAL",
                                isHeader: true, customColor: Colors.black),
                            _buildTableCell(""),
                            _buildTableCell(
                              (controller?.totalCreated ?? 0).toString(),
                              isHeader: true, customColor: Colors.black),
                            _buildTableCell(
                                (controller?.totalDispatched ?? 0).toString(),
                                isHeader: true, customColor: Colors.black),
                            _buildTableCell(
                                (controller?.totalCancelled ?? 0).toString(),
                                isHeader: true, customColor: Colors.black),
                            _buildTableCell(
                                (controller?.totalCalls ?? 0).toString(),
                                isHeader: true, customColor: Colors.black),
                            _buildTableCell(
                              (controller?.totalWorkingHours != null &&
                                  controller!.totalWorkingHours.toString().trim().isNotEmpty &&
                                  controller.totalWorkingHours.toString().trim() != "0")
                                  ? _formatWorkingHours(controller.totalWorkingHours).toUpperCase()
                                  : _formatWorkingHours(totalWorkingMillis).toUpperCase(),
                              isHeader: true, customColor: Colors.black,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          )),
    );
  }

  Widget _buildTableCell(String text,
      {bool isHeader = false, Color? customColor}) {
    return Padding(
      padding: EdgeInsetsGeometry.symmetric(vertical: 10, horizontal: 4),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isHeader ? 12 : 11,
            fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
            color: customColor ?? (isHeader ? Colors.white : Colors.black),
          )),
    );
  }
}