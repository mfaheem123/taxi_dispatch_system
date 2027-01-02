


import 'dart:async';
import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';

import '../../component/networks/api.dart';
import '../dashboard_view/Controller/dashboard_controller.dart';
import '../dashboard_view/models/dashboard_table_model.dart';

class BookingController extends GetxController{

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> menu bar controller

  DashboardController menuBarController = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo complete booking functionality


  /// bool variables
  ///
  RxBool completeValue = false.obs;
  RxBool cancelledValue = false.obs;
  RxBool incompleteValue = false.obs;

  RxBool missedValue = false.obs;
  RxBool declinedValue = false.obs;
  RxBool waitingValue = false.obs;
  RxBool preDispatchValue = false.obs;

  /// text fields editing controllers
  final enterKeyboardController = TextEditingController();


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo complete booking functionality




/// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Pre Booking

  RxList<BookingObjectData> preBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> preBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? dashboardTableModelData;
  RxBool preBookingLoad = false.obs;
  RxInt preBookingCurrentPage = 1.obs;
  RxInt preBookingTotalPages = 1.obs;
  final int dashboardTableLimit = 20;

  final referenceNumber = TextEditingController();
  final pickupDate = TextEditingController();
  final pickupTime = TextEditingController();
  final name = TextEditingController();
  final pickup = TextEditingController();
  final dropOff = TextEditingController();
  final accountName = TextEditingController();
  final driverName = TextEditingController();
  final notes = TextEditingController();
  final fares = TextEditingController();
  final bookingStatus = TextEditingController();
  final journeyType = TextEditingController();
  final paymentType = TextEditingController();
  final vehicleTypeName = TextEditingController();
  final subsidiary = TextEditingController();


  final int tableId = 2;

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Reusable Tab Fetching API

  Future<DashboardTableModel?> fetchBookingTab({
    required int tabId,
    required RxBool loadRx,
    required RxInt totalPagesRx,
    required RxList<BookingObjectData> allListRx,
    required RxList<BookingObjectData> filteredListRx,
    required int page,
    required int limit,
    required Map<String, dynamic> queryParameters,
    String? customPath,
    bool auth = false,
  }) async {
    loadRx(true);
    String path = customPath ?? "bookings/getbytabs/$tabId";
    var response = await Api().get(
      path,
      sendCompanyId: true,
      queryParameters: queryParameters,
      auth: auth,
    );

    DashboardTableModel? modelData;
    if (response != null && response.statusCode == 200) {
      modelData = DashboardTableModel.fromJson(response.data);
      totalPagesRx.value = modelData.totalPages ?? 1;
      allListRx.value = modelData.data ?? [];
      filteredListRx.value = allListRx;
    }
    loadRx(false);
    update();
    return modelData;
  }

  Map<String, dynamic> _buildCommonQueryParams({
    required int page,
    required int limit,
    required TextEditingController refNum,
    required TextEditingController pDate,
    required TextEditingController pTime,
    required TextEditingController pName,
    required TextEditingController pPickup,
    required TextEditingController pDropOff,
    required TextEditingController pAccountName,
    required TextEditingController pDriverName,
    required TextEditingController pPaymentType,
    required TextEditingController pVehicleTypeName,
    required TextEditingController pNotes,
    required TextEditingController pFares,
    required TextEditingController pBookingStatus,
    required TextEditingController pJourneyType,
    required TextEditingController pSubsidiary,
    String? bookingSource,
  }) {
    final map = <String, dynamic>{
      "page": page,
      "limit": limit,
      "reference_number": refNum.text,
      "pickup_date": pDate.text,
      "pickup_time": pTime.text,
      "name": pName.text,
      "pickup": pPickup.text,
      "dropoff": pDropOff.text,
      "account_name": pAccountName.text,
      "driver_name": pDriverName.text,
      "payment_type": pPaymentType.text,
      "vehicle_type_name": pVehicleTypeName.text,
      "notes": pNotes.text,
      "fares": pFares.text,
      "booking_status": pBookingStatus.text,
      "journey_type": pJourneyType.text,
      "subsidiary": pSubsidiary.text,
    };
    if (bookingSource != null) {
      map["booking_source"] = bookingSource;
    }
    return map;
  }

  getDashboardTableData() async {
    dashboardTableModelData = await fetchBookingTab(
      tabId: tableId,
      loadRx: preBookingLoad,
      totalPagesRx: preBookingTotalPages,
      allListRx: preBookingAll,
      filteredListRx: preBookingFiltered,
      page: preBookingCurrentPage.value,
      limit: dashboardTableLimit,
      queryParameters: _buildCommonQueryParams(
        page: preBookingCurrentPage.value,
        limit: dashboardTableLimit,
        refNum: referenceNumber,
        pDate: pickupDate,
        pTime: pickupTime,
        pName: name,
        pPickup: pickup,
        pDropOff: dropOff,
        pAccountName: accountName,
        pDriverName: driverName,
        pPaymentType: paymentType,
        pVehicleTypeName: vehicleTypeName,
        pNotes: notes,
        pFares: fares,
        pBookingStatus: bookingStatus,
        pJourneyType: journeyType,
        pSubsidiary: subsidiary,
      ),
    );
  }

