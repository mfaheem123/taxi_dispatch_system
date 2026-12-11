import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../component/color.dart';
import '../../../component/textStyle.dart';
import '../../administration/model/list_subsDiary.dart';
import '../controller/report_controller.dart';
import 'model/pco_driver_model.dart';
import 'model/pco_vehicle_model.dart';

class PcoViewData {
  final bool isDriver;
  final Subsidiaries? subsidiary;
  final List<dynamic> bookings;

  PcoViewData({
    required this.isDriver,
    this.subsidiary,
    required this.bookings,
  });

  factory PcoViewData.fromJson(Map<String, dynamic> json) {
    final bool driver = json["is_driver"] ?? false;
    final rawList = (json["bookings"] as List?) ?? [];

    return PcoViewData(
      isDriver: driver,
      subsidiary: json["subsidiary"] == null
          ? null
          : Subsidiaries.fromJson(json["subsidiary"]),
      bookings: driver
          ? PcoDriverModel.fromJson({"bookings": rawList}).bookings ?? []
          : PcoVehicleModel.fromJson({"bookings": rawList}).bookings ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
    "is_driver": isDriver,
    "subsidiary": subsidiary?.toJson(),
    "bookings": bookings.map((e) => e.toJson()).toList(),
  };
}

class PcoViewScreen extends StatefulWidget {
  final PcoViewData? pcoData;

  const PcoViewScreen({super.key, this.pcoData});

  @override
  State<PcoViewScreen> createState() => _PcoViewScreenState();
}

class _PcoViewScreenState extends State<PcoViewScreen> {
  PcoViewData? pcoData;
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  static const double _scrollStep = 80.0;

  @override
  void initState() {
    super.initState();
    pcoData = widget.pcoData;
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

    final Subsidiaries? sub =
        pcoData?.subsidiary ?? controller?.selectedSubsidiary;

    final bool showDriver = pcoData?.isDriver ??
        ((controller?.showDriverTable ?? false) ||
            (controller?.pcoDriverModel?.bookings?.isNotEmpty ?? false));

    final List bookings = pcoData?.bookings ??
        (showDriver
            ? (controller?.pcoDriverModel?.bookings ?? [])
            : (controller?.pcoVehicleModel?.bookings ?? []));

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
              padding: const EdgeInsets.all(25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/cabflow_logo.png', height: 45),
                  const SizedBox(height: 8),
                  Center(
                    child: Text("PCO",
                      style: outFitRegular(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoText("", (sub?.address ?? "").toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("MOBILE: ",  (sub?.emergencyContactNumber ?? "").toUpperCase()),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoText("EMAIL: ", (sub?.email ?? "").toUpperCase()),
                          const SizedBox(height: 5),
                          _infoText("TELEPHONE: ",   (sub?.telephoneNumber ?? "").toUpperCase()),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // Table
                  if (showDriver)
                    _buildDriverTable(bookings)
                  else
                    _buildVehicleTable(bookings),
                ],
              ),
            ),
          )),
    );
  }

  Widget _buildDriverTable(List bookings) {
    if (bookings.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Text("NO DRIVER PCO DATA FOUND"),
        ),
      );
    }

    return Table(
      border: TableBorder.all(color: Colors.grey.shade400, width: 1),
      children: [
        TableRow(
          decoration: BoxDecoration(color: DynamicColors.primaryClr),
          children: [
            _cell("DRIVER USERNAME", isHeader: true),
            _cell("DRIVER NAME", isHeader: true),
            _cell("VEHICLE NUMBER", isHeader: true),
            _cell("VEHICLE TYPE", isHeader: true),
            _cell("PRIVATE HIRE DRIVER LICENCE NUMBER", isHeader: true),
            _cell("FIRST NAME", isHeader: true),
            _cell("LAST NAME", isHeader: true),
          ],
        ),
        ...bookings.map((b) {
          return TableRow(
            children: [
              _cell(b.username ?? ""),
              _cell(b.driverName ?? ""),
              _cell(b.vehicleNumber ?? ""),
              _cell(b.vehicleType ?? ""),
              _cell(b.phcDriverNumber ?? ""),
              _cell(b.firstName ?? ""),
              _cell(b.lastName ?? ""),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildVehicleTable(List bookings) {
    if (bookings.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Text("NO VEHICLE PCO DATA FOUND"),
        ),
      );
    }

    return Table(
      border: TableBorder.all(color: Colors.grey.shade400, width: 1),
      children: [
        TableRow(
          decoration: BoxDecoration(color: DynamicColors.primaryClr),
          children: [
            _cell("VRM", isHeader: true),
            _cell("VEHICLE MAKE", isHeader: true),
            _cell("VEHICLE TYPE", isHeader: true),
            _cell("VEHICLE LICENCE NUMBER", isHeader: true),
          ],
        ),
        ...bookings.map((b) {
          return TableRow(
            children: [
              _cell(b.vehicleNumber ?? "-"),
              _cell(b.vehicleMake ?? "-"),
              _cell(b.vehicleType ?? "-"),
              _cell(b.phcVehicleNumber ?? "-"),
            ],
          );
        }),
      ],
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


  Widget _cell(
      String text, {
        bool isHeader = false,
        bool isBold = false,
        TextAlign align = TextAlign.center,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Container(
        alignment: align == TextAlign.center
            ? Alignment.center
            : (align == TextAlign.right
            ? Alignment.centerRight
            : Alignment.centerLeft),
        child: Text(
          text.toUpperCase(),
          textAlign: align,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isHeader ? 14 : 13,
            fontWeight:
            (isHeader || isBold) ? FontWeight.bold : FontWeight.normal,
            color: isHeader ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}