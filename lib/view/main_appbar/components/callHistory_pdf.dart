import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../component/color.dart';
import '../../../component/networks/api.dart';
import '../../../component/textStyle.dart';
import '../../../routes/app_pages.dart';
import '../../../utils/new_window.dart';
import '../../administration/model/list_subsDiary.dart';
import '../../setting/controller/setting_controller.dart';
import '../../setting/model/call_logs_by_status_model.dart';

/// ==========================================
/// CALL HISTORY VIEW SCREEN (NEW WINDOW)
/// ==========================================
Future<void> exportCallHistoryPdf(List<CallLogItem> callLogs) async {
  await openScreenInNewWindow(
    Routes.callLogsView,
    data: CallLogsByStatusModel(
      callLogs: callLogs,
      count: callLogs.length,
    ),
  );
}

class CallHistoryViewScreen extends StatefulWidget {
  final List<CallLogItem>? callLogs;
  final int? totalCount;
  final Subsidiaries? subsidiary;

  const CallHistoryViewScreen({
    super.key,
    this.callLogs,
    this.totalCount,
    this.subsidiary,
  });

  @override
  State<CallHistoryViewScreen> createState() => _CallHistoryViewScreenState();
}

class _CallHistoryViewScreenState extends State<CallHistoryViewScreen> {
  Subsidiaries? _subsidiary;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
    _subsidiary = widget.subsidiary;
    _fetchSubsidiaryDetails();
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
  void didUpdateWidget(covariant CallHistoryViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subsidiary != null && widget.subsidiary != _subsidiary) {
      setState(() {
        _subsidiary = widget.subsidiary;
      });
    }
  }

  Future<void> _fetchSubsidiaryDetails() async {
    if (_subsidiary != null) return;

    if (Get.isRegistered<SettingController>()) {
      final ctrl = Get.find<SettingController>();
      final existing = ctrl.subsDiaryModel?.subsidiaries;
      if (existing != null && existing.isNotEmpty) {
        if (mounted) {
          setState(() {
            _subsidiary = existing.first;
          });
        }
        return;
      }
    }

    try {
      final response = await Api().get('subsidiaries/get', sendCompanyId: true);
      if (response != null &&
          response.statusCode == 200 &&
          response.data is Map) {
        final model = SubsDiaryModel.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
        if (model.subsidiaries != null && model.subsidiaries!.isNotEmpty) {
          final matched = model.subsidiaries!.first;
          if (mounted) {
            setState(() {
              _subsidiary = matched;
            });
          }
          if (Get.isRegistered<SettingController>()) {
            Get.find<SettingController>().subsDiaryModel = model;
          }
        }
      }
    } catch (e) {
      print("Error fetching subsidiary in CallHistoryViewScreen: $e");
    }
  }

  String _formatDate(String? rawDt) {
    if (rawDt == null || rawDt.isEmpty) return '-';
    final parsed = DateTime.tryParse(rawDt);
    if (parsed != null) {
      return "${parsed.day.toString().padLeft(2, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.year.toString().substring(2)}";
    }
    return rawDt.length >= 10 ? rawDt.substring(0, 10) : rawDt;
  }

  String _formatTime(String? rawDt) {
    if (rawDt == null || rawDt.isEmpty) return '-';
    final parsed = DateTime.tryParse(rawDt);
    if (parsed != null) {
      return "${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}";
    }
    return rawDt.length >= 16 ? rawDt.substring(11, 16) : '-';
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<SettingController>()
        ? Get.find<SettingController>()
        : null;

    final subData = _subsidiary ??
        controller?.subsDiaryModel?.subsidiaries?.firstOrNull;

    final List<CallLogItem> logs =
        widget.callLogs ?? controller?.callLogsByStatusModel?.callLogs ?? [];
    final int totalCalls =
        widget.totalCount ?? controller?.callLogsByStatusModel?.count ?? logs.length;

    final String subAddress = subData?.address?.trim().isNotEmpty == true
        ? subData!.address!.trim()
        : 'N/A';
    final String subEmail = subData?.email?.trim().isNotEmpty == true
        ? subData!.email!.trim()
        : 'N/A';
    final String subPhone = subData?.telephoneNumber?.trim().isNotEmpty == true
        ? subData!.telephoneNumber!.trim()
        : 'N/A';
    final String subMobile =
        subData?.emergencyContactNumber?.trim().isNotEmpty == true
            ? subData!.emergencyContactNumber!.trim()
            : 'N/A';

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
            padding: const EdgeInsets.all(40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset('assets/cabflow_logo.png', height: 45),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    "CALL HISTORY",
                    style: outFitRegular(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoText("", subAddress.toUpperCase()),
                        const SizedBox(height: 5),
                        _infoText("MOBILE: ", subMobile.toUpperCase()),
                        const SizedBox(height: 5),
                        _infoText("TOTAL CALLS: ", "$totalCalls"),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoText("EMAIL: ", subEmail.toUpperCase()),
                        const SizedBox(height: 5),
                        _infoText("TELEPHONE: ", subPhone.toUpperCase()),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                if (logs.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: Text("NO CALL LOGS FOUND"),
                    ),
                  )
                else
                  Table(
                    border: TableBorder.all(color: Colors.black.withOpacity(0.2)),
                    columnWidths: const {
                      0: FlexColumnWidth(2.0), // NAME
                      1: FlexColumnWidth(1.6), // MOBILE
                      2: FlexColumnWidth(1.3), // DATE
                      3: FlexColumnWidth(1.0), // TIME
                      4: FlexColumnWidth(1.2), // EXTENSION
                      5: FlexColumnWidth(1.2), // STATUS
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _tableCell("NAME", isHeader: true),
                          _tableCell("MOBILE", isHeader: true),
                          _tableCell("DATE", isHeader: true),
                          _tableCell("TIME", isHeader: true),
                          _tableCell("EXTENSION", isHeader: true),
                          _tableCell("STATUS", isHeader: true),
                        ],
                      ),
                      ...logs.map((log) {
                        final name = log.customer?.trim().isNotEmpty == true
                            ? log.customer!.trim().toUpperCase()
                            : '-';
                        final mobile = (log.callerId ?? log.dialedNumber ?? '-')
                            .toUpperCase();
                        final dateStr = _formatDate(log.datetime);
                        final timeStr = _formatTime(log.datetime);
                        final ext = (log.extensionNumber ?? '-').toUpperCase();
                        final status = (log.status ?? '-').toUpperCase();

                        return TableRow(
                          children: [
                            _tableCell(name),
                            _tableCell(mobile),
                            _tableCell(dateStr),
                            _tableCell(timeStr),
                            _tableCell(ext),
                            _tableCell(status),
                          ],
                        );
                      }),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoText(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: isHeader ? 14 : 13,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}