  void preBookingPageChange(int page) {
    preBookingCurrentPage.value = page;
    getDashboardTableData();
  }

  void onSearchpreBooking() {
    preBookingCurrentPage.value = 1;
    getDashboardTableData();
  }


///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> web Booking

  RxList<BookingObjectData> webBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> webBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? webBookingModelData;

  RxBool webBookingLoad = false.obs;
  RxInt webBookingCurrentPage = 1.obs;
  RxInt webBookingTotalPages = 1.obs;
  final int webBookingLimit = 20;

  final webreferenceNumber = TextEditingController();
  final webpickupDate = TextEditingController();
  final webpickupTime = TextEditingController();
  final webname = TextEditingController();
  final webpickup = TextEditingController();
  final webdropOff = TextEditingController();
  final webaccountName = TextEditingController();
  final webdriverName = TextEditingController();
  final webnotes = TextEditingController();
  final webfares = TextEditingController();
  final webbookingStatus = TextEditingController();
  final webjourneyType = TextEditingController();
  final webpaymentType = TextEditingController();
  final webvehicleTypeName = TextEditingController();
  final websubsidiary = TextEditingController();

  final int webBookId = 7;
  getWebBookingData() async {
    webBookingModelData = await fetchBookingTab(
      tabId: webBookId,
      loadRx: webBookingLoad,
      totalPagesRx: webBookingTotalPages,
      allListRx: webBookingAll,
      filteredListRx: webBookingFiltered,
      page: webBookingCurrentPage.value,
      limit: webBookingLimit,
      queryParameters: _buildCommonQueryParams(
        page: webBookingCurrentPage.value,
        limit: webBookingLimit,
        refNum: webreferenceNumber,
        pDate: webpickupDate,
        pTime: webpickupTime,
        pName: webname,
        pPickup: webpickup,
        pDropOff: webdropOff,
        pAccountName: webaccountName,
        pDriverName: webdriverName,
        pPaymentType: webpaymentType,
        pVehicleTypeName: webvehicleTypeName,
        pNotes: webnotes,
        pFares: webfares,
        pBookingStatus: webbookingStatus,
        pJourneyType: webjourneyType,
        pSubsidiary: websubsidiary,
      ),
    );
  }
  void webBookingPageChange(int page) {
    webBookingCurrentPage.value = page;
    getWebBookingData();
  }
  void webBookingonSearch() {
    webBookingCurrentPage.value = 1;
    getWebBookingData();
  }




  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Completed Bookings

  RxList<BookingObjectData> completedBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> completedBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? completedBookingModelData;
  RxBool completedBookingLoad = false.obs;
  RxInt completedBookingCurrentPage = 1.obs;
  RxInt completedBookingTotalPages = 1.obs;
  final int completedBookingLimit = 20;

  final completedSource = TextEditingController();
  final completedreferenceNumber = TextEditingController();
  final completedpickupDate = TextEditingController();
  final completedpickupTime = TextEditingController();
  final completedname = TextEditingController();
  final completedpickup = TextEditingController();
  final completeddropOff = TextEditingController();
  final completedaccountName = TextEditingController();
  final completeddriverName = TextEditingController();
  final completednotes = TextEditingController();
  final completedfares = TextEditingController();
  final completedbookingStatus = TextEditingController();
  final completedjourneyType = TextEditingController();
  final completedpaymentType = TextEditingController();
  final completedvehicleTypeName = TextEditingController();
  final completedsubsidiary = TextEditingController();

  final int completedBookId = 4;
  getcompletedBookingData() async {
    completedBookingModelData = await fetchBookingTab(
      tabId: completedBookId,
      loadRx: completedBookingLoad,
      totalPagesRx: completedBookingTotalPages,
      allListRx: completedBookingAll,
      filteredListRx: completedBookingFiltered,
      page: completedBookingCurrentPage.value,
      limit: completedBookingLimit,
      queryParameters: _buildCommonQueryParams(
        page: completedBookingCurrentPage.value,
        limit: completedBookingLimit,
        refNum: completedreferenceNumber,
        pDate: completedpickupDate,
        pTime: completedpickupTime,
        pName: completedname,
        pPickup: completedpickup,
        pDropOff: completeddropOff,
        pAccountName: completedaccountName,
        pDriverName: completeddriverName,
        pPaymentType: completedpaymentType,
        pVehicleTypeName: completedvehicleTypeName,
        pNotes: completednotes,
        pFares: completedfares,
        pBookingStatus: completedbookingStatus,
        pJourneyType: completedjourneyType,
        pSubsidiary: completedsubsidiary,
        bookingSource: completedSource.text,
      ),
    );
  }

