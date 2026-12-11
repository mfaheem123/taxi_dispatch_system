import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:intl/intl.dart';
import '../../../component/color.dart';
import '../../../component/networks/api.dart';
import '../../../component/textStyle.dart';
import '../../administration/model/list_subsDiary.dart';
import '../controller/report_controller.dart';
import 'model/company_income_model.dart';

class CompanyIncomeContent extends StatefulWidget {
  final CompanyDatum? data;
  final List<CompanyDatum>? companyDataList;
  final Subsidiaries? subsidiary;

  const CompanyIncomeContent({super.key, this.data, this.companyDataList, this.subsidiary});

  @override
  State<CompanyIncomeContent> createState() => _CompanyIncomeContentState();
}

class _CompanyIncomeContentState extends State<CompanyIncomeContent> {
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
  void didUpdateWidget(covariant CompanyIncomeContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subsidiary != null && widget.subsidiary != _subsidiary) {
      setState(() {
        _subsidiary = widget.subsidiary;
      });
    }
  }

  Future<void> _fetchSubsidiaryDetails() async {
    if (_subsidiary != null) return;

    if (Get.isRegistered<ReportController>()) {
      final ctrl = Get.find<ReportController>();
      if (ctrl.apiSelectedSubsidiary != null) {
        if (mounted) {
          setState(() {
            _subsidiary = ctrl.apiSelectedSubsidiary;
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
              _subsidiary = matched;
            });
          }

          if (Get.isRegistered<ReportController>()) {
            final ctrl = Get.find<ReportController>();
            ctrl.apiSelectedSubsidiary = matched;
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

    final subData = _subsidiary ??
        (Get.isRegistered<ReportController>()
            ? Get.find<ReportController>().apiSelectedIncomeSubsidiary
            : null);

    var dataList = widget.companyDataList ?? controller?.companyIncomeModel?.data ?? [];
    var totalsData = controller?.companyIncomeModel?.totals;

    String totalBookingsCount = totalsData?.totalBookings?.toString() ?? "${dataList.length}";
    double calculatedFares = dataList.fold(0.0, (sum, item) {
      final cleaned = (item.fares ?? "0").replaceAll(RegExp(r'[^0-9.-]'), '');
      return sum + (double.tryParse(cleaned) ?? 0.0);
    });

    String totalEarningSum = totalsData?.totalEarnings != null
        ? totalsData!.totalEarnings!.toStringAsFixed(2)
        : calculatedFares.toStringAsFixed(2);

    // String totalBookingsCount = controller.companyIncomeModel?.totals?.totalBookings?.toString() ?? "${dataList.length}";
    // String totalEarningSum = controller.companyIncomeModel?.totals?.totalEarnings != null
    //     ? controller.companyIncomeModel!.totals!.totalEarnings!.toStringAsFixed(2)
    //     : "0.00";

    String address = dataList.isNotEmpty ? (subData?.address ?? "-").toUpperCase() : "-";
    String email = dataList.isNotEmpty ? (subData?.email ?? "-").toUpperCase() : "-";
    String mobile = dataList.isNotEmpty ? (subData?.emergencyContactNumber ?? "-") : "-";
    String telephone = dataList.isNotEmpty ? (subData?.telephoneNumber ?? "-") : "-";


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
                      child: Text("COMPANY INCOME",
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
                          _infoText("", address.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("MOBILE: ", mobile.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TOTAL BOOKINGS: ", totalBookingsCount),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoText("EMAIL: ", email.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TELEPHONE: ", telephone.toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TOTAL FARES: ", "£ $totalEarningSum"),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  Table(
                    border: TableBorder.all(color: Colors.black.withOpacity(0.2)),
                    columnWidths: const {
                      0: FlexColumnWidth(1.2), // REF #
                      1: FlexColumnWidth(1.5), // DATETIME
                      2: FlexColumnWidth(2.5), // PICKUP
                      3: FlexColumnWidth(2.5), // DROPOFF
                      4: FlexColumnWidth(1),  // VEH
                      5: FlexColumnWidth(1),  // DRV
                      6: FlexColumnWidth(1),   // ACC
                      7: FlexColumnWidth(1),   // FARE
                      8: FlexColumnWidth(1),   // PC
                      9: FlexColumnWidth(1), // WC
                      10: FlexColumnWidth(1),// EDC
                      11: FlexColumnWidth(1),// MG
                      12: FlexColumnWidth(1),  // CC
                      13: FlexColumnWidth(1),  // TOTAL
                    },
                    children: [
                      // Header Row
                      TableRow(
                        decoration: BoxDecoration(color: DynamicColors.primaryClr),
                        children: [
                          _tableCell("REF #", isHeader: true),
                          _tableCell("DATETIME", isHeader: true),
                          _tableCell("PICKUP", isHeader: true),
                          _tableCell("DROPOFF", isHeader: true),
                          _tableCell("VEHICLE", isHeader: true),
                          _tableCell("DRIVER", isHeader: true),
                          _tableCell("ACCOUNT", isHeader: true),
                          _tableCell("FARE", isHeader: true),
                          _tableCell("PC", isHeader: true),
                          _tableCell("WC", isHeader: true),
                          _tableCell("EDC", isHeader: true),
                          _tableCell("M&G", isHeader: true),
                          _tableCell("CC", isHeader: true),
                          _tableCell("TOTAL", isHeader: true),
                        ],
                      ),

                      // Data Rows
                      ...dataList.map((item) {

                        String formattedDateTime = "-";
                        if (item.pickupDate != null) {
                          String date = DateFormat('dd-MM-yyyy').format(item.pickupDate!);
                          String time = item.pickupTime ?? "";
                          formattedDateTime = "$date\n$time".trim();
                        }

                        String currentFare = (item.fares == null || item.fares!.trim().isEmpty)
                            ? "£0.00"
                            : "£${item.fares}";

                        return TableRow(
                          children: [
                            _tableCell(item.referenceNumber ?? "-"),
                            _tableCell(formattedDateTime),
                            _tableCell((item.pickup ?? "-").toUpperCase()),
                            _tableCell((item.dropoff ?? "-").toUpperCase()),
                            _tableCell((item.vehicleType?.name ?? "-").toUpperCase()),
                            _tableCell((item.driver?.name ?? "-").toUpperCase()),
                            _tableCell((item.account?.name ?? "-").toUpperCase()),
                            _tableCell("£${item.fares?.toString() ?? ''}"),
                            _tableCell("£${item.parkingCharges?.toString() ?? ''}"),
                            _tableCell("£${item.waitingCharges?.toString() ?? ''}"),
                            _tableCell("£${item.extraDropCharges?.toString() ?? ''}"),
                            _tableCell("£${item.meetAndGreet?.toString() ?? ''}"),
                            _tableCell("£${item.congestionCharges?.toString() ?? ''}"),
                            _tableCell("£${item.totalCharges?.toString() ?? ''}"),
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