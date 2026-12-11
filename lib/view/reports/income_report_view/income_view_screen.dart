import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../component/color.dart';
import '../../../component/networks/api.dart';
import '../../../component/textStyle.dart';
import '../../administration/model/list_subsDiary.dart';
import '../controller/report_controller.dart';
import 'model/income_model.dart';

class IncomeReportContent extends StatefulWidget {
  final IncomeBooking? incomeBooking;
  final List<IncomeBooking>? bookings;
  final Subsidiaries? subsidiaries;

  const IncomeReportContent({super.key, this.incomeBooking, this.bookings, this.subsidiaries});

  @override
  State<IncomeReportContent> createState() => _IncomeReportContentState();
}

class _IncomeReportContentState extends State<IncomeReportContent> {
  Subsidiaries? _subsidiaries;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
    _subsidiaries = widget.subsidiaries;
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
  void didUpdateWidget(covariant IncomeReportContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subsidiaries != null && widget.subsidiaries != _subsidiaries) {
      setState(() {
        _subsidiaries = widget.subsidiaries;
      });
    }
  }

  Future<void> _fetchSubsidiaryDetails() async {
    if (_subsidiaries != null) return;

    if (Get.isRegistered<ReportController>()) {
      final ctrl = Get.find<ReportController>();
      if (ctrl.apiSelectedIncomeSubsidiary != null) {
        if (mounted) {
          setState(() {
            _subsidiaries = ctrl.apiSelectedIncomeSubsidiary;
          });
        }
        return;
      }
    }

    try {
      final response = await Api().get('subsidiaries/get', sendCompanyId: true);
      if (response.statusCode == 200) {
        final model = SubsDiaryModel.fromJson(response.data);
        if (model.subsidiaries != null && model.subsidiaries!.isNotEmpty) {
          final matched = model.subsidiaries!.first;

          if (mounted) {
            setState(() {
              _subsidiaries = matched;
            });
          }

          if (Get.isRegistered<ReportController>()) {
            final ctrl = Get.find<ReportController>();
            ctrl.apiSelectedIncomeSubsidiary = matched;
            ctrl.subsDiaryModel = model;
          }
        }
      }
    } catch (e) {
      print("Error fetching DriverDetail in DriveLogsViewScreen: $e");
    }
  }


  @override
  Widget build(BuildContext context) {
    final controller = (Get.isRegistered<ReportController>()
        ? Get.find<ReportController>()
        : null);

    final subData = _subsidiaries ??
        (Get.isRegistered<ReportController>()
            ? Get.find<ReportController>().apiSelectedIncomeSubsidiary
            : null);

    var dataList = widget.bookings ?? controller?.incomeModel?.bookings ?? [];
    var totalBooking = controller?.incomeModel?.totalBookings;
    var totalEarning = controller?.incomeModel?.totalEarnings;

    double calculatedFares = dataList.fold(0.0, (sum, item) {
      final cleaned = (item.fares ?? "0").replaceAll(RegExp(r'[^0-9.-]'), '');
      return sum + (double.tryParse(cleaned) ?? 0.0);
    });

    String totalBookingsCount = totalBooking?.toString() ?? "${dataList.length}";
    String totalEarningSum = totalEarning != null
        ? totalEarning.toStringAsFixed(2)
        : calculatedFares.toStringAsFixed(2);

    String subAddress = subData?.address ?? "N/A";
    String subEmail = subData?.email ?? "N/A";
    String subPhone = subData?.telephoneNumber ?? "N/A";
    String subMobile = subData?.emergencyContactNumber ?? "N/A";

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
                      child: Text("INCOME",
                          style: outFitRegular(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ))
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
                          _infoText("MOBILE: ", subPhone.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TOTAL BOOKINGS: ", totalBookingsCount),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoText("EMAIL: ", subEmail.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TELEPHONE: ", subMobile.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TOTAL FARES: ", "£ $totalEarningSum"),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Table(
                    border: TableBorder.all(color: Colors.black.withOpacity(0.2)),
                    columnWidths: const {
                      0: FlexColumnWidth(1.2), // REF #
                      1: FlexColumnWidth(1.5), // DATETIME
                      2: FlexColumnWidth(1.2), // VEHICLE
                      3: FlexColumnWidth(3.0), // PICKUP
                      4: FlexColumnWidth(3.0), // DROPOFF
                      5: FlexColumnWidth(1.2), // FARES
                    },
                    children: [
                      // Header Row
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _tableCell("REF #", isHeader: true),
                          _tableCell("DATETIME", isHeader: true),
                          _tableCell("VEHICLE", isHeader: true),
                          _tableCell("PICKUP", isHeader: true),
                          _tableCell("DROPOFF", isHeader: true),
                          _tableCell("FARES", isHeader: true),
                        ],
                      ),

                      // Data Rows
                      ...dataList.map((item) {
                        // Datetime formatting
                        String formattedDateTime = "-";
                        if (item.pickupDate != null) {
                          String date = DateFormat('dd-MM-yyyy').format(item.pickupDate!);
                          String time = item.pickupTime ?? "";
                          formattedDateTime = "$date\n$time".trim();
                        }

                        // Fare handling
                        String currentFare = (item.fares == null || item.fares!.trim().isEmpty)
                            ? "£0.00"
                            : "£${item.fares}";

                        return TableRow(
                          children: [
                            _tableCell(item.referenceNumber ?? "-"),
                            _tableCell(formattedDateTime),
                            _tableCell((item.vehicle ?? "-").toUpperCase()),
                            _tableCell((item.pickup ?? "-").toUpperCase()),
                            _tableCell((item.dropoff ?? "-").toUpperCase()),
                            _tableCell(currentFare),
                          ],
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          )),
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