  void completedBookingPageChange(int page) {
    completedBookingCurrentPage.value = page;
    getcompletedBookingData();
  }

  void completedBookingonSearch() {
    completedBookingCurrentPage.value = 1;
    getcompletedBookingData();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Multi Bookings

  RxList<BookingObjectData> multiBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> multiBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? multiBookingModelData;
  RxBool multiBookingLoad = false.obs;
  RxInt multiBookingCurrentPage = 1.obs;
  RxInt multiBookingTotalPages = 1.obs;
  final int multiBookingLimit = 20;


  final multipickupDate = TextEditingController();
  final multipickupTime = TextEditingController();
  final multiCustomerName = TextEditingController();
  final multipickup = TextEditingController();
  final multidropOff = TextEditingController();
  final multiMobile = TextEditingController();

  final int multiBookId = 9;
  getMultiBookingData() async {
    multiBookingModelData = await fetchBookingTab(
      tabId: multiBookId,
      loadRx: multiBookingLoad,
      totalPagesRx: multiBookingTotalPages,
      allListRx: multiBookingAll,
      filteredListRx: multiBookingFiltered,
      page: multiBookingCurrentPage.value,
      limit: multiBookingLimit,
      customPath: "bookings/multi-bookings",
      queryParameters: {
        "page": multiBookingCurrentPage.value,
        "limit": multiBookingLimit,
        "pickup_date": multipickupDate.text,
        "pickup_time": multipickupTime.text,
        "customer": multiCustomerName.text,
        "pickup": multipickup.text,
        "dropoff": multidropOff.text,
        "mobile": multiMobile.text,
      },
    );
  }

  void multiBookingPageChange(int page) {
    multiBookingCurrentPage.value = page;
    getMultiBookingData();
  }

  void multiBookingonSearch() {
    multiBookingCurrentPage.value = 1;
    getMultiBookingData();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Multi Booking | Update

  /// Rows of the reservations table on MULTI BOOKING | UPDATE
  /// (edit_multi_booking.dart), one per booking in the multi booking.
  /// `datetime`, `ref` and `jt` are the table's columns; the rest is what the
  /// row's view (eye) icon shows in MultiReservationAlert.
  RxList<Map<String, String>> multiReservations = <Map<String, String>>[].obs;
  RxBool multiReservationsLoad = false.obs;

  /// Header search values of the reservations table, sent to the API as
  /// query parameters: `reference_number` (REF #), `pickup_date` (DATETIME)
  /// and `journey_type_id` (J/T).
  final Map<String, String> multiReservationSearch = {};
  String? _multiReservationsId;
  Timer? _multiSearchDebounce;
  int _multiReservationsRequest = 0;

  /// Called on each keystroke in a header search box; reloads the table
  /// once typing pauses.
  void searchMultiReservations(String key, String value) {
    multiReservationSearch[key] = value.trim();
    _multiSearchDebounce?.cancel();
    // A date still being typed ("05-1") isn't searched yet; the API only
    // gets whole dates.
    if (key == 'pickup_date' &&
        value.trim().isNotEmpty &&
        _searchDate(value) == null) {
      return;
    }
    // A cleared box reloads at once (that filter is simply dropped); typing
    // waits for a pause so each keystroke doesn't hit the API.
    if (value.trim().isEmpty) {
      getMultiReservations(_multiReservationsId);
      return;
    }
    _multiSearchDebounce = Timer(const Duration(milliseconds: 500),
        () => getMultiReservations(_multiReservationsId));
  }

  /// DATETIME search → the `yyyy-MM-dd` the API takes (e.g. 2026-11-05).
  /// The user can type it the easy way:
  ///   * as the table shows it: `THU 05-11-26` or `05-11-26`
  ///   * day-month(-year) with `-`, `/`, `.` or spaces: `5/11`, `05.11.2026`
  ///     (no year → this year; a 2-digit year → 20xx)
  ///   * digits only: `0511`, `051126`, `05112026`
  ///   * already in API form: `2026-11-05`
  /// Returns null while the text isn't a whole, real date yet.
  String? _searchDate(String text) {
    // Drop a weekday name ("THU") and anything else that isn't part of a date.
    final cleaned = text.replaceAll(RegExp(r'[A-Za-z]'), ' ').trim();
    if (cleaned.isEmpty) return null;
    final thisYear = DateTime.now().year;

    int? day, month, year;
    final parts = cleaned
        .split(RegExp(r'[\s\-/.]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.any((p) => int.tryParse(p) == null)) return null;

    if (parts.length == 1) {
      final d = parts.first;
      if (d.length == 4) {
        day = int.parse(d.substring(0, 2));
        month = int.parse(d.substring(2, 4));
        year = thisYear;
      } else if (d.length == 6 || d.length == 8) {
        day = int.parse(d.substring(0, 2));
        month = int.parse(d.substring(2, 4));
        year = int.parse(d.substring(4));
      } else {
        return null;
      }
    } else if (parts.length == 2) {
      // Two-digit month, so "05-1" (half way to "05-11") isn't read as
      // 5 January while the user is still typing.
      if (parts[1].length != 2) return null;
      day = int.parse(parts[0]);
      month = int.parse(parts[1]);
      year = thisYear;
    } else if (parts.length == 3) {
      if (parts[0].length == 4) {
        // yyyy-MM-dd
        year = int.parse(parts[0]);
        month = int.parse(parts[1]);
        day = int.parse(parts[2]);
      } else {
        day = int.parse(parts[0]);
        month = int.parse(parts[1]);
        if (parts[2].length != 2 && parts[2].length != 4) return null;
        year = int.parse(parts[2]);
      }
    } else {
      return null;
    }
    if (year < 100) year += 2000;

    // Reject impossible dates (31-02, month 13...): DateTime would roll them
    // over into another day instead of failing.
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// J/T search → journey type id. Takes an id, or a name such as "O/W"
  /// (exact match first, then the first name starting with the text).
  /// null when nothing matches.
  String? _searchJourneyTypeId(String text) {
    if (int.tryParse(text) != null) return text;
    final types = menuBarController.dashboardAllData?.journeyTypes ?? [];
    final t = text.toUpperCase();
    final match = types.firstWhereOrNull(
            (j) => (j.journeyType ?? '').toUpperCase() == t) ??
        types.firstWhereOrNull(
            (j) => (j.journeyType ?? '').toUpperCase().startsWith(t));
    return match?.id?.toString();
  }

  /// Loads the bookings of [multiBookingId] into [multiReservations],
  /// filtered by [multiReservationSearch]. [clearSearch] starts without
  /// filters (when the screen opens).
  Future<void> getMultiReservations(String? multiBookingId,
      {bool clearSearch = false}) async {
    if (clearSearch) {
      _multiSearchDebounce?.cancel();
      multiReservationSearch.clear();
    }
    _multiReservationsId = multiBookingId;
    final request = ++_multiReservationsRequest;
    multiReservations.clear();
    if (multiBookingId == null || multiBookingId.isEmpty) return;

    final ref = multiReservationSearch['reference_number'] ?? '';
    // Sent as yyyy-MM-dd; an unfinished date is left out.
    final date = _searchDate(multiReservationSearch['pickup_date'] ?? '');
    final journey = multiReservationSearch['journey_type_id'] ?? '';
    String? journeyId;
    if (journey.isNotEmpty) {
      journeyId = _searchJourneyTypeId(journey);
      // A journey type that doesn't exist matches no booking.
      if (journeyId == null) return;
    }

    multiReservationsLoad.value = true;
    try {
      final response = await Api().interceptorGet(
        'bookings/multi-bookings-id',
        queryParameters: {
          'multiBookingId': multiBookingId,
          'company_id': Api.singleton.globalCompanyId,
          if (ref.isNotEmpty) 'reference_number': ref,
          if (date != null) 'pickup_date': date,
          if (journeyId != null) 'journey_type_id': journeyId,
        },
      );
      // A newer search was started while this one was in flight.
      if (request != _multiReservationsRequest) return;
      final data = response?.data;
      final List rawBookings =
          (data is Map && data['bookings'] is List) ? data['bookings'] : const [];
      multiReservations.value = rawBookings
          .map((e) => _multiReservationRow(
              BookingObjectData.fromJson(Map<String, dynamic>.from(e))))
          .toList();
    } catch (e) {
      debugPrint('Multi booking reservations failed: $e');
      BotToast.showText(text: 'Could not load reservations');
    } finally {
      if (request == _multiReservationsRequest) {
        multiReservationsLoad.value = false;
      }
    }
  }

  /// Endpoint that applies the multi booking form to the ticked bookings.
  static const String multiReservationsUpdateUrl =
      'bookings/multi-update';

  RxBool multiReservationsSaving = false.obs;

  /// Posts [form], the MULTI BOOKING | UPDATE screen's own controller (not
  /// the dashboard's), for the bookings in [ids]
  /// ("[1, 2]"). Always sends pickup / dropoff with lat/lng, date and time;
  /// every other field (vias, customer, account, vehicle, driver, fares,
  /// charges, alerts, ...) only when filled. Keys match bookings/add.
  /// Reloads [multiReservations] for [multiBookingId] on success.
  Future<bool> updateMultiReservations({
    required DashboardController form,
    required List<String> ids,
    required String time,
    String leadTime = '',
    String? multiBookingId,
    String? stripeCustomerId,
  }) async {
    if (ids.isEmpty) {
      BotToast.showText(text: 'Select at least one reservation');
      return false;
    }
    final pickup = form.pickupController.text.trim();
    final dropoff = form.dropOffController.text.trim();
    // Same source as the dashboard save: the route markers hold the
    // coordinates of the picked (or loaded) addresses.
    final pickupMarker =
        form.markers.firstWhereOrNull((m) => m.type == 'pickup');
    final dropoffMarker =
        form.markers.firstWhereOrNull((m) => m.type == 'dropOff');
    if (pickup.isEmpty || dropoff.isEmpty) {
      BotToast.showText(text: 'Please select pickup and drop location first');
      return false;
    }
    if (pickupMarker == null || dropoffMarker == null) {
      BotToast.showText(
          text: 'Pickup / drop location has no coordinates, select it again');
      return false;
    }
    // TIME and LEAD come from the multi booking screen's own fields, not the
    // dashboard form's shared controllers.
    time = time.trim();
    leadTime = leadTime.trim();
    // No time entered: use the pickup time of the first selected job (ids
    // are in table order), as loaded from the API into multiReservations.
    if (time.isEmpty) {
      final firstJob =
          multiReservations.firstWhereOrNull((r) => r['id'] == ids.first);
      time = _hhmm(firstJob?['time']);
    }
    if (time.isEmpty) {
      BotToast.showText(text: 'Please enter pickup time');
      return false;
    }

    // Vias: built exactly like bookings/add — postViaListConfig turns the
    // form's viaPoints (address, name, mobile, lat/lng) into viaPostList.
    if (form.viaPoints.isNotEmpty) {
      await form.postViaListConfig();
    } else {
      form.viaPostList.clear();
    }

    // Restricted drivers, child seats, extra fares (notes) and driver
    // attributes from the SETTINGS / CHILD SEATS alerts, built the same way
    // as bookings/add. That method also appends the dashboard's multi
    // reservation days to multiReservationTemp, which this screen doesn't
    // send, so those additions are dropped again.
    final multiTempBefore = form.multiReservationTemp.length;
    await form.restrictedDriversListConfig();
    if (form.multiReservationTemp.length > multiTempBefore) {
      form.multiReservationTemp.removeRange(
          multiTempBefore, form.multiReservationTemp.length);
    }

    String t(TextEditingController c) => c.text.trim();
    final distance = form.totalDistance.value.trim();
    final eta = form.totalTimeDuration.value.trim();

    // Keys as in DashboardController.postDashboardApi (bookings/add); each
    // optional field is only sent when it has a value.
    final formData = <String, dynamic>{
      'ids': jsonEncode(ids.map((id) => int.tryParse(id) ?? id).toList()),

      // Pickup / dropoff / vias
      'pickup': pickup,
      if (form.dashboardZoneValue != null)
        'pickup_plot': form.dashboardZoneValue!.id,
      if (t(form.pickUpNoteController).isNotEmpty)
        'pickup_door_number': t(form.pickUpNoteController),
      'pickup_latitude': pickupMarker.point.latitude,
      'pickup_longitude': pickupMarker.point.longitude,
      'dropoff': dropoff,
      if (form.dashboardDZoneValue != null)
        'dropoff_plot': form.dashboardDZoneValue!.id,
      if (t(form.dropUpNoteController).isNotEmpty)
        'dropoff_door_number': t(form.dropUpNoteController),
      'dropoff_latitude': dropoffMarker.point.latitude,
      'dropoff_longitude': dropoffMarker.point.longitude,
      if (form.viaPostList.isNotEmpty)
        'viapoints': jsonEncode(form.viaPostList),

      // Customer
      if (t(form.nameController).isNotEmpty) 'name': t(form.nameController),
      if (t(form.emailController).isNotEmpty) 'email': t(form.emailController),
      if (t(form.mobileController).isNotEmpty)
        'mobile': t(form.mobileController),
      if (t(form.telController).isNotEmpty) 'telephone': t(form.telController),

      // Date / time / journey (always O/W on this screen)
      'pickup_date':
          DateFormat('yyyy-MM-dd').format(form.pickUpDate ?? DateTime.now()),
      'pickup_time': time,
      if (leadTime.isNotEmpty) 'lead_time': leadTime,
      if (form.selectJourneyTypeValue != null)
        'journey_type_id': form.selectJourneyTypeValue!.id,

      // Account / payment / vehicle / driver
      if (form.selectAccountValue != null)
        'account_id': form.selectAccountValue!.id,
      if (form.selectDepartmentData != null)
        'department': form.selectDepartmentData!.id,
      if (form.selectPaymentTypeValue != null)
        'payment_type_id': form.selectPaymentTypeValue!.id,
      if (form.selectVehicleValue != null)
        'vehicle_type_id': form.selectVehicleValue!.id,
      if (form.selectEscortValue != null)
        'escort_id': form.selectEscortValue!.id,
      if (form.selectOrderValue != null)
        'order_number': form.selectOrderValue is Map
            ? form.selectOrderValue['order_number']
            : form.selectOrderValue.toString(),
      if (t(form.bookedByController).isNotEmpty)
        'booked_by': t(form.bookedByController),
      if (form.selectDriverValue != null)
        'driver_id': form.selectDriverValue!.id,

      // Passengers / luggage
      if (t(form.passController).isNotEmpty)
        'passengers': t(form.passController),
      if (t(form.luggController).isNotEmpty)
        'luggages': t(form.luggController),
      if (t(form.sluggController).isNotEmpty)
        'hand_luggages': t(form.sluggController),

      // Fare, route
      if (t(form.slugController).isNotEmpty) 'fares': t(form.slugController),
      if (eta.isNotEmpty) 'eta': eta,
      if (distance.isNotEmpty) 'miles': distance,

      // Alerts: SETTINGS (extra fares, restrictions, attributes),
      // CHILD SEATS, EXTRA INFO
      if (form.restrictedDrivers.isNotEmpty)
        'restricted_drivers': jsonEncode(form.restrictedDrivers),
      if (form.childSeatList.isNotEmpty)
        'child_seat': jsonEncode(form.childSeatList),
      if (form.bookingAttributesList.isNotEmpty)
        'driver_attributes': jsonEncode(form.bookingAttributesList),
      if (form.extraFaresList.isNotEmpty)
        'notes': jsonEncode(form.extraFaresList),
      if (t(form.parkingChargesController).isNotEmpty)
        'parking_charges': t(form.parkingChargesController),
      if (t(form.congestionChargesController).isNotEmpty)
        'congestion_charges': t(form.congestionChargesController),
      if (t(form.meetGreetController).isNotEmpty)
        'meet_and_greet': t(form.meetGreetController),
      if (t(form.waitingChargesController).isNotEmpty)
        'waiting_charges': t(form.waitingChargesController),
      if (t(form.extraDropChargesController).isNotEmpty)
        'extra_drop_charges': t(form.extraDropChargesController),
      if (t(form.creditCardChargesController).isNotEmpty)
        'credit_card_charges': t(form.creditCardChargesController),
      if (t(form.companyPriceController).isNotEmpty)
        'company_price': t(form.companyPriceController),
      if (t(form.specialRequirementsController).isNotEmpty)
        'special_instructions': t(form.specialRequirementsController),

      if (t(form.parkingChargesReturnController).isNotEmpty && form.selectJourneyTypeValue!.id == 3)
        'return_parking_charges': t(form.parkingChargesReturnController),
      if (t(form.congestionChargesReturnController).isNotEmpty && form.selectJourneyTypeValue!.id == 3)
        'return_congestion_charges': t(form.congestionChargesReturnController),
      if (t(form.waitingChargesReturnController).isNotEmpty && form.selectJourneyTypeValue!.id == 3)
        'return_waiting_charges': t(form.waitingChargesReturnController),
      if (t(form.extraDropChargesReturnController).isNotEmpty && form.selectJourneyTypeValue!.id == 3)
        'return_extra_drop_charges': t(form.extraDropChargesReturnController),
      if (t(form.meetGreetReturnController).isNotEmpty && form.selectJourneyTypeValue!.id == 3)
        'return_meet_and_greet': t(form.meetGreetReturnController),
      if (stripeCustomerId != null && stripeCustomerId.trim().isNotEmpty)
        'stripe_customer_id': stripeCustomerId.trim(),
    };

    print(formData);
    multiReservationsSaving.value = true;
    try {
      final response = await Api().post(
        formData,
        multiReservationsUpdateUrl,
        // multiPart: true,
        sendCompanyId: true,
      );
      final ok = response != null &&
          (response.statusCode == 200 || response.statusCode == 201);
      if (ok) {
        // Closed when the user logged out while the save was in flight.
        if (!form.isClosed) form.refreshPostAllFields();
        BotToast.showText(text: 'RESERVATIONS UPDATED SUCCESSFULLY');
        await getMultiReservations(multiBookingId);
      } else {
        BotToast.showText(text: 'Could not update reservations');
      }
      return ok;
    } catch (e) {
      debugPrint('Multi booking update failed: $e');
      BotToast.showText(text: 'Could not update reservations');
      return false;
    } finally {
      multiReservationsSaving.value = false;
    }
  }

  /// "10:30:00" / "10:30" → "10:30" (the HH:mm the booking API takes);
  /// anything else is returned trimmed, null → "".
  String _hhmm(String? value) {
    final v = (value ?? '').trim();
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(v);
    if (m == null) return v;
    return '${m.group(1)!.padLeft(2, '0')}:${m.group(2)}';
  }

  Map<String, String> _multiReservationRow(BookingObjectData b) {
    String up(String? v) => (v ?? '').toUpperCase();
    String num(int? v) => v?.toString() ?? '';
    final tableDate = b.pickupDate == null
        ? ''
        : DateFormat('EEE dd-MM-yy').format(b.pickupDate!).toUpperCase();
    final driverName = up(b.driver?.name);
    final driverUser = up(b.driver?.username);
    return {
      'id': b.id ?? '',
      'datetime': '$tableDate ${b.pickupTime ?? ''}'.trim(),
      'ref': b.referenceNumber ?? '',
      'jt': up(b.journeyType?.journeyType),
      'pickup': up(b.pickup),
      // The booking form saves PICKUP / DROPOFF NOTES as the door numbers.
      'pickup_notes': up(b.pickupDoorNumber),
      'dropoff': up(b.dropoff),
      'dropoff_notes': up(b.dropoffDoorNumber),
      'name': up(b.name),
      'email': up(b.email),
      'mobile': b.mobile ?? '',
      'telephone': b.telephone ?? '',
      'date': b.pickupDate == null
          ? ''
          : DateFormat('yyyy-MM-dd').format(b.pickupDate!),
      'time': b.pickupTime ?? '',
      'lead': b.leadTime ?? '',
      'payment_type': up(b.paymentType?.name),
      'fares': b.fares ?? '',
      'vehicle': up(b.vehicleType?.name),
      'driver': driverUser.isEmpty && driverName.isEmpty
          ? ''
          : '$driverUser ($driverName)'.trim(),
      'passengers': num(b.passengers),
      'luggages': num(b.luggages),
      'hand_luggages': num(b.handLuggages),
      'account': up(b.account?.name),
    };
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> App Bookings

  RxList<BookingObjectData> appBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> appBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? appBookingModelData;
  RxBool appBookingLoad = false.obs;
  RxInt appBookingCurrentPage = 1.obs;
  RxInt appBookingTotalPages = 1.obs;
  final int appBookingLimit = 20;
  final appreferenceNumber = TextEditingController();
  final apppickupDate = TextEditingController();
  final apppickupTime = TextEditingController();
  final appname = TextEditingController();
  final apppickup = TextEditingController();
  final appdropOff = TextEditingController();
  final appaccountName = TextEditingController();
  final appdriverName = TextEditingController();
  final appnotes = TextEditingController();
  final appfares = TextEditingController();
  final appbookingStatus = TextEditingController();
  final appjourneyType = TextEditingController();
  final apppaymentType = TextEditingController();
  final appvehicleTypeName = TextEditingController();
  final appsubsidiary = TextEditingController();


  final int appBookId = 8;
  getAppBookingData() async {
    appBookingModelData = await fetchBookingTab(
      tabId: appBookId,
      loadRx: appBookingLoad,
      totalPagesRx: appBookingTotalPages,
      allListRx: appBookingAll,
      filteredListRx: appBookingFiltered,
      page: appBookingCurrentPage.value,
      limit: appBookingLimit,
      queryParameters: _buildCommonQueryParams(
        page: appBookingCurrentPage.value,
        limit: appBookingLimit,
        refNum: appreferenceNumber,
        pDate: apppickupDate,
        pTime: apppickupTime,
        pName: appname,
        pPickup: apppickup,
        pDropOff: appdropOff,
        pAccountName: appaccountName,
        pDriverName: appdriverName,
        pPaymentType: apppaymentType,
        pVehicleTypeName: appvehicleTypeName,
        pNotes: appnotes,
        pFares: appfares,
        pBookingStatus: appbookingStatus,
        pJourneyType: appjourneyType,
        pSubsidiary: appsubsidiary,
      ),
    );
  }

  void appBookingPageChange(int page) {
    appBookingCurrentPage.value = page;
    getAppBookingData();
  }

  void appBookingonSearch() {
    appBookingCurrentPage.value = 1;
    getAppBookingData();
  }


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Trash Bookings

  RxList<BookingObjectData> trashBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> trashBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? trashBookingModelData;
  RxBool trashBookingLoad = false.obs;
  RxInt trashBookingCurrentPage = 1.obs;
  RxInt trashBookingTotalPages = 1.obs;
  final int trashBookingLimit = 20;

  final trashreferenceNumber = TextEditingController();
  final trashpickupDate = TextEditingController();
  final trashpickupTime = TextEditingController();
  final trashname = TextEditingController();
  final trashpickup = TextEditingController();
  final trashdropOff = TextEditingController();
  final trashaccountName = TextEditingController();
  final trashdriverName = TextEditingController();
  final trashnotes = TextEditingController();
  final trashfares = TextEditingController();
  final trashbookingStatus = TextEditingController();
  final trashjourneyType = TextEditingController();
  final trashpaymentType = TextEditingController();
  final trashvehicleTypeName = TextEditingController();
  final trashsubsidiary = TextEditingController();


  final int trashBookId = 11;
  getTrashBookingData() async {
    trashBookingModelData = await fetchBookingTab(
      tabId: trashBookId,
      loadRx: trashBookingLoad,
      totalPagesRx: trashBookingTotalPages,
      allListRx: trashBookingAll,
      filteredListRx: trashBookingFiltered,
      page: trashBookingCurrentPage.value,
      limit: trashBookingLimit,
      queryParameters: _buildCommonQueryParams(
        page: trashBookingCurrentPage.value,
        limit: trashBookingLimit,
        refNum: trashreferenceNumber,
        pDate: trashpickupDate,
        pTime: trashpickupTime,
        pName: trashname,
        pPickup: trashpickup,
        pDropOff: trashdropOff,
        pAccountName: trashaccountName,
        pDriverName: trashdriverName,
        pPaymentType: trashpaymentType,
        pVehicleTypeName: trashvehicleTypeName,
        pNotes: trashnotes,
        pFares: trashfares,
        pBookingStatus: trashbookingStatus,
        pJourneyType: trashjourneyType,
        pSubsidiary: trashsubsidiary,
      ),
    );
  }

  void trashBookingPageChange(int page) {
    trashBookingCurrentPage.value = page;
    getTrashBookingData();
  }

  void trashBookingonSearch() {
    trashBookingCurrentPage.value = 1;
    getTrashBookingData();
  }




  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Pending Bookings

  RxList<BookingObjectData> pendingBookingAll = <BookingObjectData>[].obs;
  RxList<BookingObjectData> pendingBookingFiltered = <BookingObjectData>[].obs;
  DashboardTableModel? pendingBookingModelData;
  RxBool pendingBookingLoad = false.obs;
  RxInt pendingBookingCurrentPage = 1.obs;
  RxInt pendingBookingTotalPages = 1.obs;
  final int pendingBookingLimit = 20;

  final pendingSource = TextEditingController();
  final pendingreferenceNumber = TextEditingController();
  final pendingpickupDate = TextEditingController();
  final pendingpickupTime = TextEditingController();
  final pendingname = TextEditingController();
  final pendingpickup = TextEditingController();
  final pendingdropOff = TextEditingController();
  final pendingaccountName = TextEditingController();
  final pendingdriverName = TextEditingController();
  final pendingnotes = TextEditingController();
  final pendingfares = TextEditingController();
  final pendingbookingStatus = TextEditingController();
  final pendingjourneyType = TextEditingController();
  final pendingpaymentType = TextEditingController();
  final pendingvehicleTypeName = TextEditingController();
  final pendingsubsidiary = TextEditingController();


  final int pendingBookId = 10;
  getPendingBookingData() async {
    pendingBookingModelData = await fetchBookingTab(
      tabId: pendingBookId,
      loadRx: pendingBookingLoad,
      totalPagesRx: pendingBookingTotalPages,
      allListRx: pendingBookingAll,
      filteredListRx: pendingBookingFiltered,
      page: pendingBookingCurrentPage.value,
      limit: pendingBookingLimit,
      auth: true,
      queryParameters: _buildCommonQueryParams(
        page: pendingBookingCurrentPage.value,
        limit: pendingBookingLimit,
        refNum: pendingreferenceNumber,
        pDate: pendingpickupDate,
        pTime: pendingpickupTime,
        pName: pendingname,
        pPickup: pendingpickup,
        pDropOff: pendingdropOff,
        pAccountName: pendingaccountName,
        pDriverName: pendingdriverName,
        pPaymentType: pendingpaymentType,
        pVehicleTypeName: pendingvehicleTypeName,
        pNotes: pendingnotes,
        pFares: pendingfares,
        pBookingStatus: pendingbookingStatus,
        pJourneyType: pendingjourneyType,
        pSubsidiary: pendingsubsidiary,
        bookingSource: pendingSource.text,
      ),
    );
  }

  void pendingBookingPageChange(int page) {
    pendingBookingCurrentPage.value = page;
    getPendingBookingData();
  }

  void pendingBookingonSearch() {
    pendingBookingCurrentPage.value = 1;
    getPendingBookingData();
  }


  deleteBooking(dynamic id) async {
    var response = await Api().delete("bookings/delete/$id");
    if (response.statusCode == 200) {
      BotToast.showText(text: "BOOKING DELETED SUCCESSFULLY!");
      print(json.encode(response.data));
    }
  }

  deleteTrashBooking(dynamic id) async {
    var response = await Api().delete("bookings/permenant-delete/$id");
    if (response.statusCode == 200) {
      BotToast.showText(text: "BOOKING DELETED SUCCESSFULLY!");
      print(json.encode(response.data));
    }
  }

}