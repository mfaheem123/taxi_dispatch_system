import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../component/color.dart';
import '../../../component/textStyle.dart';
import '../controller/report_controller.dart';
import 'models/list_driver_report_login_model.dart';

class DriverLoginReportContent extends StatefulWidget {
  final DriverShiftHistory? loginDriverHistory;
  final List<DriverShiftHistory>? shiftHistories;

  const DriverLoginReportContent({super.key, this.loginDriverHistory, this.shiftHistories});

  @override
  State<DriverLoginReportContent> createState() => _DriverLoginReportContentState();
}

class _DriverLoginReportContentState extends State<DriverLoginReportContent> {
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


  @override
  Widget build(BuildContext context) {

    final controller = Get.isRegistered<ReportController>()
        ? Get.find<ReportController>()
        : null;

    final List<DriverShiftHistory> reportData = widget.shiftHistories ??
        (widget.loginDriverHistory != null
            ? [widget.loginDriverHistory!]
            : (controller?.driverLoginReportListModel?.driverShiftHistories ?? []));

    return Focus(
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
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/cabflow_logo.png', height: 45),
                  const SizedBox(height: 8),
                  Center(
                      child: Text("DRIVER LOGIN",
                          style: outFitRegular(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ))
                  ),
                  // Center(
                  //   child: Image.asset(
                  //     "assets/logo.jpeg",
                  //     height: 80,
                  //     errorBuilder: (context, error, stackTrace) => const FlutterLogo(size: 60),
                  //   ),
                  // ),
                  //
                  // const SizedBox(height: 40),
                  // Center(
                  //   child: Text(
                  //     "DRIVER LOGIN",
                  //     style: TextStyle(
                  //       fontSize: 24,
                  //       fontWeight: FontWeight.bold,
                  //       color: Colors.black,
                  //       letterSpacing: 1.2,
                  //     ),
                  //   ),
                  // ),

                  const SizedBox(height: 30),
                  Table(
                    border: TableBorder.all(
                      color: Colors.black.withOpacity(0.2),
                      width: 1,
                    ),
                    children: [
                      // Header Row
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _buildTableCell("DRIVER", isHeader: true),
                          _buildTableCell("BOOKINGS", isHeader: true),
                          _buildTableCell("LOGIN DATE", isHeader: true),
                          _buildTableCell("LOGIN TIME", isHeader: true),
                          _buildTableCell("LOGOUT DATE", isHeader: true),
                          _buildTableCell("LOGOUT TIME", isHeader: true),
                        ],
                      ),
                      // Data Rows
                      ...reportData.map((item) {
                        return TableRow(
                          children: [
                            _buildTableCell((item.driver?.username ?? "").toUpperCase()),
                            _buildTableCell(item.booking?.length.toString() ?? "0"),
                            _buildTableCell(item.loginDate != null
                                ? DateFormat('dd-MM-yyyy').format(item.loginDate!)
                                : "-"),
                            _buildTableCell(item.loginTime ?? "-"),
                            _buildTableCell(item.logoutDate != null
                                ? DateFormat('dd-MM-yyyy').format(item.logoutDate!)
                                : "-"),
                            _buildTableCell(item.logoutTime ?? "-"),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                ],
              ),
            ),
          )),
    );
  }

  Widget _buildTableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: isHeader ? 14 : 12,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}