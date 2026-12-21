import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';

import '../../../../component/networks/api.dart';
import '../../../administration/model/list_subsDiary.dart';
import '../../model/get_bulk_commission_model.dart' as comm_bulk;
import '../../model/get_bulk_rent_model.dart' as rent_bulk;
import '../../model/update_driver_commission_model.dart';
import '../../model/update_driver_rent_model.dart';
import '../driver_commission/driver_commission_preview_screen.dart';
import '../driver_commission/driver_rent_preview_screen.dart';

Future<dynamic> fetchBulkDriverViewModel({
  required dynamic item,
  required bool isCommission,
  String fromDate = "",
  String toDate = "",
  int? defaultSubsidiaryId,
}) async {
  final int? driverId = item.driverId ?? item.driver?.id;
  final List lineItems = isCommission
      ? (item.driverCommissionLineitems ?? [])
      : (item.driverRentLineitems ?? []);

  final results = await Future.wait([
    driverId != null
        ? Api().get("drivers/getbyid/$driverId").catchError((_) => null)
        : Future.value(null),
    ...lineItems.map<Future<dynamic>>((l) => l.bookingId != null
        ? Api().get("bookings/getbyid/${l.bookingId}").catchError((_) => null)
        : Future.value(null)),
  ]);

  dynamic driverRes = results.first;
  if (driverId != null && (driverRes == null || driverRes.statusCode != 200)) {
    driverRes = await Api()
        .get("drivers/getbyid", queryParameters: {"id": driverId})
        .catchError((_) => null);
  }
  dynamic driverData = driverRes?.data;
  if (driverData is String) {
    try {
      driverData = jsonDecode(driverData);
    } catch (_) {}
  }
  final driverMap =
  (driverRes != null && driverRes.statusCode == 200 && driverData is Map)
      ? driverData["driver"] as Map?
      : null;
  print("Bulk Driver Lookup ($driverId) -> status: ${driverRes?.statusCode}, email: ${driverMap?["email"]}");

  if (driverMap != null) {
    final box = GetStorage();
    box.write(
      isCommission ? 'temp_driver_commission_mobile' : 'temp_driver_rent_mobile',
      driverMap['mobile']?.toString() ?? '',
    );
    box.write(
      isCommission
          ? 'temp_driver_commission_telephone'
          : 'temp_driver_rent_telephone',
      driverMap['telephone']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toBookingMap(int idx, dynamic line) {
    final res = results[idx + 1];
    Map<String, dynamic>? raw;
    try {
      dynamic resData = res?.data;
      if (resData is String) resData = jsonDecode(resData);
      if (res != null && res.statusCode == 200 && resData is Map) {
        final b = resData["booking"];
        raw = b is List && b.isNotEmpty
            ? Map<String, dynamic>.from(b.first as Map)
            : (b is Map ? Map<String, dynamic>.from(b) : null);
      }
    } catch (e) {
      print("Bulk Booking Parse Error (${line.bookingId}): $e");
    }
    return {
      "id": int.tryParse((raw?["id"] ?? line.bookingId)?.toString() ?? ""),
      "reference_number": raw?["reference_number"]?.toString(),
      "pickup_date": raw?["pickup_date"]?.toString(),
      "pickup_time": raw?["pickup_time"]?.toString(),
      "pickup": raw?["pickup"]?.toString(),
      "dropoff": raw?["dropoff"]?.toString(),
      "viapoints": raw?["viapoints"] is String ? raw!["viapoints"] : null,
      "name": raw?["name"]?.toString(),
      "fares": (raw?["fares"] ?? line.fares)?.toString(),
      "parking_charges":
      (raw?["parking_charges"] ?? line.parkingCharges)?.toString(),
      "waiting_charges":
      (raw?["waiting_charges"] ?? line.waitingCharges)?.toString(),
      "extra_drop_charges":
      (raw?["extra_drop_charges"] ?? line.extraDropCharges)?.toString(),
      "congestion_charges":
      (raw?["congestion_charges"] ?? line.congestionCharges)?.toString(),
      "total_charges":
      (raw?["total_charges"] ?? line.totalCharges)?.toString(),
      "commission": raw?["commission"] is bool ? raw!["commission"] : true,
      "journey_type": raw?["journey_type"] is Map
          ? {"journey_type": raw!["journey_type"]["journey_type"]?.toString()}
          : null,
      "payment_type": raw?["payment_type"] is Map
          ? {"name": raw!["payment_type"]["name"]?.toString()}
          : (line.paymentType != null
          ? {"name": line.paymentType.toString()}
          : null),
      "vehicle_type": raw?["vehicle_type"] is Map
          ? {"name": raw!["vehicle_type"]["name"]?.toString()}
          : null,
      "account": raw?["account"] is Map
          ? {"name": raw!["account"]["name"]?.toString()}
          : null,
    };
  }

  final now = DateTime.now();
  final subId = defaultSubsidiaryId ??
      int.tryParse(driverMap?["subsidiary_id"]?.toString() ?? "");

  if (isCommission) {
    return UpdateDriverCommissionByIdModel(
      status: true,
      driverCommission: UpdateDriverCommission(
        transactionNumber: "",
        transactionDate: now,
        driverId: driverId,
        jobsTotal: item.jobsTotal?.toString(),
        commissionTotal: item.commissionTotal?.toString(),
        cashJobsTotal: item.cashJobsTotal?.toString(),
        accountJobsTotal: item.accountJobsTotal?.toString(),
        owed: item.owed?.toString(),
        oldBalance: item.oldBalance?.toString(),
        currentBalance: item.currentBalance?.toString(),
        fromDate: fromDate.isNotEmpty ? DateTime.tryParse(fromDate) : null,
        toDate: toDate.isNotEmpty ? DateTime.tryParse(toDate) : null,
        lastModified: now,
        driver: CommissionDriver(
          id: driverId,
          username:
          item.driver?.username ?? driverMap?["username"]?.toString(),
          name: item.driver?.name ?? driverMap?["name"]?.toString(),
          email: driverMap?["email"]?.toString(),
          driverCommission: item.driver?.driverCommission ??
              int.tryParse(driverMap?["driver_commission"]?.toString() ?? ""),
          subsidiaryId: subId,
        ),
        driverCommissionLineitems: List.generate(
          lineItems.length,
              (i) => DriverCommissionLineitem(
            bookingId: lineItems[i].bookingId,
            booking: CommissionBooking.fromJson(toBookingMap(i, lineItems[i])),
          ),
        ),
      ),
    );
  }

  // return DriverRentByIdModel(
  //   status: true,
  //   driverRent: DriverRent(
  //     transactionNumber: "",
  //     transactionDate: now,
  //     driverId: driverId,
  //     jobsTotal: item.jobsTotal?.toString(),
  //     rentTotal: item.rentTotal?.toString(),
  //     cashJobsTotal: item.cashJobsTotal?.toString(),
  //     accountJobsTotal: item.accountJobsTotal?.toString(),
  //     owed: item.owed?.toString(),
  //     oldBalance: item.oldBalance?.toString(),
  //     currentBalance: item.currentBalance?.toString(),
  //     fromDate: fromDate.isNotEmpty ? DateTime.tryParse(fromDate) : null,
  //     toDate: toDate.isNotEmpty ? DateTime.tryParse(toDate) : null,
  //     lastModified: now.toIso8601String().split("T").first,
  //     driver: DriverUpdate(
  //       id: driverId,
  //       username: item.driver?.username ?? driverMap?["username"]?.toString(),
  //       name: item.driver?.name ?? driverMap?["name"]?.toString(),
  //       email: driverMap?["email"]?.toString(),
  //       driverCommission: item.driver?.driverRent ??
  //           int.tryParse(driverMap?["driver_commission"]?.toString() ?? ""),
  //       subsidiaryId: subId,
  //     ),
  //     driverRentLineitems: List.generate(
  //       lineItems.length,
  //           (i) => DriverRentLineitem(
  //         bookingId: lineItems[i].bookingId,
  //         booking: BookingRent.fromJson(toBookingMap(i, lineItems[i])),
  //       ),
  //     ),
  //   ),
  // );
}

class BulkDriverPreviewScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const BulkDriverPreviewScreen({super.key, required this.data});

  @override
  State<BulkDriverPreviewScreen> createState() =>
      _BulkDriverPreviewScreenState();
}

class _BulkDriverPreviewScreenState extends State<BulkDriverPreviewScreen> {
  bool _isLoading = true;
  dynamic _resolvedModel;
  Subsidiaries? _subsidiary;

  bool get _isCommission => widget.data["is_commission"] == true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final subMap = widget.data["subsidiary"];
    if (subMap is Map) {
      _subsidiary = Subsidiaries.fromJson(Map<String, dynamic>.from(subMap));
    }

    final rawItem = widget.data["item"];
    if (rawItem is Map) {
      final itemMap = Map<String, dynamic>.from(rawItem);
      final parsedItem = _isCommission
          ? comm_bulk.Datum.fromJson(itemMap)
          : rent_bulk.Datum.fromJson(itemMap);
      _resolvedModel = await fetchBulkDriverViewModel(
        item: parsedItem,
        isCommission: _isCommission,
        fromDate: widget.data["from_date"]?.toString() ?? "",
        toDate: widget.data["to_date"]?.toString() ?? "",
        defaultSubsidiaryId: _subsidiary?.id,
      );
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_resolvedModel == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text("NO DATA FOUND")),
      );
    }
    return _isCommission
        ? DriverCommissionViewScreen(
      commission:
      (_resolvedModel as UpdateDriverCommissionByIdModel)
          .driverCommission,
      subsidiary: _subsidiary,
    )
        : DriverRentViewScreen(
      rent: (_resolvedModel as DriverRentByIdModel).driverRent,
      subsidiary: _subsidiary,
    );
  }
}