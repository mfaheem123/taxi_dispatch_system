import 'package:bot_toast/bot_toast.dart';
import 'package:get/get.dart';

import '../../component/networks/api.dart';
import '../administration/model/list_subsDiary.dart';
import 'booking_audit_model.dart';

class BookingAuditController extends GetxController {
  final int bookingId;

  BookingAuditController({required this.bookingId});

  // State
  RxBool isLoading = true.obs;
  RxString errorMessage = ''.obs;

  // Data
  BookingAuditModel? auditData;
  BookingDetailModel? bookingDetail;
  DriverDetailModel? driverDetail;
  Subsidiaries? subsidiaryDetail;
  int? _bookingSubsidiaryId;
  Subsidiaries? _embeddedSubsidiary;

  // Status timeline map (status name -> timestamp)
  final Map<String, String?> statusTimeline = {
    'ON ROUTE': null,
    'ARRIVED': null,
    'POB': null,
    'COMPLETED': null,
  };

  @override
  void onInit() {
    super.onInit();
    loadAllData();
  }

  Future<void> loadAllData() async {
    isLoading(true);
    errorMessage('');

    try {
      // 1 & 2. Fetch Audit Data, Booking Data, and Subsidiaries in parallel
      final subsidiaryFuture = Api()
          .get('subsidiaries/get', sendCompanyId: true)
          .catchError((_) => null);

      await Future.wait<void>([
        _fetchAuditData(),
        _fetchBookingData(),
      ]);
      // Keep subsidiary resolution after bookingDetail so we can match subsidiaryId.
      final subRes = await subsidiaryFuture;
      _resolveSubsidiary(subRes);

      // 3. If driver is assigned, fetch Driver Data (drivers/getbyid/...)
      final assignedDriverId = bookingDetail?.driverId;
      if (assignedDriverId != null && assignedDriverId > 0) {
        await _fetchDriverData(assignedDriverId);
      } else {
        driverDetail = null;
      }

      // 4. Populate status timeline from activities
      _buildTimelineFromActivities();
    } catch (e) {
      errorMessage('Failed to load audit data: $e');
      BotToast.showText(text: 'Error loading audit data');
    } finally {
      isLoading(false);
    }
  }

  Future<void> _fetchAuditData() async {
    try {
      var response = await Api().get(
        "audits/booking",
        queryParameters: {'booking_id': bookingId},
      );

      if (response != null && response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          auditData = BookingAuditModel.fromJson(data);
        }
      }
    } catch (e) {
      print("Error in _fetchAuditData: $e");
    }
  }

  Future<void> _fetchBookingData() async {
    try {
      // Try path param first: bookings/getbyid/$bookingId
      var response = await Api().get("bookings/getbyid/$bookingId");
      if (response == null || response.statusCode != 200) {
        // Fallback to query param
        response = await Api().get(
          "bookings/getbyid",
          queryParameters: {'id': bookingId},
        );
      }

      if (response != null && response.statusCode == 200) {

        final data = response.data;
        if (data is Map<String, dynamic>) {
          bookingDetail = BookingDetailModel.fromJson(data);
          _extractSubsidiaryFromBookingJson(data);
        }
      }
    } catch (e) {
      print("Error in _fetchBookingData: $e");
    }
  }

  void _extractSubsidiaryFromBookingJson(Map<String, dynamic> json) {
    _bookingSubsidiaryId = null;
    _embeddedSubsidiary = null;
    dynamic rawBooking = json;
    if (json['booking'] is List && (json['booking'] as List).isNotEmpty) {
      rawBooking = json['booking'][0];
    } else if (json['booking'] is Map) {
      rawBooking = json['booking'];
    } else if (json['data'] is Map) {
      rawBooking = json['data'];
    }
    if (rawBooking is Map) {
      _bookingSubsidiaryId = int.tryParse(
        (rawBooking['subsidiary_id'] ?? rawBooking['subsidiaryId'] ?? '')
            .toString(),
      );
      if (rawBooking['subsidiary'] is Map) {
        final subMap =
            Map<String, dynamic>.from(rawBooking['subsidiary'] as Map);
        _embeddedSubsidiary = Subsidiaries.fromJson(subMap);
        _bookingSubsidiaryId ??= _embeddedSubsidiary?.id;
      }
    }
  }

  void _resolveSubsidiary(dynamic subRes) {
    subsidiaryDetail = null;
    try {
      if (subRes != null && subRes.statusCode == 200) {
        final parsed = SubsDiaryModel.fromJson(subRes.data);
        final list = parsed.subsidiaries ?? const <Subsidiaries>[];
        if (list.isNotEmpty) {
          if (_bookingSubsidiaryId != null) {
            subsidiaryDetail =
                list.firstWhereOrNull((s) => s.id == _bookingSubsidiaryId);
          }
          if (subsidiaryDetail == null &&
              bookingDetail?.subsidiaryName != null) {
            final targetName =
                bookingDetail!.subsidiaryName!.trim().toLowerCase();
            subsidiaryDetail = list.firstWhereOrNull(
              (s) => (s.name ?? '').trim().toLowerCase() == targetName,
            );
          }
          subsidiaryDetail ??= _embeddedSubsidiary ?? list.first;
        }
      }
    } catch (e) {
      print("Error in _resolveSubsidiary: $e");
    }
    subsidiaryDetail ??= _embeddedSubsidiary;
  }

  Future<void> _fetchDriverData(int driverId) async {
    try {
      // Try path param: drivers/getbyid/$driverId
      var response = await Api().get("drivers/getbyid/$driverId");
      if (response == null || response.statusCode != 200) {
        // Fallback to query param
        response = await Api().get(
          "drivers/getbyid",
          queryParameters: {'id': driverId},
        );
      }

      if (response != null && response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          driverDetail = DriverDetailModel.fromJson(data);
        }
      }
    } catch (e) {
      print("Error in _fetchDriverData: $e");
    }
  }

  void _buildTimelineFromActivities() {
    statusTimeline['ON ROUTE'] = null;
    statusTimeline['ARRIVED'] = null;
    statusTimeline['POB'] = null;
    statusTimeline['COMPLETED'] = null;

    if (auditData == null || auditData!.activities.isEmpty) return;

    for (var act in auditData!.activities) {
      final desc = (act.activityDescription ?? '').toLowerCase();
      final time = act.time;

      if (desc.contains('on route') || desc.contains('en route')) {
        statusTimeline['ON ROUTE'] ??= time;
      } else if (desc.contains('arrived')) {
        statusTimeline['ARRIVED'] ??= time;
      } else if (desc.contains('pob') || desc.contains('passenger on board') || desc.contains('passenger on-board')) {
        statusTimeline['POB'] ??= time;
      } else if (desc.contains('completed')) {
        statusTimeline['COMPLETED'] ??= time;
      }
    }
  }

  Future<void> refresh() => loadAllData();
}
