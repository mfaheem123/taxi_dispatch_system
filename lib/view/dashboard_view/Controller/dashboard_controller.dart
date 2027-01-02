import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/component/images.dart';
import 'package:dashboard_new1/component/networks/api.dart';
import 'package:dashboard_new1/view/dashboard_view/models/dashboard_model.dart';
import 'package:dashboard_new1/view/dashboard_view/models/seeZoneOnMap.dart';
import 'package:dashboard_new1/view/dashboard_view/models/zone_plot_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../Model/via_point.dart';
import '../../accounts/model/list_escort_model.dart' show EscortModel, Escorts;
import '../../../alert/child_seats_alert.dart';
import '../../../component/marker_class.dart';
import '../../../component/networks/Url.dart';
import '../../../component/time_duration_method.dart';
import '../../../tabbarview.dart';
import '../../cli_new_designing.dart';
import '../../controller/cli_controller.dart';
import '../../locations_view/Model/location_types_zoneModel.dart';
import '../../locations_view/controller/locations_controller.dart';
import '../../setting/company_configuration_view/alert_createbooking.dart';
import '../../setting/model/company_configuration_model.dart';
import '../../auth/Controller/auth_controller.dart';
import '../models/account_darshboard_model.dart';
import '../models/all_addresses_model.dart';
import 'package:dashboard_new1/view/customer/model/restricDriver.dart';
import '../../../controller/fob_controller.dart';
import '../models/checkDriverSinBinModel.dart';
import '../../drivers_view/model/driver_attribute_model.dart';
import '../models/dashboard_table_model.dart' hide Employee, DriverAttribute;
import '../models/jobs_details_model.dart';
import '../models/tracking_drivers_model.dart';
import '../models/users_phone_numbers_model.dart';
import '../widgets/via_location.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../administration/model/user_model.dart';
import '../models/sms_email_search_model.dart';
import '../../booking_view/multi_booking_draft.dart';

RxString shortCutKeyValue = 'shortCutKey'.obs;

class DashboardController extends GetxController {
  // ══════════════════════════════════════════════════════════════════
  // Which form this instance belongs to
  // ══════════════════════════════════════════════════════════════════
  /// `null` on the dashboard's own permanent instance — the one every bare
  /// `Get.find<DashboardController>()` in the app resolves, and the one the
  /// NEW BOOKING form on the dashboard is bound to.
  ///
  /// The edit screen (edit_jobs.dart) registers a SECOND instance under a tag
  /// of its own, so opening a booking for editing gets brand new
  /// TextEditingControllers, its own polylines / markers / via points and its
  /// own selections. Before this the two screens shared one instance, so
  /// loading a job wrote it straight into whatever the operator had half typed
  /// into the new-booking form.
  ///
  /// Widgets that must follow whichever form they are sitting inside pass this
  /// to `GetBuilder<DashboardController>(tag: ...)` and resolve the instance
  /// through [BookingFormScope]; see booking_form_scope.dart.
  final String? formTag;

  DashboardController({this.formTag});

  /// Puts the dashboard's own instance in, once a user is signed in — after a
  /// login, or at start-up when a saved session is restored. Permanent, so no
  /// route being popped can take it down; [unregister] on logout does.
  static DashboardController register() => Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController(), permanent: true);


  final fobController = Get.isRegistered<FobController>()
      ? Get.find<FobController>()
      : Get.put(FobController());
  /// Deletes the dashboard's instance on logout. Its onClose closes the
  /// sockets and pollers and disposes the form's controllers, so the next
  /// login starts on a fresh one. Call it only once the signed-in screens are
  /// gone — their fields are still using its TextEditingControllers until then.
  static Future<void> unregister() async {
    MultiBookingDraft.clearAll();
    if (!Get.isRegistered<DashboardController>()) return;
    await Get.delete<DashboardController>(force: true);
  }

  /// True on the edit screen's private instance, false on the dashboard's.
  bool get isDetachedForm => formTag != null;

  /// Extra zoom levels this form's map frames the journey at, on top of the
  /// shared defaults.
  ///
  /// The map widget is shared with the dashboard and both booking screens, so
  /// the zoom cannot simply be raised in MapViewWidget — that would pull the
  /// dashboard in too. It lives here instead because the edit screen owns its
  /// own instance ([formTag]), so a value set on that instance moves only that
  /// screen's map, and because two of the four zoom decisions are made in
  /// [focusMapOnJourney] below, which the widget does not call directly on
  /// every path.
  ///
  /// 0 leaves every other call site at exactly the zoom it had before.
  double mapZoomBoost = 0;

  /// Breathing room left around the journey when [focusMapOnJourney] fits it,
  /// in logical pixels.
  ///
  /// Separate from [mapZoomBoost] because it is the only lever that tightens a
  /// LONG journey: those are bounds-driven, so raising the max zoom does
  /// nothing once the route itself is what decides the scale.
  double mapFitPadding = 60;

  static int _formTagSeq = 0;

  /// A tag no other form is using. Two edit tabs on the same booking still get
  /// an instance each, so neither can overwrite the other.
  static String newEditFormTag(int? bookingId) =>
      'editJob:${bookingId ?? 'new'}:${_formTagSeq++}';

  /// Borrows the reference data a form needs in order to BUILD — the dropdown
  /// lists and the zone overlay — off the dashboard's instance.
  ///
  /// These three are read-only lookups the whole app shares, so a detached
  /// form takes a reference to them rather than refiring three endpoints every
  /// time a booking is opened. Everything the operator can change (fields,
  /// route, markers, selections) stays the detached instance's own.
  ///
  /// `??=` rather than a straight assign: a detached form that has already
  /// fetched its own copy keeps it.
  void seedReferenceDataFrom(DashboardController source) {
    dashboardAllData ??= source.dashboardAllData;
    dashboardAccountData ??= source.dashboardAccountData;
    seeZoneOnMapModel ??= source.seeZoneOnMapModel;
    zonePlotModel ??= source.zonePlotModel;
    if (escortList.isEmpty) escortList = source.escortList;
    applyOpeningSelections();
  }

  /// The selections [dashboardData] leaves a freshly loaded form sitting on.
  ///
  /// A detached form borrows the reference data instead of calling
  /// [dashboardData], so it never ran the half of that method that picks the
  /// openers — and one of them is not optional: [dashBoardApiValidation]
  /// refuses to save without [selectSubsidiariesValue], and there is no
  /// subsidiary dropdown on the form for the operator to fix that with.
  ///
  /// Derived from [dashboardAllData] rather than copied off the dashboard's
  /// instance on purpose: copying would carry the operator's own in-progress
  /// picks into the edit form, which is the leak this whole split exists to
  /// close. `??=` throughout, so a booking already bound over these keeps its
  /// own values.
  void applyOpeningSelections() {
    final data = dashboardAllData;
    if (data == null) return;

    final subsidiaries = data.subsidiaries;
    if (subsidiaries != null && subsidiaries.isNotEmpty) {
      selectSubsidiariesValue ??= subsidiaries.first;
    }
    final paymentTypes = data.paymentTypes;
    if (paymentTypes != null && paymentTypes.isNotEmpty) {
      selectPaymentTypeValue ??= paymentTypes.first;
    }
    final journeyTypes = data.journeyTypes;
    if (journeyTypes != null && journeyTypes.isNotEmpty) {
      selectJourneyTypeValue ??= journeyTypes.first;
    }
    final vehicleTypes = data.vehicleTypes;
    if (vehicleTypes != null && vehicleTypes.isNotEmpty) {
      selectVehicleValue ??= vehicleTypes.first;
      // Return leg opens on Saloon where there is one — same as
      // [dashboardData]. The outbound leg does NOT: that method computes the
      // Saloon pick for both and then overwrites the outbound one with
      // vehicleTypes[0] on the next line, and the two forms have to agree.
      selectVehicleValueReturn ??= vehicleTypes.firstWhereOrNull(
              (v) => v.name?.toLowerCase().trim() == 'saloon') ??
          vehicleTypes.first;
    }
  }

  WebSocketChannel? _channel;
  bool isConnected = false;
  Timer? _bookingCountTimer;

  /// Every socket this controller has opened.
  ///
  /// [_channel] only ever holds the LAST connection made: connectToCli,
  /// connectToDriverLogin and connectToBusyDriver all assign to that one
  /// field, so the first two are left with no handle and closing [_channel]
  /// shut down exactly one of three. Anything that has to close them all —
  /// logout above all — goes through this list instead.
  final List<WebSocketChannel> _openSockets = [];

  /// Set by [disposeSockets], cleared by [inItStateOFController].
  ///
  /// [connectToDriverLogin] reconnects from its own `onDone`, so closing that
  /// socket is what *triggers* a fresh one. Without this flag logout could
  /// never actually stop it: the replacement is opened after [_openSockets]
  /// has been cleared, so nothing holds a handle to it and it keeps answering
  /// under the old session for the rest of the page's life.
  bool _socketsDisposed = false;

  /// Bumped on every teardown. A socket opened in generation N checks this
  /// before reconnecting, so a close that only lands after the next login has
  /// already reconnected cannot stack a second listener on top of the new one.
  int _socketGeneration = 0;

  /// Pending socket reconnect timers, so [disposeSockets] can cancel one that
  /// is waiting rather than let it fire into a session that has ended.
  Timer? _cliRetry;
  Timer? _driverLoginRetry;
  Timer? _busyDriverRetry;
  int _cliReconnectAttempts = 0;
  DateTime? _cliConnectedAt;

  /// How long to wait before retrying the driver-login socket.
  static const Duration _reconnectDelay = Duration(seconds: 5);

  /// Registers [channel] and makes sure a failed handshake stays handled.
  ///
  /// WebSocketChannel.connect returns before the connection is established, so
  /// a failure never reaches the try/catch around it - it lands on `ready`.
  /// With nothing listening there it reaches the zone as an uncaught
  /// "WebSocketChannelException: Failed to connect WebSocket", which is what
  /// logging out of a dashboard with a dead socket was throwing.
  void _trackSocket(WebSocketChannel channel, String label, Uri url) {
    _openSockets.add(channel);
    channel.ready.catchError((Object e) {
      print("$label socket connect failed - url: $url - error: $e");
    });
  }

  /// Closes [sink] without letting its failure escape, and without waiting for
  /// the close handshake - on web that only completes when the browser fires
  /// the close event, and a socket still CONNECTING never fires it.
  Future<void> _closeQuietly(WebSocketSink sink) async {
    try {
      await sink.close();
    } catch (e) {
      // A socket that already died on its own rejects here. The point is only
      // that it is not left listening, so this is not worth failing the
      // logout over.
      print("Socket close error: $e");
    }
  }

// Global company ID access karne ke liye Api singleton ka use karenge
  final String _companyId = Api.singleton.globalCompanyId;
  final Set<String> _playedBookingIds = {};
  final FocusNode driverPanelFocusNode = FocusNode(debugLabel: 'DriverPanel');
  final FocusNode saveButtonFocusNode =
      FocusNode(debugLabel: 'SaveBookingButton');
  int selectedMapButtonIndex = -1;
  bool Function()? focusFirstTableRow;

  /// Focus node of the HIDE / SHOW DASHBOARD header button, so the Tab chain
  /// (form -> drivers -> map -> this button -> booking table) can land on it.
  final FocusNode hideDashboardFocusNode =
      FocusNode(debugLabel: 'HideDashboardButton');

  // Helper method jo URL me company_id aur subsidiary_id attach karega agar sendCompanyId true ho
  /// Driver panel ka subsidiary filter. null = ALL login drivers.
  /// Booking form ki `selectSubsidiariesValue` se alag hai, taake driver panel
  /// ka filter booking ki subsidiary ko na badle.
  DashboardSubsidiaryObject? driverFilterSubsidiary;

  /// [useDriverFilter] true ho to driver panel ka filter use hota hai
  /// (driver sockets), warna purana behaviour (CLI socket).
  String _buildSocketUrl(String endpoint,
      {bool sendCompanyId = false, bool useDriverFilter = false}) {
    String finalUrl = "$socketUrl$endpoint";
    List<String> queryParams = [];
    if (sendCompanyId) {
      queryParams.add("company_id=$_companyId");
    }
    final sub = useDriverFilter ? driverFilterSubsidiary : selectSubsidiariesValue;
    if (sub != null && sub.id != null) {
      queryParams.add("subsidiary_id=${sub.id}");
    }
    if (queryParams.isNotEmpty) {
      finalUrl += (finalUrl.contains('?') ? '&' : '?') + queryParams.join('&');
    }
    return finalUrl;
  }

  /// Share icon toggle / dropdown change yahan aata hai.
  /// enabled=false  -> filter hat jata hai, ALL login drivers
  /// enabled=true   -> selected (ya default) subsidiary ke drivers
  void setDriverSubsidiaryFilter(bool enabled,
      {DashboardSubsidiaryObject? subsidiary}) {
    if (!enabled) {
      driverFilterSubsidiary = null;
    } else {
      driverFilterSubsidiary =
          subsidiary ?? driverFilterSubsidiary ?? selectSubsidiariesValue;
    }
    onSubsidiaryChanged(driverFilterSubsidiary?.id);
    update();
  }

  void onSubsidiaryChanged(int? subsidiaryId) {
    getAllOnlineDrivers(subsidiaryId: subsidiaryId, clearExisting: true);
    connectToDriverLogin(sendCompanyId: true);
    connectToBusyDriver(sendCompanyId: true);
  }

  bool _matchesSelectedSubsidiaryData(DashboardDriverObject driver) {
    if (driverFilterSubsidiary == null || driverFilterSubsidiary!.id == null) {
      return true;
    }
    if (driver.subsidiaryId == null) return true;
    return driver.subsidiaryId.toString() ==
        driverFilterSubsidiary!.id.toString();
  }

  bool _matchesSelectedSubsidiaryMap(Map<String, dynamic> data) {
    if (driverFilterSubsidiary == null || driverFilterSubsidiary!.id == null) {
      return true;
    }
    final subId = data['subsidiary_id'] ?? data['subsidiaryId'];
    if (subId == null) return true;
    return subId.toString() == driverFilterSubsidiary!.id.toString();
  }



  void _mergeDriverData(DashboardDriverObject target, Map<String, dynamic> json) {
    if (json['name'] != null && json['name'].toString().isNotEmpty) {
      target.name = json['name'].toString();
    }
    if (json['username'] != null && json['username'].toString().isNotEmpty) {
      target.username = json['username'].toString();
    }
    if (json['zone'] != null) {
      target.zone = json['zone'].toString();
    }
    if (json['latitude'] != null && json['latitude'].toString().isNotEmpty) {
      target.latitude = json['latitude'].toString();
    }
    if (json['longitude'] != null && json['longitude'].toString().isNotEmpty) {
      target.longitude = json['longitude'].toString();
    }
    if (json['booking_status'] != null) {
      target.bookingStatus = json['booking_status'].toString();
    }
    if (json['session_status'] != null) {
      target.sessionStatus = json['session_status'].toString();
    }
    if (json['driver_status'] != null) {
      target.driverStatus = json['driver_status'].toString();
    }
    if (json['vehicle_type'] != null && json['vehicle_type'].toString().isNotEmpty) {
      target.vehicleType = json['vehicle_type'].toString();
    }
    if (json['subsidiary_id'] != null || json['subsidiaryId'] != null) {
      final sub = json['subsidiary_id'] ?? json['subsidiaryId'];
      target.subsidiaryId = sub is int ? sub : int.tryParse(sub.toString());
    }
    if (json['last_login_at'] != null) {
      target.lastLoginAt = DateTime.tryParse(json['last_login_at'].toString())?.toLocal();
    }
    if (json['has_pda'] != null) {
      target.hasPda = json['has_pda'] == true || json['has_pda'] == 1 || json['has_pda'] == '1';
    }
    if (json['vehicle_no'] != null) target.make = json['vehicle_no'].toString();
    if (json['model'] != null) target.model = json['model'].toString();
    if (json['make'] != null) target.color = json['make'].toString();
  }

  bool _isOnlineDriverStatus(String? driverStatus, String? bookingStatus) {
    final ds = (driverStatus ?? '').trim().toLowerCase();
    final bs = (bookingStatus ?? '').trim().toLowerCase();

    final busyStatuses = {'accepted', 'arrived', 'on route', 'pob', 'stc', 'busy', 'allocated', 'job assigned'};

    if (busyStatuses.contains(ds) || busyStatuses.contains(bs)) {
      return false; // Driver is busy
    }
    return true; // Driver is online / available / on break / sinbin
  }

  // void updateOrUpsertDriver(Map<String, dynamic> driverData) {
  //   final driverId = (driverData['id'] ?? driverData['driver_id'] ?? driverData['driverId'])?.toString();
  //   if (driverId == null) return;
  //   // Logged-out driver ko kabhi list mein na rakho
  //   final session = (driverData['session_status'] ?? '').toString().toLowerCase();
  //   if (session.contains('logged_out') || session == 'logout' || session == 'offline') {
  //     removeDriver(driverId);
  //     return;
  //   }
  //   if (!_matchesSelectedSubsidiaryMap(driverData)) return;
  //
  //   DashboardDriverObject? existingDriver;
  //   int onlineIdx = onlineDriversList.indexWhere((e) => e.id?.toString() == driverId);
  //   int busyIdx = busyDriversList.indexWhere((e) => e.id?.toString() == driverId);
  //
  //   if (onlineIdx != -1) {
  //     existingDriver = onlineDriversList[onlineIdx];
  //   } else if (busyIdx != -1) {
  //     existingDriver = busyDriversList[busyIdx];
  //   } else if (dashboardAllData?.drivers != null) {
  //     int masterIdx = dashboardAllData!.drivers!.indexWhere((e) => e.id?.toString() == driverId);
  //     if (masterIdx != -1) {
  //       existingDriver = dashboardAllData!.drivers![masterIdx];
  //     }
  //   }
  //
  //   DashboardDriverObject driverToSave;
  //   if (existingDriver != null) {
  //     _mergeDriverData(existingDriver, driverData);
  //     driverToSave = existingDriver;
  //   } else {
  //     driverToSave = DashboardDriverObject.fromJson(driverData);
  //     if (driverToSave.id == null) {
  //       driverToSave.id = int.tryParse(driverId);
  //     }
  //     if (driverData['driver_status'] != null) driverToSave.driverStatus = driverData['driver_status'].toString();
  //     if (driverData['booking_status'] != null) driverToSave.bookingStatus = driverData['booking_status'].toString();
  //   }
  //
  //   bool isOnlineStatus = _isOnlineDriverStatus(driverToSave.driverStatus, driverToSave.bookingStatus);
  //
  //   if (isOnlineStatus) {
  //     busyDriversList.removeWhere((e) => e.id?.toString() == driverId);
  //     int idx = onlineDriversList.indexWhere((e) => e.id?.toString() == driverId);
  //     if (idx != -1) {
  //       onlineDriversList[idx] = driverToSave;
  //     } else {
  //       onlineDriversList.insert(0, driverToSave);
  //     }
  //   } else {
  //     onlineDriversList.removeWhere((e) => e.id?.toString() == driverId);
  //     int idx = busyDriversList.indexWhere((e) => e.id?.toString() == driverId);
  //     if (idx != -1) {
  //       busyDriversList[idx] = driverToSave;
  //     } else {
  //       busyDriversList.insert(0, driverToSave);
  //     }
  //   }
  //
  //   if (dashboardAllData?.drivers != null) {
  //     int mIdx = dashboardAllData!.drivers!.indexWhere((e) => e.id?.toString() == driverId);
  //     if (mIdx != -1) {
  //       dashboardAllData!.drivers![mIdx] = driverToSave;
  //     } else {
  //       dashboardAllData!.drivers!.add(driverToSave);
  //     }
  //   }
  // }
  /// True agar payload batata hai ke driver logout ho chuka hai.
  /// NOTE: apne backend ki `session_status` ki logout value check kar lena.
  bool _isLoggedOutSession(Map<String, dynamic> d) {
    final s = (d['session_status'] ?? '').toString().toLowerCase();
    return s.contains('logged_out') || s.contains('logout') || s == 'offline';
  }

  void updateOrUpsertDriver(Map<String, dynamic> driverData) {
    final driverId = (driverData['id'] ??
        driverData['driver_id'] ??
        driverData['driverId'])
        ?.toString();
    if (driverId == null) return;

    // Logout hua driver kabhi list mein nahi rehna chahiye
    if (_isLoggedOutSession(driverData)) {
      removeDriver(driverId);
      return;
    }

    if (!_matchesSelectedSubsidiaryMap(driverData)) return;

    DashboardDriverObject? existingDriver;
    int onlineIdx =
    onlineDriversList.indexWhere((e) => e.id?.toString() == driverId);
    int busyIdx =
    busyDriversList.indexWhere((e) => e.id?.toString() == driverId);

    if (onlineIdx != -1) {
      existingDriver = onlineDriversList[onlineIdx];
    } else if (busyIdx != -1) {
      existingDriver = busyDriversList[busyIdx];
    } else if (dashboardAllData?.drivers != null) {
      int masterIdx = dashboardAllData!.drivers!
          .indexWhere((e) => e.id?.toString() == driverId);
      if (masterIdx != -1) {
        existingDriver = dashboardAllData!.drivers![masterIdx];
      }
    }

    DashboardDriverObject driverToSave;
    if (existingDriver != null) {
      _mergeDriverData(existingDriver, driverData);
      driverToSave = existingDriver;
    } else {
      driverToSave = DashboardDriverObject.fromJson(driverData);
      driverToSave.id ??= int.tryParse(driverId);
      if (driverData['driver_status'] != null) {
        driverToSave.driverStatus = driverData['driver_status'].toString();
      }
      if (driverData['booking_status'] != null) {
        driverToSave.bookingStatus = driverData['booking_status'].toString();
      }
      // Naye driver ka status null na rahe, warna green default pe atak jata hai
      driverToSave.driverStatus ??= 'Available';
      driverToSave.bookingStatus ??= 'Available';
    }

    bool isOnlineStatus = _isOnlineDriverStatus(
        driverToSave.driverStatus, driverToSave.bookingStatus);

    if (isOnlineStatus) {
      busyDriversList.removeWhere((e) => e.id?.toString() == driverId);
      int idx =
      onlineDriversList.indexWhere((e) => e.id?.toString() == driverId);
      if (idx != -1) {
        onlineDriversList[idx] = driverToSave;
      } else {
        onlineDriversList.insert(0, driverToSave);
      }
    } else {
      onlineDriversList.removeWhere((e) => e.id?.toString() == driverId);
      int idx =
      busyDriversList.indexWhere((e) => e.id?.toString() == driverId);
      if (idx != -1) {
        busyDriversList[idx] = driverToSave;
      } else {
        busyDriversList.insert(0, driverToSave);
      }
    }

    if (dashboardAllData?.drivers != null) {
      int mIdx = dashboardAllData!.drivers!
          .indexWhere((e) => e.id?.toString() == driverId);
      if (mIdx != -1) {
        dashboardAllData!.drivers![mIdx] = driverToSave;
      } else {
        dashboardAllData!.drivers!.add(driverToSave);
      }
    }
  }


  void upsertOnlineDriver(DashboardDriverObject driver) {
    if (!_matchesSelectedSubsidiaryData(driver)) return;
    updateOrUpsertDriver(driver.toJson());
  }

  void upsertBusyDriver(DashboardDriverObject driver) {
    if (!_matchesSelectedSubsidiaryData(driver)) return;
    updateOrUpsertDriver(driver.toJson());
  }

  void _syncMasterDriversList() {
    if (dashboardAllData == null) {
      dashboardAllData = DashboardDataModel(drivers: []);
    }
    final Map<String, DashboardDriverObject> map = {};
    for (var d in [...onlineDriversList, ...busyDriversList]) {
      if (d.id != null) {
        map[d.id.toString()] = d;
      }
    }
    dashboardAllData!.drivers = map.values.toList();
  }

  void removeDriver(dynamic driverId) {
    final idStr = driverId?.toString();
    if (idStr == null) return;
    onlineDriversList.removeWhere((e) => e.id.toString() == idStr);
    busyDriversList.removeWhere((e) => e.id.toString() == idStr);
    if (dashboardAllData?.drivers != null) {
      dashboardAllData!.drivers!.removeWhere((e) => e.id.toString() == idStr);
    }
    if (selectDriverValue?.id?.toString() == idStr) {
      selectDriverValue = null;
    }
  }

  /// The CLI socket on its own, so a reconnect can close the previous one.
  /// Before this every reconnect stacked another live socket on top, and one
  /// CLI_OPEN then opened the call dialog once per socket.
  WebSocketChannel? _cliChannel;
  WebSocketChannel? _driverLoginChannel;
  WebSocketChannel? _busyDriverChannel;

  String? _cliConnectedUrl;
  String? _driverLoginConnectedUrl;
  String? _busyDriverConnectedUrl;

  /// Session key of the call handed off to the dashboard form.
  String? dashboardSessionKey;

  /// True while the CLI call dialog is on screen, so a second CLI_OPEN does
  /// not stack another dialog over it.
  bool _cliDialogOpen = false;

  Duration _nextCliReconnectDelay() {
    switch (_cliReconnectAttempts) {
      case 0:
      case 1:
        return const Duration(milliseconds: 500);
      case 2:
        return const Duration(seconds: 1);
      case 3:
        return const Duration(seconds: 2);
      default:
        return const Duration(seconds: 3);
    }
  }

  void _scheduleCliReconnect(
    WebSocketChannel? channel,
    int generation, {
    required bool sendCompanyId,
  }) {
    if (channel != null) {
      _openSockets.remove(channel);
      if (!identical(_cliChannel, channel)) return;
    }
    if (_socketsDisposed || isDetachedForm || generation != _socketGeneration) return;
    if (_cliRetry?.isActive == true) return;

    if (_cliConnectedAt != null &&
        DateTime.now().difference(_cliConnectedAt!) >=
            const Duration(seconds: 5)) {
      _cliReconnectAttempts = 0;
    }
    _cliConnectedAt = null;
    _cliReconnectAttempts++;

    final delay = _nextCliReconnectDelay();
    print(
      "CLI socket reconnecting in ${delay.inMilliseconds}ms "
      "(attempt $_cliReconnectAttempts)...",
    );
    _cliRetry = Timer(delay, () {
      _cliRetry = null;
      if (_socketsDisposed || isDetachedForm || generation != _socketGeneration) return;
      connectToCli(sendCompanyId: sendCompanyId);
    });
  }

  // 1. Connect To CLI
  void connectToCli({
    String? extensions,
    dynamic userId,
    bool sendCompanyId = false,
  }) {
    if (_socketsDisposed || isDetachedForm) return;

    final emp = Employee.selectedEmployee;
    final List<String> resolvedExtensions =
        (extensions != null && extensions.trim().isNotEmpty)
            ? extensions
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toSet()
                .toList()
            : (emp?.extensionNumbers ?? const <String>[]);
    final String extensionsParam = resolvedExtensions.join(',');
    final String? resolvedUserId = (userId ?? emp?.id)?.toString();

    final List<String> queryParams = [];
    if (sendCompanyId) {
      queryParams.add("company_id=$_companyId");
    }
    if (extensionsParam.isNotEmpty) {
      queryParams.add("extensions=$extensionsParam");
    }
    if (resolvedUserId != null && resolvedUserId.isNotEmpty) {
      queryParams.add("user_id=$resolvedUserId");
    }
    final String path =
        queryParams.isEmpty ? "/cli" : "/cli?${queryParams.join('&')}";
    final url = Uri.parse("$socketUrl$path");

    if (_cliChannel != null && _cliConnectedUrl == url.toString()) {
      print("CLI socket already active for url: $url");
      return;
    }

    _cliRetry?.cancel();
    _cliRetry = null;

    final previous = _cliChannel;
    _cliChannel = null;
    _cliConnectedUrl = null;
    _cliConnectedAt = null;
    if (previous != null) {
      _openSockets.remove(previous);
      _closeQuietly(previous.sink);
    }

    final generation = _socketGeneration;

    try {
      print("Connecting to CLI socket: $url");
      final channel = WebSocketChannel.connect(url);
      _cliChannel = channel;
      _cliConnectedUrl = url.toString();
      _channel = channel;
      _openSockets.add(channel);

      channel.ready.then(
        (_) {
          if (!identical(_cliChannel, channel)) return;
          _cliConnectedAt = DateTime.now();
          print("CLI socket connected - url: $url");
        },
        onError: (Object error) {
          print("CLI socket connect failed - url: $url - error: $error");
          if (identical(_cliChannel, channel)) {
            _cliConnectedUrl = null;
          }
          _scheduleCliReconnect(
            channel,
            generation,
            sendCompanyId: sendCompanyId,
          );
        },
      );

      channel.stream.listen(
        (message) {
          try {
            final data = jsonDecode(message);
            final String? event = data['event']?.toString();
            final Map<String, dynamic>? eventData =
                data['data'] is Map ? Map<String, dynamic>.from(data['data']) : null;

            if (event == "CLI_OPEN" && eventData != null) {
              final cliController = Get.isRegistered<CliController>()
                  ? Get.find<CliController>()
                  : Get.put(CliController());

              cliController.handleCliOpen(eventData);

              if (!_cliDialogOpen) {
                _cliDialogOpen = true;
                final callerId =
                    (eventData['callerId'] ?? eventData['extension'] ?? '').toString();
                showCliNewDesigningAlert(callerId).whenComplete(() {
                  _cliDialogOpen = false;
                });
              }
            } else if (event == "CLI_CALL_ENDED" && eventData != null) {
              if (Get.isRegistered<CliController>()) {
                Get.find<CliController>().handleCliCallEnded(eventData);
              }
            }
          } catch (e) {
            print("CLI socket message parse error: $e");
          }
        },
        onError: (error) {
          print("CLI socket error - url: $url - $error");
          if (identical(_cliChannel, channel)) {
            _cliConnectedUrl = null;
          }
          _scheduleCliReconnect(
            channel,
            generation,
            sendCompanyId: sendCompanyId,
          );
        },
        onDone: () {
          print("CLI socket closed - url: $url");
          if (identical(_cliChannel, channel)) {
            _cliConnectedUrl = null;
          }
          _scheduleCliReconnect(
            channel,
            generation,
            sendCompanyId: sendCompanyId,
          );
        },
      );
    } catch (e) {
      print("CLI socket connect error - url: $url - $e");
      _cliConnectedUrl = null;
      _scheduleCliReconnect(
        null,
        generation,
        sendCompanyId: sendCompanyId,
      );
    }
  }


  List<DashboardDriverObject> onlineDriversList = [];


  // 2. Connect To Driver Login
  void connectToDriverLogin({bool sendCompanyId = false}) {
    if (_socketsDisposed || isDetachedForm) return;

    final url = Uri.parse(_buildSocketUrl("/driver-login",
        sendCompanyId: sendCompanyId, useDriverFilter: true));

    if (_driverLoginChannel != null && _driverLoginConnectedUrl == url.toString()) {
      print("Driver login socket already active for url: $url");
      return;
    }

    final previous = _driverLoginChannel;
    _driverLoginChannel = null;
    _driverLoginConnectedUrl = null;
    if (previous != null) {
      _openSockets.remove(previous);
      _closeQuietly(previous.sink);
    }

    final generation = _socketGeneration;
    try {
      final channel = WebSocketChannel.connect(url);
      _driverLoginChannel = channel;
      _driverLoginConnectedUrl = url.toString();
      _channel = channel;
      _trackSocket(channel, "Driver login", url);

      channel.stream.listen(
            (message) {
          try {
            final data = jsonDecode(message);
            final event = data['event']?.toString();
            final payload = data['data'] is Map
                ? Map<String, dynamic>.from(data['data'])
                : null;
            print("DRIVER LOGIN EVENT => $event | $payload");

            if (event == "DRIVER_SIN_BIN_STATUS_UPDATE") {
              if (payload != null) {
                final inSinBin = payload['is_active'] == true ||
                    payload['is_active'] == 1 ||
                    payload['driver_status']?.toString() == 'SinBin';
                payload['driver_status'] = inSinBin ? 'SinBin' : 'Available';
                payload.remove('booking_status');
                updateOrUpsertDriver(payload);
                _scheduleDriverMarkerRefresh();
              }
            } else if (event == "DRIVER_LOGIN" ||
                event == "DRIVER_BREAK_STATUS_UPDATE" ||
                event == "DRIVER_BOOKING_STATUS_WEB_UPDATE") {
              if (payload != null) {
                updateOrUpsertDriver(payload);
                _scheduleDriverMarkerRefresh();
              }
            } else if (event == "DRIVER_LOGOUT") {
              final driverId =
              (payload?['driverId'] ?? payload?['id'])?.toString();
              if (driverId != null) {
                removeDriver(driverId);
                _scheduleDriverMarkerRefresh();
              }
            }
          } catch (e) {
            print("Driver login socket parse error: $e");
          }
        },
        onError: (error) {
          print("Driver login socket error - url: $url - $error");
          if (identical(_driverLoginChannel, channel)) {
            _driverLoginConnectedUrl = null;
          }
        },
        onDone: () {
          print("🔌 Driver login socket disconnected - url: $url");
          _openSockets.remove(channel);
          if (identical(_driverLoginChannel, channel)) {
            _driverLoginConnectedUrl = null;
          }
          // Ye socket humne khud replace/close kiya ho (naya connect ya
          // subsidiary change) to reconnect NAHI karna, warna infinite loop.
          if (!identical(_driverLoginChannel, channel)) return;
          if (_socketsDisposed || isDetachedForm || generation != _socketGeneration) return;
          _driverLoginRetry?.cancel();
          _driverLoginRetry = Timer(_reconnectDelay, () {
            if (_socketsDisposed || isDetachedForm || generation != _socketGeneration) return;
            connectToDriverLogin(sendCompanyId: sendCompanyId);
            // Disconnect ke dauran miss hue events recover karne ke liye
            _scheduleDriversResync();
          });
        },
      );
    } catch (e) {
      print("Error: $e");
      _driverLoginConnectedUrl = null;
    }
  }



  List<DashboardDriverObject> busyDriversList = [];



  // 3. Connect To Busy Driver
  void connectToBusyDriver({bool sendCompanyId = false}) {
    if (_socketsDisposed || isDetachedForm) return;

    final url = Uri.parse(_buildSocketUrl("/driver-busy",
        sendCompanyId: sendCompanyId, useDriverFilter: true));

    if (_busyDriverChannel != null && _busyDriverConnectedUrl == url.toString()) {
      print("Driver busy socket already active for url: $url");
      return;
    }

    final previous = _busyDriverChannel;
    _busyDriverChannel = null;
    _busyDriverConnectedUrl = null;
    if (previous != null) {
      _openSockets.remove(previous);
      _closeQuietly(previous.sink);
    }

    final generation = _socketGeneration;
    try {
      final channel = WebSocketChannel.connect(url);
      _busyDriverChannel = channel;
      _busyDriverConnectedUrl = url.toString();
      _channel = channel;
      _trackSocket(channel, "Driver busy", url);

      channel.stream.listen(
            (message) {
          try {
            final data = jsonDecode(message);
            final event = data['event']?.toString();
            final payload = data['data'] is Map
                ? Map<String, dynamic>.from(data['data'])
                : null;
            print("DRIVER BUSY EVENT => $event | $payload");

            if (event == "DRIVER_BOOKING_STATUS_WEB_UPDATE" ||
                event == "BUSY_DRIVER_UPDATE") {
              if (payload != null) {
                updateOrUpsertDriver(payload);
                _scheduleDriverMarkerRefresh();
              }
            } else if (event == "BUSY_DRIVER_REMOVE" ||
                event == "JOB_COMPLETE" ||
                event == "RECOVER") {
              _scheduleDriversResync();
            } else if (event == "DRIVER_LOGOUT") {
              final driverId =
              (payload?['driverId'] ?? payload?['id'])?.toString();
              if (driverId != null) {
                removeDriver(driverId);
                _scheduleDriverMarkerRefresh();
              }
            }
          } catch (e) {
            print("Driver busy socket parse error: $e");
          }
        },
        onError: (error) {
          print("Driver busy socket error - url: $url - $error");
          if (identical(_busyDriverChannel, channel)) {
            _busyDriverConnectedUrl = null;
          }
        },
        onDone: () {
          print("🔌 Driver busy socket disconnected - url: $url");
          _openSockets.remove(channel);
          if (identical(_busyDriverChannel, channel)) {
            _busyDriverConnectedUrl = null;
          }
          if (!identical(_busyDriverChannel, channel)) return;
          if (_socketsDisposed || isDetachedForm || generation != _socketGeneration) return;
          _busyDriverRetry?.cancel();
          _busyDriverRetry = Timer(_reconnectDelay, () {
            if (_socketsDisposed || isDetachedForm || generation != _socketGeneration) return;
            connectToBusyDriver(sendCompanyId: sendCompanyId);
          });
        },
      );
    } catch (e) {
      print("Error: $e");
      _busyDriverConnectedUrl = null;
    }
  }



  /// Debounced API resync (event burst par API spam na ho)
  Timer? _resyncTimer;
  void _scheduleDriversResync() {
    _resyncTimer?.cancel();
    _resyncTimer = Timer(const Duration(milliseconds: 600), () {
      if (_socketsDisposed) return;
      getAllOnlineDrivers(clearExisting: true);
    });
  }


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get all online drivers
  RxInt timerTick = 0.obs;
  Timer? timer;


  getAllOnlineDrivers({int? subsidiaryId, bool clearExisting = false}) async {
    int? subId = subsidiaryId ?? driverFilterSubsidiary?.id;
    Map<String, dynamic> queryParams = {
      "company_id": _companyId,
    };
    if (subId != null) {
      queryParams["subsidiary_id"] = subId.toString();
    }

    var response = await Api().get(
      "drivers/login-busy",
      queryParameters: queryParams,
      sendCompanyId: true,
    );
    if (response != null &&
        response.statusCode == 200 &&
        response.data != null) {
      print(response.data);
      if (clearExisting) {
        onlineDriversList.clear();
        busyDriversList.clear();
        // Master list bhi saaf, warna purane driver wapas merge ho jate hain
        dashboardAllData?.drivers?.clear();
      }

      final List<dynamic>? loginDrivers = response.data['login_drivers'];
      final List<dynamic>? busyDrivers = response.data['busy_drivers'];

      if (loginDrivers != null && loginDrivers.isNotEmpty) {
        for (var element in loginDrivers) {
          if (element is Map) {
            final driverMap = Map<String, dynamic>.from(element);
            if (driverMap['driver_status'] == null) {
              driverMap['driver_status'] = 'Available';
            }
            if (driverMap['booking_status'] == null) {
              driverMap['booking_status'] = 'Available';
            }
            updateOrUpsertDriver(driverMap);
          }
        }
      }

      if (busyDrivers != null && busyDrivers.isNotEmpty) {
        for (var element in busyDrivers) {
          if (element is Map) {
            final driverMap = Map<String, dynamic>.from(element);
            updateOrUpsertDriver(driverMap);
          }
        }
      }

      _syncMasterDriversList();
      plotAllDriverMarkers(fitCamera: true);
      if (timer == null) {
        timer = Timer.periodic(const Duration(seconds: 5), (_) {
          timerTick.value++;
          plotAllDriverMarkers(fitCamera: true);
        });
      }
      update();
    }
  }



  /// Image shown for a driver pin, by booking status (mirrors the driver
  /// panel's own mapping).
  String _driverStatusCarImage(String status) {
    switch (status) {
      case "Accepted":
        return "assets/orange.svg";   // Orange Car

      case "Arrived":
        return "assets/bg-secondary.svg";   // Yellow Car

      case "On Route":
        return "assets/bg-danger.svg";     // Black Car

      case "STC":
        return "assets/stc_icon.svg";        // Blue Car

      case "POB":
        return "assets/yellow.svg";

      case "On Break":
        return "assets/amber.svg";        // Blue Car

      case "SinBin":
        return "assets/bg-dark.svg";        // Blue Car

      default:
        return "assets/bg-green.svg";
    }
  }

  /// Set once the camera has framed all drivers, so the 5s re-plot doesn't keep
  /// snapping the map back and fighting the user's own pan / zoom.
  bool _driverCameraFitted = false;

  bool _driverMarkerRefreshScheduled = false;

  /// Re-plots the driver pins once on the NEXT frame, coalescing a burst of
  /// socket events (several logins / logouts arriving together) into a single
  /// rebuild. Re-plotting inline from a socket callback can rebuild the map
  /// while a view is being torn down, which throws "Trying to render a disposed
  /// EngineFlutterView" on web; deferring to a post-frame callback avoids that
  /// and also collapses the redundant frames.
  void _scheduleDriverMarkerRefresh() {
    if (_driverMarkerRefreshScheduled) return;
    _driverMarkerRefreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _driverMarkerRefreshScheduled = false;
      plotAllDriverMarkers();
      update();
    });
  }

  /// Plots a marker for EVERY online and busy driver that has a location, so
  /// the map shows all of them at once (1, 2, 10 … — however many there are).
  /// Replaces the previous driver markers, so repeated calls just refresh the
  /// pins without touching the booking route's pickup/drop markers.
  ///
  /// With [fitCamera] set, the first call that has drivers also frames the
  /// camera so every logged-in driver is visible without panning — but only
  /// when no booking route is being framed, and only once.
  void plotAllDriverMarkers({bool fitCamera = false}) {
    markers.removeWhere((m) => m.type == "driverMarker");

    final List<LatLng> driverPoints = [];
    for (final driver in [...onlineDriversList, ...busyDriversList]) {
      final lat = double.tryParse(driver.latitude?.toString() ?? "");
      final lng = double.tryParse(driver.longitude?.toString() ?? "");
      if (lat == null || lng == null) continue;

      final point = LatLng(lat, lng);
      driverPoints.add(point);
      markers.add(
        CustomMarker(
          withReturnType: "driverMarker",
          type: "driverMarker",
          point: point,
          width: 70,
          height: 70,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Images.buildDriverCarIcon(
                driverSelectionTab.value ==
                    "activeDriver" ?
                driver.driverStatus ??  driver.bookingStatus:
                driver.bookingStatus ?? driver.driverStatus,

                width: 70,
                height: 70,
              ),
              Text(
                driver.username ?? "",
                style: const TextStyle(fontSize: 12, color: Colors.white),
              ),
            ],
          ),
        ),
      );
    }
    update();

    // Frame all logged-in drivers once. Skipped while a booking journey is
    // framed (so it doesn't pull the camera off the route). Retries on later
    // calls until it succeeds, because the map may not be ready on first load.
    if (fitCamera &&
        !_driverCameraFitted &&
        driverPoints.isNotEmpty &&
        mapFocusPoints.isEmpty &&
        polylinePoints.isEmpty) {
      _driverCameraFitted = _fitCameraToDrivers(driverPoints);
    }
  }

  /// Moves/zooms the map so all of [points] are on screen. Returns whether it
  /// succeeded — the MapController throws until a FlutterMap is attached.
  bool _fitCameraToDrivers(List<LatLng> points) {
    try {
      if (points.length == 1) {
        mapController.move(points.first, 14 + mapZoomBoost);
      } else {
        mapController.fitCamera(
          CameraFit.coordinates(
            coordinates: points,
            padding: EdgeInsets.all(mapFitPadding),
            maxZoom: 15 + mapZoomBoost,
          ),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Drops the cached zone overlay so the next [seeZoneOnMapp] refetches it.
  void invalidateZonesOnMap() => seeZoneOnMapModel = null;

  ///===========================================================>See Zone On Map

  SeeZoneOnMapModel? seeZoneOnMapModel;

  RxBool seeZoneOnMappLoader = false.obs;

  /// Zone polygons for the map overlay.
  ///
  /// Cached. Seven widgets call this from their GetBuilder initState, so every
  /// mount — and a menu-bar tab switch remounts the whole page — used to cost a
  /// zones/get round trip plus the full update() its response fires. Zones
  /// change rarely; map_view_widget.dart was already skipping the call when the
  /// model was loaded, and the check belongs here so every call site gets it.
  ///
  /// Pass `force: true` where the cached copy is known to be stale — see
  /// [invalidateZonesOnMap], which the zone editor calls after a write.
  seeZoneOnMapp({bool force = false}) async {
    if (!force && seeZoneOnMapModel != null) return;
    seeZoneOnMappLoader(true);

    var response = await Api().get("zones/get", sendCompanyId: true);

    if (response.statusCode == 200) {
      seeZoneOnMapModel = SeeZoneOnMapModel.fromJson(response.data);
      seeZoneOnMappLoader(false);
      update();
    } else {
      print("Error in Location List");
    }
  }

  ///===========================================================>See Zone On Map

  ZonePlotModel? zonePlotModel;
  RxBool zonePlotLoader = false.obs;

  fetchZonePlot({bool force = false}) async {
    if (!force && zonePlotModel != null) return;
    zonePlotLoader(true);
    try {
      var response = await Api().get("drivers/zone-plot", sendCompanyId: true);
      if (response.statusCode == 200) {
        zonePlotModel = ZonePlotModel.fromJson(response.data);
      } else {
        print("Error in Zone Plot API");
      }
    } catch (e) {
      print("Exception in fetchZonePlot: $e");
    } finally {
      zonePlotLoader(false);
      update();
    }
  }

  ///===========================================================>Zone Plot

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo drivers tracking functionality

  GetAllLabelsFromWidowModel? onlineBusyDriversList;
  RxBool showDataLoader = false.obs;

  getAllDriversTracking() async {
    showDataLoader(true);
    var response = await Api().get("drivers/tracking-drivers", sendCompanyId: true,);
    if (response.statusCode == 200) {
      onlineBusyDriversList =
          GetAllLabelsFromWidowModel.fromJson(response.data);
      showDataLoader(false);
      // onlineBusyDriversList!.trackingDrivers!.add(TrackingDriverObject(
      //     id: 172,
      //     username: "hubaib",
      //     name: "hubaib",
      //     zone: null,
      //     latitude:   "24.909889",
      //     longitude: "67.106173",
      //     bookingStatus: "Available",
      //     sessionStatus: "logged_in",
      //     driverStatus: "Available",
      //     lastLoginAt: null,
      //     vehicleType: "SALOON"
      //     ));
      // onlineBusyDriversList!.trackingDrivers!.add(TrackingDriverObject(
      //     id: 168,
      //     username: "Testing2",
      //     name: "Testing2",
      //     zone: null,
      //     latitude: "24.9109147",
      //     longitude: "67.1059215",
      //     bookingStatus: "Available",
      //     sessionStatus: "logged_in",
      //     driverStatus: "Available",
      //     lastLoginAt: null,
      //     vehicleType: "SALOON"
      // ));
      // onlineBusyDriversList!.trackingDrivers!.add(TrackingDriverObject(
      //     id: 169,
      //     username: "Testing3",
      //     name: "Testing3",
      //     zone: null,
      //     latitude: "24.9115094",
      //     longitude: "67.105151",
      //     bookingStatus: "Available",
      //     sessionStatus: "logged_in",
      //     driverStatus: "Available",
      //     lastLoginAt: null,
      //     vehicleType: "SALOON"
      // ));
      // onlineBusyDriversList!.trackingDrivers!.add(TrackingDriverObject(
      //     id: 170,
      //     username: "Testing4",
      //     name: "Testing4",
      //     zone: null,
      //     latitude: "68.860547",
      //     longitude: "65.007114",
      //     bookingStatus: "Available",
      //     sessionStatus: "logged_in",
      //     driverStatus: "Available",
      //     lastLoginAt: null,
      //     vehicleType: "SALOON"
      // ));
      // onlineBusyDriversList!.trackingDrivers!.add(TrackingDriverObject(
      //     id: 170,
      //     username: "Testing5",
      //     name: "Testing5",
      //     zone: null,
      //     latitude: "24.9120991",
      //     longitude: "67.1043783",
      //     bookingStatus: "Available",
      //     sessionStatus: "logged_in",
      //     driverStatus: "Available",
      //     lastLoginAt: null,
      //     vehicleType: "SALOON"
      // ));

      update();
    }
  }

  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo drivers tracking functionality

  ///Todo menu bar functionality
  // Widget? currentPage;

  final Rx<Widget?> currentPage = Rx<Widget?>(null);

  List<SelectedDropdown> selectedMenuItems = [];

  ///refresh function for menu bar
  ///
  /// The chip strip is a tab bar, so a page that is already open is NOT added
  /// to [selectedMenuItems] a second time — re-picking a menu entry used to
  /// push another chip for the same page every single time. The chip that is
  /// already there is selected and shown instead.
  menuBarRefresh({title, pageName}) {
    // if(selectedMenuItems.length < 3){
    final show = openMenuPage(selectedMenuItems, title: title, page: pageName);
    if (show != null) {
      currentPage.value = show;
    } else if (pageName != null) {
      currentPage.value = pageName;
    }
    // }else{
    //   Get.snackbar("", "You can select maximum 4 menu items",);
    // }
    update();
  }

  ///Todo menu bar functionality

  ///Todo booking form data
  /// String
  String selectedJourneyType = 'Journey Type';
  String selectedVehicleType = 'Saloon';
  String selectedAccountType = 'Account';
  String selectedPaymentMethod = 'Cash';
  String selectedDriver = 'Select Driver';
  String selectedDepartmentType = 'SELECT DEPARTMENT';
  String selectedReturnVehicleType = 'SELECT R/VEHICLE';
  String selectedReturnDriver = 'SELECT R/DRIVER';

  String? source;

  // Start with shortcut mode that allows navigation; set to "alert" only when showing a modal

  // Dropdown selections
  String? jourValue; // O/W, R/N, W/R
  String? drvValue; // driver list
  String? payValue; // Cash, Credit Card, ...

  bool get isOneWayJourney =>
      isEditingReturnBooking || jourValue == null || jourValue == 'O/W';
  ///bool

  RxBool isHovered = false.obs;
  RxBool isHoveredF8 = false.obs;
  RxBool isHoveredF9 = false.obs;
  RxBool isHoveredVLA = false.obs;
  bool isDropdownOpen = false;

  /// Current wall-clock time as the 24h `HH:mm` string TimePickerField expects.
  /// Static so it can be used from field initializers.
  static String get nowHHmm => DateFormat('HH:mm').format(DateTime.now());

  ///text editing controllers
  final pickupController = TextEditingController();
  final pickupTwoWayController = TextEditingController();
  final selectAirportControllerReturn = TextEditingController();
  final dropOffController = TextEditingController();
  final dropOffTwoWayController = TextEditingController();
  final selectAirportController = TextEditingController();
  // final selectReturnAirportController = TextEditingController();
  final arrivalTimeController = TextEditingController();
  final arrivalReturnTimeController = TextEditingController();
  final switchController = ValueNotifier<bool>(false);
  RxBool smsCheckbox = true.obs;
  RxBool addReturnFare = true.obs;
  RxBool emailCheckbox = false.obs;
  RxBool hideDashBoard = true.obs;

  /// Set by the booking form (BookingFormScreen) while it is mounted, cleared
  /// on dispose. The F2 shortcut lives on the dashboard shell — outside the
  /// form — so this is how it puts the caret in the form's first field.
  VoidCallback? focusBookingFormFirstField;

  /// unique keys
  final GlobalKey bookingKey = GlobalKey();
  final GlobalKey bookingDropKey = GlobalKey();
  final GlobalKey jourKey = GlobalKey();
  final GlobalKey accKey = GlobalKey();
  final GlobalKey payKey = GlobalKey();
  String? vehKey;
  final GlobalKey dRVKey = GlobalKey();
  // Backs the dashboard-wide RawKeyboardListener (F1-F9 shortcuts) in
  // dashboard.dart, so it wraps the entire screen and shows nothing when
  // focused. skipTraversal keeps Tab from landing on it — otherwise a Tab press
  // can leave no visible focus anywhere on the dashboard. The shortcuts still
  // fire: RawKeyboardListener checks hasFocus, which is true whenever focus is
  // on this node OR any descendant.
  FocusNode focusNode = FocusNode(skipTraversal: true);

  /// RxInt
  int selectedIndex = 0;
  int dropdownIndex = 0;
  RxInt selectionMenuBtn = 0.obs;

  ///Todo booking form data


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo alert controllers data

  final noOfChildren = TextEditingController();
  final childAge = TextEditingController();
  final parkingChargesController = TextEditingController();
  final congestionChargesController = TextEditingController();
  final meetGreetController = TextEditingController();
  final waitingChargesController = TextEditingController();
  final extraDropChargesController = TextEditingController();
  final creditCardChargesController = TextEditingController();
  final companyPriceController = TextEditingController();
  final returnCompanyPriceController = TextEditingController();
  final parkingChargesReturnController = TextEditingController();
  final congestionChargesReturnController = TextEditingController();
  final waitingChargesReturnController = TextEditingController();
  final extraDropChargesReturnController = TextEditingController();
  final meetGreetReturnController = TextEditingController();
  final specialRequirementsController = TextEditingController();
  final specialRequirementsReturnController = TextEditingController();
  final controllerNoteController = TextEditingController();
  final controllerNoteReturnController = TextEditingController();
  final sendEmailController = TextEditingController();
  final emailToController = TextEditingController();
  final mobileNoController = TextEditingController();
  final subjectController = TextEditingController();
  final typeEmailController = TextEditingController();
  final smsToController = TextEditingController();
  final typeYourMessageController = TextEditingController();
  Timer? dashboardTimer;

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo alert controllers data

  @override
  void onInit() {
    super.onInit();
  }

  inItStateOFController() async {
    if (isDetachedForm) return;
    // Runs from MyHomePage's initState, so it runs again on every sign-in.
    // Clear anything the previous session left open, then re-arm the flag so
    // the sockets below are allowed to live.
    await disposeSockets();
    _socketsDisposed = false;

    final cliGeneration = _socketGeneration;
    Future.delayed(const Duration(seconds: 1), () {
      if (_socketsDisposed || cliGeneration != _socketGeneration) return;
      connectToCli(sendCompanyId: true);
    });
    connectToDriverLogin(sendCompanyId: true);
    connectToBusyDriver(sendCompanyId: true);
    getAllDrivers();
    getAllOnlineDrivers();
    // startAutoRefresh(selectedTabId);

    // Add listeners to text controllers to detect focus and assign activeFieldKey
    pickupController.addListener(() {
      if (pickupController.selection.baseOffset != -1) {
        activeFieldKey.value = pickupFieldKey;
        inputText.value = pickupController.text;
        onInputChanged(pickupController.text);
      }
    });

    dropOffController.addListener(() {
      if (dropOffController.selection.baseOffset != -1) {
        activeFieldKey.value = dropOffFieldKey;
        inputText.value = dropOffController.text;
        onInputChanged(dropOffController.text);
      }
    });

    viaLocation1Controller.addListener(() {
      if (viaLocation1Controller.selection.baseOffset != -1) {
        activeFieldKey.value = via1FieldKey;
        inputText.value = viaLocation1Controller.text;
        onInputChanged(viaLocation1Controller.text);
      }
    });

    viaLocation2Controller.addListener(() {
      if (viaLocation2Controller.selection.baseOffset != -1) {
        activeFieldKey.value = via2FieldKey;
        inputText.value = viaLocation2Controller.text;
        onInputChanged(viaLocation2Controller.text);
      }
    });
  }

  var selectedBookingTab = 'TODAY BOOKINGS'.obs;
  RxString selectedTab = 'MAPS'.obs;
  RxString driverSelectionTab = 'activeDriver'.obs;
  var miles = '00.0'.obs;
  var duration = '00.0'.obs;
  List<AllAddressesModel> suggestions = <AllAddressesModel>[].obs;
  var inputText = ''.obs;
  final highlightedIndex = 0.obs;
  int selectedDriverIndex = 0;
  final pickupFieldKey = GlobalKey();
  final pickupTwoWayFieldKey = GlobalKey();
  final dropOffFieldKey = GlobalKey();
  final dropOffTwoFieldKey = GlobalKey();
  final via1FieldKey = GlobalKey();
  final via2FieldKey = GlobalKey();
  final stackKey = GlobalKey();
  final pickupFocusNode = FocusNode();
  final dropoffFocusNode = FocusNode();
  final via1FocusNode = FocusNode();
  final via2FocusNode = FocusNode();

  // final suggestionFocusNode = FocusNode();
  // final keyboardFocusNode = FocusNode();

  final FocusNode pickupKeyboardFocusNode = FocusNode();
  final FocusNode pickupTwoWayKeyboardFocusNode = FocusNode();
  final FocusNode dropOffKeyboardFocusNode = FocusNode();
  final FocusNode dropOffTwoDayKeyboardFocusNode = FocusNode();
  final FocusNode via1KeyboardFocusNode = FocusNode();
  final FocusNode via2KeyboardFocusNode = FocusNode();
  final FocusNode searchingAddressViaFocusNode = FocusNode();
  final FocusNode phoneKeyboardFocusNode = FocusNode();
  final FocusNode pickupTextFieldFocusNode = FocusNode();
  final FocusNode pickupTwoTextFieldFocusNode = FocusNode();
  final FocusNode dropOffTextFieldFocusNode = FocusNode();
  final FocusNode dropOffTwoWayTextFieldFocusNode = FocusNode();
  final FocusNode via1TextFieldFocusNode = FocusNode();
  final FocusNode via2TextFieldFocusNode = FocusNode();
  final FocusNode viaFieldFocusNode = FocusNode();

  final referenceNumberController = TextEditingController(text: 'NTG54851');
  final dateController = TextEditingController(
    text: DateFormat('EEE d-M-yyyy').format(DateTime.now()),
  );

  final timeController = TextEditingController(
    text: DateFormat('HH:mm').format(DateTime.now()),
  );

  final selectedDate = ''.obs;
  final selectedTime = ''.obs;

  final activeFieldKey = Rx<GlobalKey?>(null);

  // final pickupController = TextEditingController();
  // final dropOffController = TextEditingController();
  final viaLocation1Controller = TextEditingController();
  final viaLocation2Controller = TextEditingController();

  void onInputChanged(String value) {
    inputText.value = value;
    if (value.isEmpty) {
      suggestions.clear();
    } else {
      suggestions = allAddressesData
          .where((loc) => loc.name!.toUpperCase().contains(value.toLowerCase()))
          .toList();
      highlightedIndex.value = 0;
    }
  }

  void selectSuggestion(String? value, {twoWayPickup}) {
    if (activeFieldKey.value == pickupFieldKey) {
      pickupController.text = value!;
      pickupController.selection =
          TextSelection.collapsed(offset: value.length);
    } else if (activeFieldKey.value == dropOffFieldKey) {
      dropOffController.text = value!;
      dropOffController.selection =
          TextSelection.collapsed(offset: value.length);
    } else if (activeFieldKey.value == via1FieldKey) {
      viaLocation1Controller.text = value!;
      viaLocation1Controller.selection =
          TextSelection.collapsed(offset: value.length);
    } else if (activeFieldKey.value == via2FieldKey) {
      viaLocation2Controller.text = value!;
      viaLocation2Controller.selection =
          TextSelection.collapsed(offset: value.length);
    } else if (activeFieldKey.value == pickupTwoWayFieldKey) {
      pickupTwoWayController.text = value!;
      pickupTwoWayController.selection =
          TextSelection.collapsed(offset: value.length);
    } else if (activeFieldKey.value == dropOffTwoFieldKey) {
      dropOffTwoWayController.text = value!;
      dropOffTwoWayController.selection =
          TextSelection.collapsed(offset: value.length);
    }

    inputText.value = value!;
    suggestions.clear();
  }

  Timer? _debounce;

  RxString selectedTextFieldsValue = "".obs;
  RxBool dropDownShow = false.obs;
  RxBool quotationSwitch = false.obs;

  /// fieldName of the address search currently waiting on results (debounce +
  /// API call), or '' when none is. The PICKUP / DROP fields watch it to show
  /// a small loader in front of the text.
  RxString addressSearchField = ''.obs;

  Future<void> onChangeHandler(
      {required String fieldName, required String searchingText}) async {
    const duration = Duration(milliseconds: 350); // 350ms ka delay
    selectedTextFieldsValue.value = fieldName;
    // Loader starts with the keystroke, not the request, so it also covers the
    // debounce gap where the list still shows the previous results.
    addressSearchField.value = searchingText.trim().isEmpty ? '' : fieldName;
    //  Agar pehle se koi timer chal raha ho to usse cancel karo
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    //  Naya timer start karo
    _debounce = Timer(duration, () {
      _stopTyping(fieldName: fieldName, searchingText: searchingText);
    });
  }

  void _stopTyping({required String fieldName, required String searchingText}) {
    //  Yahan API call ya search function call karna hai
    getAddresses(fieldsName: fieldName, searchingText: searchingText);
  }

  @override
  void dispose() {
    _debounce?.cancel();

    super.dispose();
  }


  void updateZoom(bool zoomIn) {
    double currentZoom = mapController.camera.zoom;
    double newZoom = zoomIn ? currentZoom + 1 : currentZoom - 1;

    if (newZoom >= 3.0 && newZoom <= 18.0) {
      mapController.move(mapController.camera.center, newZoom);
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> searching all locations hit
  void swapPickupDropMarkers() {
    // Dono indexes ko alag-alag find karein
    final pickupIndex = polyLineMarkerInfo.indexWhere((e) => e.markerType == "PICKUP LOCATION");
    final dropIndex = polyLineMarkerInfo.indexWhere((e) => e.markerType == "DROP LOCATION");

    // CASE 1: Agar dono markers maujood hain (Normal Swap)
    if (pickupIndex != -1 && dropIndex != -1) {
      final temp = polyLineMarkerInfo[pickupIndex];
      polyLineMarkerInfo[pickupIndex] = polyLineMarkerInfo[dropIndex];
      polyLineMarkerInfo[dropIndex] = temp;

      polyLineMarkerInfo[pickupIndex].markerType = "PICKUP LOCATION";
      polyLineMarkerInfo[dropIndex].markerType = "DROP LOCATION";
    }
    // CASE 2: Agar sirf Pickup maujood hai aur Dropoff khali hai (Move Pickup to Dropoff)
    else if (pickupIndex != -1 && dropIndex == -1) {
      polyLineMarkerInfo[pickupIndex].markerType = "DROP LOCATION";
    }
    // CASE 3: Agar sirf Dropoff maujood hai aur Pickup khali hai (Move Dropoff to Pickup)
    else if (dropIndex != -1 && pickupIndex == -1) {
      polyLineMarkerInfo[dropIndex].markerType = "PICKUP LOCATION";
    }
  }

  void swapReturnPickupDropMarkers() {
    final returnPickupIndex = polyLineMarkerInfo.indexWhere(
          (e) => e.markerType == "PICKUP TWO WAY LOCATION",
    );

    final returnDropIndex = polyLineMarkerInfo.indexWhere(
          (e) => e.markerType == "DROP TWO WAY LOCATION",
    );

    // CASE 1: Agar dono return markers list me maujood hain (Normal Swap)
    if (returnPickupIndex != -1 && returnDropIndex != -1) {
      final temp = polyLineMarkerInfo[returnPickupIndex];
      polyLineMarkerInfo[returnPickupIndex] = polyLineMarkerInfo[returnDropIndex];
      polyLineMarkerInfo[returnDropIndex] = temp;

      polyLineMarkerInfo[returnPickupIndex].markerType = "PICKUP TWO WAY LOCATION";
      polyLineMarkerInfo[returnDropIndex].markerType = "DROP TWO WAY LOCATION";
    }
    // CASE 2: Agar sirf Return Pickup hai aur Return Drop khali hai (Move Pickup to Drop)
    else if (returnPickupIndex != -1 && returnDropIndex == -1) {
      polyLineMarkerInfo[returnPickupIndex].markerType = "DROP TWO WAY LOCATION";
    }
    // CASE 3: Agar sirf Return Drop hai aur Return Pickup khali hai (Move Drop to Pickup)
    else if (returnDropIndex != -1 && returnPickupIndex == -1) {
      polyLineMarkerInfo[returnDropIndex].markerType = "PICKUP TWO WAY LOCATION";
    }
  }
  var isAirportResponse = false.obs;
  var isAirportResponseReturn = false.obs;
  List<AllAddressesModel> allAddressesData = <AllAddressesModel>[].obs;

  /// Bumped per search so a slow, older response can't overwrite the results
  /// of a newer query that already came back.
  int _addressSearchSeq = 0;

  getAddresses({fieldsName, searchingText}) async {
    final seq = ++_addressSearchSeq;
    try {
      await _searchAddresses(seq, searchingText);
    } finally {
      // Only the newest search clears the loader; an older one finishing late
      // must not hide it while the newer request is still in flight.
      if (seq == _addressSearchSeq) addressSearchField.value = '';
    }
  }

  Future<void> _searchAddresses(int seq, searchingText) async {
    var response = await Api().get(
        "services/search?search=${searchingText.toString().toUpperCase()}",
        auth: true);
    if (seq != _addressSearchSeq) return;
    if (response.statusCode == 200) {
      // source "airport"
      if (response.data['source'] == "airport" &&
          selectedTextFieldsValue.value == "PICKUP LOCATION") {
        isAirportResponse.value = true;
      } else if (response.data['source'] != "airport" &&
          selectedTextFieldsValue.value == "PICKUP LOCATION") {
        isAirportResponse.value = false;
      }
      if (response.data['source'] == "airport" &&
          selectedTextFieldsValue.value == "PICKUP TWO WAY LOCATION") {
        isAirportResponseReturn.value = true;
      } else if (response.data['source'] != "airport" &&
          selectedTextFieldsValue.value == "PICKUP TWO WAY LOCATION") {
        isAirportResponseReturn.value = false;
      }

      if (response.data.isNotEmpty) {
        allAddressesData.clear();
        allAddressesData.addAll((response.data['result'] as List)
            .map((e) => AllAddressesModel.fromJson(e))
            .toList());
        updateKeys();
        inputText.value = searchingText;
        if (searchingText.isEmpty) {
          suggestions.clear();
        } else {
          suggestions = allAddressesData
              .where((loc) =>
                  loc.name!.toUpperCase().contains(searchingText.toLowerCase()))
              .toList();
          highlightedIndex.value = 0;
        }
        print("searching result list ${allAddressesData.length}");
        update();
      } else {
        // Awaited so the loader stays up through the postcode fallback too.
        await openStreetMapApi(
            searchingText: searchingText.toString().toUpperCase());
      }
    }
  }

  openStreetMapApi({searchingText}) async {
    var dio = Dio();
    var response = await dio.request(
      'https://api.postcodes.io/postcodes/$searchingText',
      options: Options(
        method: 'GET',
      ),
    );

    if (response.statusCode == 200) {
      allAddressesData.clear();
      await pickLocationAddress(response.data['result']['latitude'],
          response.data['result']['longitude']);
    }
  }

  pickLocationAddress(lat, lng) async {
    var dio = Dio();
    var response = await dio.request(
      'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=json&addressdetails=1',
      options: Options(
        method: 'GET',
      ),
    );
    if (response.statusCode == 200) {
      final addressObject = [
        {
          "name": response.data['display_name'], // e.g. Brondesbury Park, Brent
          "postcode": response.data['address']
              ['postcode'], // e.g. Brondesbury Park, Brent
          "lat": double.parse(response.data['lat']), // 51.542059
          "lon": double.parse(response.data['lon']), // -0.212545
        }
      ];

      allAddressesData.addAll(
        (addressObject as List)
            .map((e) => AllAddressesModel.fromJson(e))
            .toList(),
      );
      updateKeys();
      update();
    }
  }


  swapeToChangeReturnLocation() async{
    String tempPic = pickupTwoWayController.text;
    String tempDrop = dropOffTwoWayController.text;
    pickupTwoWayController.text = tempDrop;
    dropOffTwoWayController.text = tempPic;
    dropDownShow.value = false;
    swapReturnPickupDropMarkers();
    await fetchRouteFromOSRM();
    update();
  }

  swapeToChangeLocation() async{
    String tempPic = pickupController.text;
    String tempDrop = dropOffController.text;
    pickupController.text = tempDrop;
    dropOffController.text = tempPic;
    dropDownShow.value = false;
    swapPickupDropMarkers();
    await fetchRouteFromOSRM();
    update();
  }


  AllAddressesModel? selectedModel;
  /// Built with the controller, not in [inItStateOFController].
  ///
  /// It used to be `late final`, assigned only when MainAppbar mounted — which
  /// meant any screen reached without the app shell (the edit-job screen is
  /// pushed straight from login) hit a LateInitializationError the moment its
  /// map built. A MapController is inert until a FlutterMap attaches to it, so
  /// there is nothing to defer; and being `late final` it would also have
  /// thrown on a second init, which the appbar remounting can cause.
  /// The camera controller of the map currently on top. Each MapViewWidget
  /// owns its own MapController and swaps it in here while mounted (one
  /// MapController can drive only one FlutterMap), so camera calls such as
  /// [focusMapOnJourney] always reach the visible map.
  MapController mapController = MapController();

  /// Mounted maps' controllers, oldest first; the last one is [mapController].
  final List<MapController> _attachedMaps = [];

  /// Called by a MapViewWidget as it mounts: it becomes the map camera calls
  /// go to.
  void attachMap(MapController map) {
    _attachedMaps.remove(map);
    _attachedMaps.add(map);
    mapController = map;
  }

  /// Called as a MapViewWidget is disposed: camera calls go back to the newest
  /// map still mounted, which is re-framed since it missed every fit while it
  /// was covered.
  void detachMap(MapController map) {
    final wasActive = identical(mapController, map);
    _attachedMaps.remove(map);
    if (!wasActive) return;
    mapController =
        _attachedMaps.isNotEmpty ? _attachedMaps.last : MapController();
    if (_attachedMaps.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => focusMapOnJourney());
    }
  }
  MapController? mapTrackingController;
  final List<ViaPoint> viaPoints = [];
  List<ViaTextEditingControllerClass> viaTextEditingController = [];

  final List<LatLng> polylinePoints = [];
  List<ViaPoint> polyLineMarkerInfo = [];
  List<LatLng> polylinePointsCoordinate = [];
  List<Polyline> polylines = [];
  List<CustomMarker> markers = [];

  RxString totalDistance = "0".obs;
  RxString tempStoreTotalDistance = "0".obs;
  RxString totalTimeDuration = "0 min".obs;
  RxString fixedFare = "0".obs;
  String? returnFareValue;
  RxBool viaSelectionOneWay = true.obs;

  LatLngBounds calculateBounds(List<LatLng> points) {
    assert(points.isNotEmpty);

    // single point -> degenerate bounds
    if (points.length == 1) {
      return LatLngBounds.fromPoints([points.first, points.first]);
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (var p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final sw = LatLng(minLat, minLng);
    final ne = LatLng(maxLat, maxLng);

    // use fromPoints to avoid constructor signature mismatch
    return LatLngBounds.fromPoints([sw, ne]);
  }

  /// Everything the map should keep in frame for the booking being typed:
  /// pickup, drop, both return-leg ends and every via. Rebuilt by
  /// [fetchRouteFromOSRM].
  ///
  /// Kept on the controller so the map can replay the fit from `onMapReady` —
  /// a fit asked for while no FlutterMap is attached (PLOT tab open, or the
  /// first address picked before the map's first frame) has nowhere to land.
  List<LatLng> mapFocusPoints = [];

  /// Frames [points] — the current journey by default — in the map viewport.
  ///
  /// A single point cannot produce bounds, so it is centred instead; two or
  /// more zoom OUT until the whole journey is on screen at once.
  void focusMapOnJourney({List<LatLng>? points, double singlePointZoom = 14}) {
    final pts = points ?? mapFocusPoints;
    if (pts.isEmpty) return;
    try {
      if (pts.length == 1) {
        mapController.move(pts.first, singlePointZoom + mapZoomBoost);
        return;
      }
      mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: pts,
          padding: EdgeInsets.all(mapFitPadding),
          // Two addresses on the same street would otherwise fit at street
          // level, which reads as a broken map rather than as a short journey.
          maxZoom: 15 + mapZoomBoost,
        ),
      );
    } catch (_) {
      // MapController throws until a FlutterMap is attached to it. onMapReady
      // replays this from [mapFocusPoints] as soon as one is.
    }
  }

  String? tempStoreMils;
  String? tempStoreReturnMils;
  String? tempStoreViaMils;
  bool viaMilsCondition = false;
  String? oneWayMiles;
  String? viaMiles;
  String? returnMiles;


  void clearViaIfNoPickupAndDrop() {

    final bool hasPickup = pickupController.text.trim().isNotEmpty;
    final bool hasDrop = dropOffController.text.trim().isNotEmpty;

    // Dono empty hon tab hi Via remove hon
    if (!hasPickup && !hasDrop) {

      // Sirf One-Way Via remove hon
      viaPoints.removeWhere((e) => e.withReturnWay == "via");

      // Unke controllers bhi remove karo
      for (int i = viaTextEditingController.length - 1; i >= 0; i--) {
        if (i < viaPoints.length) continue;
        viaTextEditingController.removeAt(i);
      }

      fetchRouteFromOSRM();
      update();
    }
  }
  void clearReturnViaIfNoPickupAndDrop() {

    final bool hasReturnPickup =
        pickupTwoWayController.text.trim().isNotEmpty;

    final bool hasReturnDrop =
        dropOffTwoWayController.text.trim().isNotEmpty;

    // Dono empty hon tab hi Return Via remove hon
    if (!hasReturnPickup && !hasReturnDrop) {

      // Sirf Return Via remove hon
      viaPoints.removeWhere((e) => e.withReturnWay != "via");

      // Route dobara generate karo
      fetchRouteFromOSRM();

      update();
    }
  }
  // >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
// BUSINESS RULE IMPLEMENTATION: DETACHED OUTBOUND & RETURN SEGMENT ROUTES WITH SEQUENTIAL VIAS
/// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
  /// True while a screen is holding up its OWN loader and the route fetch is
  /// part of what that loader is waiting for.
  ///
  /// The fare call at the end of [_fetchRouteFromOSRM] goes through
  /// `Api().post`, which raises BotToast's full-screen spinner. Binding a
  /// booking therefore put a SECOND loader over the screen that was already
  /// showing one for the load itself — two spinners, one after the other, for
  /// what is a single wait. The edit screen sets this for the length of its
  /// bootstrap; a fare recalculated later off a field the operator edited
  /// still shows the overlay, because there nothing else reports the wait.
  bool suppressFareLoader = false;

  /// The OSRM leg currently in flight, or null when none is.
  ///
  /// [dashBoardDataBinding] fires the route fetch WITHOUT awaiting it — the
  /// text fields must not sit behind a round trip to a third-party router —
  /// so a screen that gates its loader on the binding alone reveals the form
  /// over a routeless map and then flashes again when the route lands.
  Future<void>? _routeFetch;

  /// Completes when no route fetch is outstanding. Never null, so a caller can
  /// await it unconditionally.
  Future<void> get pendingRouteFetch => _routeFetch ?? Future<void>.value();

  /// Plots the journey, tracking the leg in [_routeFetch] so a screen that
  /// wants one continuous loader can await it. Every existing call site is
  /// unchanged: the fetch itself moved to [_fetchRouteFromOSRM].
  Future<void> fetchRouteFromOSRM({faresHit = true}) {
    final fetch = _fetchRouteFromOSRM();
    _routeFetch = fetch;
    // Cleared only if this is still the latest leg — an address picked while
    // one is in flight starts another, and the older one finishing must not
    // blank the newer one's future.
    fetch.whenComplete(() {
      if (identical(_routeFetch, fetch)) _routeFetch = null;
    });
    return fetch;
  }


  Future<void> _fetchRouteFromOSRM() async {

    if (pickupController.text.isEmpty && dropOffController.text.isEmpty) {
      fixedFare.value = "0.0";
      slugController.text = "0.0";
      // slugControllerReturn.text = "0.0";
      // returnFareValue = "0.0";
      totalDistance.value = "0.0";
      totalTimeDuration.value = "0";
      markers.clear();
      polylines.clear();
      polylinePointsCoordinate.clear();
      update();
      debugPrint("========== [_fetchRouteFromOSRM] END (Empty pickup & dropoff) ==========");
      return;
    }

    markers.clear();
    polylines.clear();
    polylinePointsCoordinate.clear();

    debugPrint("========== [_fetchRouteFromOSRM] START ==========");
    debugPrint("polyLineMarkerInfo count: ${polyLineMarkerInfo.length}");
    for (int i = 0; i < polyLineMarkerInfo.length; i++) {
      final m = polyLineMarkerInfo[i];
      debugPrint("  MarkerInfo[$i]: type=${m.markerType}, lat=${m.lat}, lng=${m.lng}");
    }

    debugPrint("viaPoints count: ${viaPoints.length}");
    for (int i = 0; i < viaPoints.length; i++) {
      final v = viaPoints[i];
      debugPrint("  ViaPoint[$i]: returnType=${v.withReturnWay}, lat=${v.lat}, lng=${v.lng}, addr=${v.address}");
    }

    List<LatLng> outboundSequence = [];
    List<LatLng> returnSequence = [];
    List<LatLng> totalMapLayoutFocusPoints = [];

    LatLng? outboundPickup;
    LatLng? outboundDropOff;
    LatLng? returnPickup;
    LatLng? returnDropOff;

    // 1. Extract coordinates & create markers
    if (polyLineMarkerInfo.isNotEmpty) {
      for (var item in polyLineMarkerInfo) {
        final p = LatLng(item.lat, item.lng);
        if (item.markerType == "PICKUP LOCATION" || item.markerType == "Create Booking PICKUP") {
          outboundPickup = p;
          totalMapLayoutFocusPoints.add(p);
          markers.add(CustomMarker(
            type: "pickup",
            point: p,
            child: Tooltip(
              message: pickupController.text,
              waitDuration: Duration.zero,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.location_pin, color: DynamicColors.greenClr, size: 30),
                  const Positioned(
                    top: 3,
                    child: Text(
                      "A",
                      style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            width: 30,
            height: 30,
          ));
        } else if (item.markerType == "DROP LOCATION" || item.markerType == "Create Booking DROP LOCATION") {
          outboundDropOff = p;
          totalMapLayoutFocusPoints.add(p);
          markers.add(CustomMarker(
            type: "dropOff",
            point: p,
            child: Tooltip(
              message: dropOffController.text,
              waitDuration: Duration.zero,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.location_pin, color: DynamicColors.greenClr, size: 30),
                  const Positioned(
                    top: 3,
                    child: Text(
                      "B",
                      style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            width: 30,
            height: 30,
          ));
        } else if (item.markerType == "PICKUP TWO WAY LOCATION") {
          returnPickup = p;
          totalMapLayoutFocusPoints.add(p);
          markers.add(CustomMarker(
            type: "pickup two way",
            point: p,
            child: Tooltip(
              message: pickupTwoWayController.text,
              waitDuration: Duration.zero,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.location_pin, color: Colors.red, size: 30),
                  const Positioned(
                    top: 3,
                    child: Text(
                      "C",
                      style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            width: 30,
            height: 30,
          ));
        } else if (item.markerType == "DROP TWO WAY LOCATION") {
          returnDropOff = p;
          totalMapLayoutFocusPoints.add(p);
          markers.add(CustomMarker(
            type: "dropOff two way",
            point: p,
            child: Tooltip(
              message: dropOffTwoWayController.text,
              waitDuration: Duration.zero,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.location_pin, color: DynamicColors.redClr, size: 30),
                  const Positioned(
                    top: 3,
                    child: Text(
                      "D",
                      style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            width: 30,
            height: 30,
          ));
        }
      }
    }

    // Outbound sequence: A -> Via -> B
    if (outboundPickup != null) {
      outboundSequence.add(outboundPickup);
    }
    int outboundViaCount = 1;
    for (var item in viaPoints) {
      if (item.withReturnWay == "via") {
        final p = LatLng(item.lat, item.lng);
        outboundSequence.add(p);
        totalMapLayoutFocusPoints.add(p);
        markers.add(CustomMarker(
          withReturnType: "via",
          child: Tooltip(
            message: item.address ?? "Via Point",
            waitDuration: Duration.zero,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.location_pin, color: DynamicColors.primaryClr, size: 30),
                Positioned(
                  top: 5,
                  child: Container(
                    padding: const EdgeInsets.all(1),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      "V$outboundViaCount",
                      style: TextStyle(color: DynamicColors.primaryClr, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          type: "via",
          point: p,
          width: 30,
          height: 30,
        ));
        outboundViaCount++;
      }
    }
    if (outboundDropOff != null) {
      outboundSequence.add(outboundDropOff);
    }

    // Return sequence: C -> Via -> D
    if (returnPickup != null) {
      returnSequence.add(returnPickup);
    }
    int viaNumber = 1;
    for (var item in viaPoints) {
      if (item.withReturnWay != "via") {
        final p = LatLng(item.lat, item.lng);
        returnSequence.add(p);
        totalMapLayoutFocusPoints.add(p);
        markers.add(CustomMarker(
          withReturnType: "via with return",
          child: Tooltip(
            message: item.address ?? "Return Via Point",
            waitDuration: Duration.zero,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.location_pin, color: DynamicColors.primaryClr, size: 30),
                Positioned(
                  top: 5,
                  child: Container(
                    padding: const EdgeInsets.all(1),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      "R$viaNumber",
                      style: TextStyle(color: DynamicColors.primaryClr, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          type: "via",
          point: p,
          width: 30,
          height: 30,
        ));
        viaNumber++;
      }
    }
    if (returnDropOff != null) {
      returnSequence.add(returnDropOff);
    }

    debugPrint("outboundSequence (${outboundSequence.length}): $outboundSequence");
    debugPrint("returnSequence (${returnSequence.length}): $returnSequence");
    debugPrint("totalMapLayoutFocusPoints (${totalMapLayoutFocusPoints.length}): $totalMapLayoutFocusPoints");

    mapFocusPoints = List<LatLng>.of(totalMapLayoutFocusPoints);
    focusMapOnJourney();
    update();

    if (totalMapLayoutFocusPoints.length == 1) {
      debugPrint("Only 1 focus point found -> returning early.");
      return;
    }

    // 2. Build ONE strict forward chain: [A -> Via -> B -> C -> Via -> D]
    final List<LatLng> fullChain = [];
    // Index (in fullChain) of the last outbound point (B). The leg starting
    // here goes B -> C: it is drawn on the map but never billed.
    int bridgeLegIndex = -1;

    void addToChain(LatLng pt) {
      if (fullChain.isEmpty ||
          fullChain.last.latitude != pt.latitude ||
          fullChain.last.longitude != pt.longitude) {
        fullChain.add(pt);
      } else {
        debugPrint("Skipped consecutive duplicate point: $pt");
      }
    }

    for (final pt in outboundSequence) {
      addToChain(pt);
    }
    final bool hasBridge =
        outboundSequence.isNotEmpty && returnSequence.isNotEmpty;
    if (hasBridge) {
      // leg i = chain[i] -> chain[i+1]
      bridgeLegIndex = fullChain.length - 1;
    }
    for (final pt in returnSequence) {
      addToChain(pt);
    }

    debugPrint("fullChain (${fullChain.length}): $fullChain");
    debugPrint("hasBridge: $hasBridge, bridgeLegIndex: $bridgeLegIndex");

    double totalComputedMiles = 0.0;
    double computedOutboundMiles = 0.0;
    double computedReturnMiles = 0.0;
    double totalDurationMinutes = 0.0;

    if (fullChain.length >= 2) {
      final coordsChain = fullChain.map((p) => "${p.longitude},${p.latitude}").join(";");
      final urlChain = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$coordsChain?overview=full&geometries=polyline',
      );
      debugPrint("OSRM Request URL: $urlChain");

      try {
        final res = await Dio().getUri(urlChain);
        debugPrint("OSRM Response Status: ${res.statusCode}");

        if (res.statusCode == 200 &&
            res.data['routes'] != null &&
            (res.data['routes'] as List).isNotEmpty) {
          final routeData = res.data['routes'][0];

          // ---- Distance / duration from legs (bridge B->C skipped) ----
          final List legs = (routeData['legs'] as List?) ?? [];
          const double mPerMile = 0.000621371;

          double outboundMeters = 0, returnMeters = 0;
          double outboundSeconds = 0, returnSeconds = 0;

          for (int i = 0; i < legs.length; i++) {
            final double d = ((legs[i]['distance']) ?? 0).toDouble();
            final double s = ((legs[i]['duration']) ?? 0).toDouble();

            if (hasBridge && i == bridgeLegIndex) {
              debugPrint("Leg[$i] = BRIDGE (B->C) -> skipped for distance/fare");
              continue;
            }
            if (!hasBridge || i < bridgeLegIndex) {
              outboundMeters += d;
              outboundSeconds += s;
            } else {
              returnMeters += d;
              returnSeconds += s;
            }
          }

          computedOutboundMiles = outboundMeters * mPerMile;
          computedReturnMiles = returnMeters * mPerMile;
          totalComputedMiles = computedOutboundMiles + computedReturnMiles;
          totalDurationMinutes = (outboundSeconds + returnSeconds) / 60.0;

          debugPrint("Outbound miles: ${computedOutboundMiles.toStringAsFixed(2)}, "
              "Return miles: ${computedReturnMiles.toStringAsFixed(2)}, "
              "Billable total: ${totalComputedMiles.toStringAsFixed(2)}");

          // ---- Polyline: unchanged, full chain is still drawn ----
          final String encodedPoly = routeData['geometry'] ?? '';
          debugPrint("Encoded Polyline length: ${encodedPoly.length}");

          if (encodedPoly.isNotEmpty) {
            final List<PointLatLng> decoded = PolylinePoints.decodePolyline(encodedPoly);
            final List<LatLng> chainPoints =
            decoded.map((p) => LatLng(p.latitude, p.longitude)).toList();

            polylines.clear();
            polylinePointsCoordinate.clear();

            polylinePointsCoordinate.addAll(chainPoints);
            polylines.add(
              Polyline(
                points: List<LatLng>.from(chainPoints),
                color: DynamicColors.primaryClr,
                strokeWidth: 3.0,
              ),
            );

            debugPrint("Decoded polylinePointsCoordinate count: ${polylinePointsCoordinate.length}");
            debugPrint("polylines count: ${polylines.length}");
            debugPrint("Polyline first point: ${chainPoints.first}, last point: ${chainPoints.last}");
          }
        } else {
          debugPrint("OSRM routes empty or non-200 response: ${res.data}");
        }
      } catch (e, stackTrace) {
        debugPrint("OSRM Route Generation Error: $e");
        debugPrint("StackTrace: $stackTrace");
      }
    } else {
      debugPrint("fullChain has less than 2 points -> skipping OSRM route call.");
    }

    if (jourValue == "W/R") {
      totalDistance.value = (totalComputedMiles * 2).toStringAsFixed(2);
    } else {
      totalDistance.value = totalComputedMiles.toStringAsFixed(2);
    }

    tempStoreTotalDistance.value = totalComputedMiles.toStringAsFixed(2);
    tempStoreMils = computedOutboundMiles.toStringAsFixed(2);
    tempStoreReturnMils = computedReturnMiles.toStringAsFixed(2);
    totalTimeDuration.value = formatDuration(totalDurationMinutes);

    if (viaPoints.any((element) => element.withReturnWay == "via")) {
      tempStoreViaMils = computedOutboundMiles.toStringAsFixed(2);
    } else {
      tempStoreViaMils = "0.00";
    }
    String postMils = computedOutboundMiles.toStringAsFixed(2);

    debugPrint("totalDistance: ${totalDistance.value}, totalTimeDuration: ${totalTimeDuration.value}");
    debugPrint("postMils: $postMils, tempStoreReturnMils: $tempStoreReturnMils");

    final storedTemFare = await getFares(
      silent: suppressFareLoader,
      journeyTypeId: selectJourneyTypeValue!.id,
      multiReservationList: multiReservationList,
      pickup: pickupController.text,
      dropOff: dropOffController.text,
      miles: postMils,
      pickUpPlotId: dashboardDZoneValue != null ? dashboardZoneValue!.id : null,
      dropoffPlotId: dashboardZoneValue != null ? dashboardDZoneValue!.id : null,
      pickupDate: "${pickUpDate!.year}-${pickUpDate!.month}-${pickUpDate!.day}",
      pickupTime: pickUpTimeController.text,
      vehicleTypeId: selectVehicleValue?.id,
      returnVehicleTypeId: dropOffTwoWayController.text.isNotEmpty ||
          pickupTwoWayController.text.isNotEmpty && selectVehicleValueReturn != null
          ? selectVehicleValueReturn!.id
          : selectVehicleValue!.id,
      withReturnPickUp: pickupTwoWayController.text.isEmpty ? null : pickupTwoWayController.text,
      withReturnDropOff: dropOffTwoWayController.text.isEmpty ? null : dropOffTwoWayController.text,
      returnMiles: dropOffTwoWayController.text.isNotEmpty || pickupTwoWayController.text.isNotEmpty
          ? tempStoreReturnMils
          : null,
      isOneWay: isOneWayJourney,
      isWaitAndReturn: jourValue == 'W/R',
    );

    var fareValue = jsonDecode(storedTemFare);

    if(pickupController.text.isEmpty && dropOffController.text.isEmpty){
      fixedFare.value = "0.0";
      slugController.text = "0.0";
    } else  {
      fixedFare.value = fareValue['total_fare']?.toString() ?? '0';
      slugController.text = fareValue['fare']?.toString() ?? '0';
    }
    if (pickupTwoWayController.text.isEmpty &&
        dropOffTwoWayController.text.isEmpty) {
      returnFareValue = '0.0';
      slugControllerReturn.text = '0.0';
    } else {
      returnFareValue = fareValue['return_fare']?.toString() ?? '0';
      slugControllerReturn.text = fareValue['return_fare']?.toString() ?? '0';
    }



    // fixedFare.value = fareValue['total_fare']?.toString() ?? "0";
    // slugController.text = fareValue['fare']?.toString() ?? "0";
    // returnFareValue = fareValue['return_fare']?.toString() ?? "0";
    // slugControllerReturn.text = fareValue['return_fare']?.toString() ?? "0";

    // Route fare comes back without creditCardCharges; re-apply if CREDIT is active.
    _appliedCreditCardCharge = 0.0;
    applyCreditCardCharges();

    debugPrint("Fare -> total: ${fixedFare.value}, fare: ${slugController.text}, return: $returnFareValue");

    if (polylinePointsCoordinate.isNotEmpty) {
      focusMapOnJourney(
        points: [...polylinePointsCoordinate, ...totalMapLayoutFocusPoints],
      );
    }
    update();
    debugPrint("========== [_fetchRouteFromOSRM] END ==========");
  }



  final suggestionFocusNode = FocusNode();
  final suggestionScrollController = ScrollController();

// inside your controller
  final viaFocusNode = FocusNode();
  final viaSuggestionScrollController = ScrollController();

  List<GlobalKey> suggestionItemKeys = [];

  void updateKeys() {
    suggestionItemKeys =
        List.generate(allAddressesData.length, (_) => GlobalKey());
  }

  final GlobalKey suggestionListKey = GlobalKey();
  final GlobalKey suggestionListKeyVia = GlobalKey();

// change move functions to scroll after change:
  void moveHighlightDown({bool viaConditionValue = false}) {
    if (allAddressesData.isEmpty) return;
    highlightedIndex.value =
        (highlightedIndex.value + 1) % allAddressesData.length;
    highlightedIndex.refresh();
    _scrollToHighlighted(scrollDown: true);
  }

  void moveHighlightUp({bool viaConditionValue = false}) {
    if (allAddressesData.isEmpty) return;
    highlightedIndex.value =
        (highlightedIndex.value - 1 + allAddressesData.length) %
            allAddressesData.length;
    highlightedIndex.refresh();
    _scrollToHighlighted(
        scrollDown: false,
        viaCondition: viaConditionValue);
  }

  void _scrollToHighlighted(
      {bool scrollDown = true, bool viaCondition = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = highlightedIndex.value;

      if (i < 0 || i >= suggestionItemKeys.length) return;

      final itemCtx = suggestionItemKeys[i].currentContext;

      final listCtx =
          /*selectedTextFieldsValue.value !=
          "via"?*/
          suggestionListKey
              .currentContext /*:suggestionListKeyVia.currentContext*/;

      if (itemCtx != null &&
          listCtx != null &&
          suggestionScrollController.hasClients) {
        final RenderBox itemBox = itemCtx.findRenderObject() as RenderBox;

        final RenderBox listBox = listCtx.findRenderObject() as RenderBox;

        final Offset itemOffset =
            itemBox.localToGlobal(Offset.zero, ancestor: listBox);

        final double itemTopLocal = itemOffset.dy;

        final double itemBottomLocal = itemTopLocal + itemBox.size.height;

        final double viewportHeight = listBox.size.height;

        final double currentOffset = suggestionScrollController.offset;

        double targetOffset = currentOffset;

        const double edgeMargin = 8.0;

        if (itemBottomLocal > viewportHeight - edgeMargin) {
          final double delta = itemBottomLocal - (viewportHeight - edgeMargin);

          targetOffset = (currentOffset + delta).clamp(
            suggestionScrollController.position.minScrollExtent,
            suggestionScrollController.position.maxScrollExtent,
          );
        } else if (itemTopLocal < edgeMargin) {
          final double delta = itemTopLocal - edgeMargin; // negative

          targetOffset = (currentOffset + delta).clamp(
            suggestionScrollController.position.minScrollExtent,
            suggestionScrollController.position.maxScrollExtent,
          );
        } else {
          return; // already visible
        }

        _instantOrSmoothScroll(targetOffset, currentOffset);
      } else {
        _fallbackScroll(i, scrollDown);
      }
    });
  }

  void _fallbackScroll(int index, bool scrollDown) {
    if (!suggestionScrollController.hasClients) return;

    const double itemHeight = 48.0;
    const double topPadding = 15.0;
    final currentOffset = suggestionScrollController.offset;
    final viewport = suggestionScrollController.position.viewportDimension;
    final visibleStart = currentOffset;
    final visibleEnd = currentOffset + viewport;

    final itemTop = topPadding + index * itemHeight;
    final itemBottom = itemTop + itemHeight;

    double target = currentOffset;
    const double margin = itemHeight * 0.12;

    if (itemBottom > visibleEnd) {
      target = itemBottom - viewport + margin;
    } else if (itemTop < visibleStart) {
      target = itemTop - margin;
    } else {
      return;
    }

    target = target.clamp(
      suggestionScrollController.position.minScrollExtent,
      suggestionScrollController.position.maxScrollExtent,
    );

    _instantOrSmoothScroll(target, currentOffset);
  }

  void _instantOrSmoothScroll(double targetOffset, double currentOffset) {
    if (!suggestionScrollController.hasClients) return;

    // difference between current & target
    final double diff = (targetOffset - currentOffset).abs();

    // if small distance -> jump instantly
    if (diff < 60) {
      suggestionScrollController.jumpTo(targetOffset);
    } else {
      // if bigger move -> smooth scroll
      suggestionScrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    }
  }

  RxInt suggestionSelectedIndex = 0.obs;

  void tapSelect(int index) {
    if (allAddressesData.isEmpty) return;
    final selected = allAddressesData[index];
    final suggestion = selected.name!;
    final postCode = selected.postcode!;
    if (selectedTextFieldsValue.value == "PICKUP LOCATION") {
      int index = polyLineMarkerInfo
          .indexWhere((test) => test.markerType == "PICKUP LOCATION");
      if (index != -1) {
        polyLineMarkerInfo.remove(polyLineMarkerInfo[index]);
      }
      polylinePoints.add(
        LatLng(selected.lat!, selected.lon!),
      );
      polyLineMarkerInfo.add(ViaPoint(
        lat: selected.lat!,
        lng: selected.lon!,
        markerType: "PICKUP LOCATION",
        address: '',
      ));
      pickupController.text = "$suggestion $postCode".toUpperCase();
      fetchRouteFromOSRM();
    } else if (selectedTextFieldsValue.value == "DROP LOCATION") {
      int index = polyLineMarkerInfo
          .indexWhere((test) => test.markerType == "DROP LOCATION");
      if (index != -1) {
        polyLineMarkerInfo.remove(polyLineMarkerInfo[index]);
      }
      polylinePoints.add(
        LatLng(selected.lat!, selected.lon!),
      );
      polyLineMarkerInfo.add(ViaPoint(
        lat: selected.lat!,
        lng: selected.lon!,
        markerType: "DROP LOCATION",
        address: '',
      ));
      dropOffController.text = "$suggestion $postCode".toUpperCase();
      fetchRouteFromOSRM();
    } else if (selectedTextFieldsValue.value == "Create Booking PICKUP") {
      int index = polyLineMarkerInfo
          .indexWhere((test) => test.markerType == "Create Booking PICKUP");
      if (index != -1) {
        polyLineMarkerInfo.remove(polyLineMarkerInfo[index]);
      }
      polylinePoints.add(
        LatLng(selected.lat!, selected.lon!),
      );
      polyLineMarkerInfo.add(ViaPoint(
        lat: selected.lat!,
        lng: selected.lon!,
        markerType: "Create Booking PICKUP",
        address: '',
      ));
      pickupController.text = "$suggestion $postCode".toUpperCase();
      fetchRouteFromOSRM();
    } else if (selectedTextFieldsValue.value ==
        "Create Booking DROP LOCATION") {
      int index = polyLineMarkerInfo.indexWhere(
          (test) => test.markerType == "Create Booking DROP LOCATION");

      if (index != -1) {
        polyLineMarkerInfo.remove(polyLineMarkerInfo[index]);
      }

      polylinePoints.add(
        LatLng(selected.lat!, selected.lon!),
      );
      polyLineMarkerInfo.add(ViaPoint(
        lat: selected.lat!,
        lng: selected.lon!,
        markerType: "Create Booking DROP LOCATION",
        address: '',
      ));

      dropOffController.text = "$suggestion $postCode".toUpperCase();
      fetchRouteFromOSRM();

    } else if (selectedTextFieldsValue.value == "DROP TWO WAY LOCATION") {
      int index = polyLineMarkerInfo
          .indexWhere((test) => test.markerType == "DROP TWO WAY LOCATION");

      if (index != -1) {
        polyLineMarkerInfo.remove(polyLineMarkerInfo[index]);
      }

      polylinePoints.add(
        LatLng(selected.lat!, selected.lon!),
      );
      polyLineMarkerInfo.add(ViaPoint(
        lat: selected.lat!,
        lng: selected.lon!,
        markerType: "DROP TWO WAY LOCATION",
        address: '',
      ));

      dropOffTwoWayController.text = "$suggestion $postCode".toUpperCase();
      fetchRouteFromOSRM();
    } else if (selectedTextFieldsValue.value == "PICKUP TWO WAY LOCATION") {
      int index = polyLineMarkerInfo
          .indexWhere((test) => test.markerType == "PICKUP TWO WAY LOCATION");

      if (index != -1) {
        polyLineMarkerInfo.remove(polyLineMarkerInfo[index]);
      }

      polylinePoints.add(
        LatLng(selected.lat!, selected.lon!),
      );
      polyLineMarkerInfo.add(ViaPoint(
        lat: selected.lat!,
        lng: selected.lon!,
        markerType: "PICKUP TWO WAY LOCATION",
        address: '',
      ));

      pickupTwoWayController.text = "$suggestion $postCode".toUpperCase();
      fetchRouteFromOSRM();
    }

    allAddressesData.clear();
    highlightedIndex.value = 0;
    update();
  }


  changeJourneyFtn() async{
    pickupTwoWayController.clear();
    dropOffTwoWayController.clear();
    dashboardRNZoneValue = null;
    dashboardRN1ZoneValue = null;


    tempStoreReturnMils = null;
    FocusScope.of(Get.context!).requestFocus(pickupTwoTextFieldFocusNode);
    polyLineMarkerInfo.removeWhere((item) =>
    item.markerType == "PICKUP TWO WAY LOCATION" ||
        item.markerType == "DROP TWO WAY LOCATION"
    );


    markers.removeWhere((marker) =>
    marker.type == "pickup two way" ||
        marker.type == "dropOff two way" ||
        marker.type == "via with return"
    );
    final pickupPolylineIndex = polyLineMarkerInfo
        .indexWhere((e) => e.markerType == "PICKUP TWO WAY LOCATION");

    if (pickupPolylineIndex >= 0) {
      polyLineMarkerInfo.removeAt(pickupPolylineIndex);
    }
    final pickupMarkerIndex =
    markers.indexWhere((e) => e.type == "pickup two way");
    if (pickupMarkerIndex >= 0) {
      markers.removeAt(pickupMarkerIndex);
    }
    pickupTwoWayController.clear();
    clearReturnViaIfNoPickupAndDrop();
    selectAirportControllerReturn.clear();
    arrivalReturnTimeController.clear();
    isAirportResponseReturn.value = false;

    polyLineMarkerInfo.removeWhere((item) => item.markerType == "PICKUP TWO WAY LOCATION");
    if (markers is List<CustomMarker>) {
      markers.removeWhere((marker) => marker.type == "PICKUP TWO WAY LOCATION");
    }
    dropDownShow.value = false;
    FocusScope.of(Get.context!).requestFocus(dropOffTwoWayTextFieldFocusNode);

    final dropPolylineIndex = polyLineMarkerInfo
        .indexWhere((e) => e.markerType == "DROP TWO WAY LOCATION");

    if (dropPolylineIndex >= 0) {
      polyLineMarkerInfo.removeAt(dropPolylineIndex);
    }
    final dropOffMarkerIndex =
    markers.indexWhere((e) => e.type == "dropOff two way");

    if (dropOffMarkerIndex >= 0) {
      markers.removeAt(dropOffMarkerIndex);
    }
    markers.removeWhere((marker) => marker.type == "via with return");

    //  Route API
    fetchRouteFromOSRM();
    update();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get dashboard data

  FocusNode driverDropdownFocusNode = FocusNode();

  DashboardDataModel? dashboardAllData;
  DashboardDriverObject? selectDriverValue;
  DashboardDriverObject? selectDriverValueReturn;
  DashboardSubsidiaryObject? selectSubsidiariesValue;
  DashboardVehicleTypeObject? selectVehicleValue;
  DashboardVehicleTypeObject? selectVehicleValueReturn;
  DashboardVehicleTypeObject? selectMultiVehicleValue;
  PaymentTypeObject? selectPaymentTypeValue;
  JourneyTypeObject? selectJourneyTypeValue;
  List<BookingTabObject>? bookingTabsList;
  String? bookingTabs;
  int selectedTabId = 1;

  RxBool dashboardDataLoader = false.obs;



  Future<void> getBookingCounts() async {
    try {
      var response = await Api().get("enumerations/booking-count", sendCompanyId: true);
      if (response.statusCode == 200) {
        List<dynamic> apiTabs = response.data['booking_tabs'] ?? [];
        if (bookingTabsList != null && bookingTabsList!.isNotEmpty) {
          for (var apiTab in apiTabs) {
            int index = bookingTabsList!.indexWhere((element) => element.id == apiTab['id']);
            if (index != -1) {
              bookingTabsList![index].bookingCount = apiTab['booking_count'] ?? 0;
              if (apiTab['booking_tabs'] != null) {
                bookingTabsList![index].bookingTabs = apiTab['booking_tabs'];
              }
            }
          }
          update();
        }
      }
    } catch (e) {
      print("Error fetching booking counts: $e");
    }
  }

  void startBookingCountTimer() {
    _bookingCountTimer?.cancel();
    _bookingCountTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      // await getBookingCounts();
    });
  }

  dashboardData() async {
    dashboardDataLoader(true);
    var response = await Api().get("enumerations/get", sendCompanyId: true);
    if (response.statusCode == 200) {
      dashboardAllData = DashboardDataModel.fromJson(response.data);
      selectSubsidiariesValue = dashboardAllData!.subsidiaries![0];
      bookingTabsList = dashboardAllData!.bookingTabs;
      bookingTabsList!.first.selectedClr!.value = true;
      bookingTabsList!.add(
        BookingTabObject(
          bookingCount: 0,
          bookingTabs: "JOB DUE BY",
          id: 0,
          deletedClr: false.obs,
          selectedClr: true.obs,
          dropDownList: [
            "JOB DUE BY",
            "15 MIN",
            "30 MIN",
            "60 MIN",
          ],
        ),
      );
      bookingTabsList!.add(
        BookingTabObject(
            bookingCount: 0,
            bookingTabs: "DELETE SELECTION",
            id: 0,
            selectedClr: false.obs,
            deletedClr: true.obs,
            dropDownList: []),
      );

      selectPaymentTypeValue = dashboardAllData!.paymentTypes![0];
      selectJourneyTypeValue = dashboardAllData!.journeyTypes![0];
      await getBookingCounts();
      startBookingCountTimer();
      if (dashboardAllData!.vehicleTypes != null &&
          dashboardAllData!.vehicleTypes!.isNotEmpty) {
        try {
          // List me se 'saloon' naam ka vehicle object filter karein
          DashboardVehicleTypeObject saloonVehicle =
              dashboardAllData!.vehicleTypes!.firstWhere(
            (vehicle) => vehicle.name?.toLowerCase().trim() == 'saloon',
            orElse: () => dashboardAllData!.vehicleTypes!
                .first, // Agar saloon na mile to pehla item select ho jaye
          );

          // Dono Outward aur Return fields ko page load par Saloon assign kar diya
          selectVehicleValue = saloonVehicle;
          selectVehicleValueReturn = saloonVehicle;
        } catch (e) {
          // Kisi unexpected crash se bachne k lye fallback safe index [0]
          selectVehicleValue = dashboardAllData!.vehicleTypes![0];
          selectVehicleValueReturn = dashboardAllData!.vehicleTypes![0];
        }
      }

      selectVehicleValue = dashboardAllData!.vehicleTypes![0];
      await getAccountData(subsidiariesId: dashboardAllData!.subsidiaries![0].id);
      fetchEscortList();
      getDashboardTableData(tableId: bookingTabsList!.first.id);
      dashboardDataLoader(false);
      update();
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get account data
  DashboardAccountModel? dashboardAccountData;
  DashboardAccountObject? selectAccountValue;
  DepartmentObject? selectDepartmentData;

  Future<void> getAccountData({subsidiariesId}) async {
    var response = await Api().get("accounts/subsidiary/$subsidiariesId", sendCompanyId: true,);
    if (response != null && response.statusCode == 200) {
      selectDepartmentData = null;
      selectAccountValue = null;
      dashboardAccountData = DashboardAccountModel.fromJson(response.data);
      update();
    }
  }

  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get dashboard table data
  bool isTableLoading = false;
  DashboardTableModel? dashboardTableModelData;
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

  RxInt dashboardTableCurrentPage = 1.obs;
  RxInt dashboardTableTotalPages = 1.obs;
  final int dashboardTableLimit = 20;

  Timer? _tableDashboardBebounce;

  // 👇 ye function har baar text change hone par call hoga
  Future<void> onTableChangeHandler({required String tableId}) async {
    const duration = Duration(milliseconds: 800); // 800ms ka delay]
    // selectedTextFieldsValue.value = "";
    // 👇 Agar pehle se koi timer chal raha ho to usse cancel karo
    if (_tableDashboardBebounce?.isActive ?? false)
      _tableDashboardBebounce!.cancel();

    // 👇 Naya timer start karo
    _tableDashboardBebounce = Timer(duration, () {
      _stopTableDataTyping(tableId: tableId);
    });
  }

  void _stopTableDataTyping({required String tableId}) {
    // 👇 Yahan API call ya search function call karna hai
    getDashboardTableData(tableId: tableId);
  }

  Timer? _timer;

  String? jobDue;

  getDashboardTableData({tableId}) async {
    isTableLoading = true;
    update();
    String selectJobDue = "";
    if (jobDue != null) {
      if (jobDue == "15 MIN") {
        selectJobDue = "15";
      } else if (jobDue == "30 MIN") {
        selectJobDue = "30";
      } else {
        selectJobDue = "60";
      }
    }
    var response =
        await Api().get("bookings/getbytabs/$tableId",  sendCompanyId: true, queryParameters: {
      "page": dashboardTableCurrentPage.value,
      "limit": dashboardTableLimit,
      "reference_number": referenceNumber.text,
      "pickup_date": pickupDate.text,
      "pickup_time": pickupTime.text,
      "name": name.text,
      "pickup": pickup.text,
      "dropoff": dropOff.text,
      "account_name": accountName.text,
      "driver_name": driverName.text,
      "notes": notes.text,
      "fares": fares.text,
      "booking_status": bookingStatus.text,
      "journey_type": journeyType.text,
      "payment_type": paymentType.text,
      "vehicle_type_name": vehicleTypeName.text,
      "job_due=": selectJobDue
    });
    if (response.statusCode == 200) {
      selectedTabId = tableId;
      dashboardTableModelData = DashboardTableModel.fromJson(response.data);
      dashboardTableTotalPages.value = dashboardTableModelData!.totalPages!;
      _checkBookingsTimeAndPlaySound(dashboardTableModelData?.data ?? []);
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
        // getDashboardTableData(tableId: selectedTabId);
      });
    }

    isTableLoading = false;
    update();
  }

  void dashboardTablePageChange(int page) {
    dashboardTableCurrentPage.value = page;
    getDashboardTableData(tableId: selectedTabId);
  }

  final AudioPlayer _audioPlayer = AudioPlayer();



  /// Sound Notification
  Future<void> playNotificationSound() async {
    try {
      String baseApi = Environment().config.baseUrl;
      String rootUrl = baseApi.replaceAll('api/', '');
      String soundUrl = "${rootUrl}uploads/notification.mp3";
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(soundUrl));
    } catch (e) {
      print("Error playing sound: $e");
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get table data status base
  int temSelectedTab = 1;
  int selectionIndex = 0;

  getTableDataStatus({index, value}) async {
    int selectedIndex =
        bookingTabsList!.indexWhere((test) => test.selectedClr!.value == true);
    if (selectedIndex != -1) {
      bookingTabsList![selectedIndex].selectedClr!.value = false;
    }
    if (value != null) {
      bookingTabsList![index].selectedDropDownValue = value;
      bookingTabsList![temSelectedTab].selectedClr!.value =
          true; // <-- fix selection
      jobDue = value;
    } else {
      if (bookingTabsList![index].deletedClr!.value == true) {
        return;
      }
      if (selectedIndex != -1) {
        bookingTabsList![selectedIndex].selectedClr!.value = false;
      }
      bookingTabsList![index].selectedClr!.value = true; // <-- fix selection}
    }
    print(bookingTabsList![index].id);
    if (value == null) {
      getDashboardTableData(tableId: bookingTabsList![index].id);
    } else {
      getDashboardTableData(tableId: bookingTabsList![temSelectedTab].id);

      ///testing
    }
    update();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> delete job api
  List<BookingObjectData>? selectedDeletesItems;

  deleteJobs() async {
    // 1. Guard clause: Exit early if nothing is selected or list is null
    if (selectedDeletesItems == null || selectedDeletesItems!.isEmpty) {
      BotToast.showText(text: "Please select deleted items");
      return;
    }

    // 2. Efficiently extract IDs
    final List<int> idsToDelete =
        selectedDeletesItems!.map((item) => int.parse(item.id!)).toList();

    final Map<String, dynamic> payload = {"id": idsToDelete};

    // 3. Pass the payload to the delete call
    final response =
        await Api().delete("bookings/bulkdelete", formData: payload);
    if (response.statusCode == 200) {
      // 4. Update the local UI state efficiently
      // Using removeWhere is faster than a nested for-loop
      dashboardTableModelData?.data?.removeWhere(
        (item) => idsToDelete.contains(int.tryParse(item.id ?? '')),
      );
      // 5. Cleanup selection
      selectedDeletesItems?.clear();
      update();
    }
  }



  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get phone numbers

  /// Current Time
  void _checkBookingsTimeAndPlaySound(List<BookingObjectData> bookings) {
    if (bookings.isEmpty) return;
    DateTime now = DateTime.now();
    String currentDateStr = DateFormat('yyyy-MM-dd').format(now);
    String currentTimeStr = DateFormat('HH:mm').format(now);
    bool shouldPlaySound = false;
    for (var booking in bookings) {
      if (booking.pickupDate == null || booking.pickupTime == null) continue;
      try {
        String bookingDateStr = DateFormat('yyyy-MM-dd').format(booking.pickupDate!);
        String bookingTimeStr = booking.pickupTime!.trim();
        if (bookingTimeStr.contains("AM") || bookingTimeStr.contains("PM")) {
          DateTime parsedTime = DateFormat("hh:mm a").parse(bookingTimeStr);
          bookingTimeStr = DateFormat("HH:mm").format(parsedTime);
        }
        bool isSameDate = (bookingDateStr == currentDateStr);
        bool isSameTime = (bookingTimeStr == currentTimeStr);
        if (isSameDate && isSameTime) {
          String uniqueBookingKey = "${booking.id}_${bookingTimeStr}";
          if (!_playedBookingIds.contains(uniqueBookingKey)) {
            _playedBookingIds.add(uniqueBookingKey);
            shouldPlaySound = true;
          }
        }
      } catch (e) {
        print("Date/Time Parsing Error: $e");
      }
    }
    if (shouldPlaySound) {
      playNotificationSound();
    }
  }

  Timer? _phoneNumberBebounce;
// 👇 ye function har baar text change hone par call hoga
  Future<void> onPhoneNoChangeHandler(
      {required String fieldName, required String searchingText}) async {
    const duration = Duration(milliseconds: 800); // 800ms ka delay]
// selectedTextFieldsValue.value = "";
// 👇 Agar pehle se koi timer chal raha ho to usse cancel karo
    if (_phoneNumberBebounce?.isActive ?? false) _phoneNumberBebounce!.cancel();
// 👇 Naya timer start karo
    _phoneNumberBebounce = Timer(duration, () {
      _stopPhoneNoTyping(fieldName: fieldName, searchingText: searchingText);
    });
  }



  void _stopPhoneNoTyping( {required String fieldName, required String searchingText}) {
// 👇 Yahan API call ya search function call karna hai
    getPhoneNumberOfUSers(fieldsName: fieldName, searchingText: searchingText);
  }


  GetPhoneNumbersModel? customerPhoneNumber;
  final Rx<FocusNode> suggestionPhoneFocusNode = FocusNode().obs;

  Future<void> getPhoneNumberOfUSers({
    required String fieldsName,
    required String searchingText,
  }) async {
    dashboardDataLoader(true);

    var response = await Api().get("customers/search?mobile=$searchingText",sendCompanyId: true,);
    if (response.statusCode == 200) {
      final list = response.data['customer'];
      if (list != null && list.isNotEmpty) {
        customerPhoneNumber = GetPhoneNumbersModel.fromJson(response.data);
      } else {
        customerPhoneNumber = null;   // empty → dropdown shows "No data"
      }
      dashboardDataLoader(false);
      update();                       // rebuild GetBuilder → autocomplete refilters
    }
  }

  TextEditingController newCustomController = TextEditingController();
  FocusNode newCustomFieldKey = FocusNode();
  FocusNode newCustomKeyboardFocusNode = FocusNode();
  final Rx<FocusNode> suggestionNewCustomFocusNode = FocusNode().obs;
  Timer? _newCustomDebounce;

  // ==================== DEBOUNCE HANDLER ====================
  Future<void> onNewCustomChangeHandler(
      {required String fieldName, required String searchingText}) async {
    const duration = Duration(milliseconds: 800);
    if (_newCustomDebounce?.isActive ?? false) _newCustomDebounce!.cancel();
    _newCustomDebounce = Timer(duration, () {
      _stopNewCustomTyping(fieldName: fieldName, searchingText: searchingText);
    });
  }

  void _stopNewCustomTyping(
      {required String fieldName, required String searchingText}) {
    getPhoneNumberOfUSers(fieldsName: fieldName, searchingText: searchingText);
  }


  double _appliedCreditCardCharge = 0.0;
  String? _lastAutoCreditCardText;

  bool get isCreditCardPaymentSelected =>
      selectPaymentTypeValue?.name?.toUpperCase().contains('CREDIT') == true;

  CompanyConfiguration? get _activeCompanyConfig =>
      AuthController.activeCompanyConfiguration;

  /// Computes the credit card surcharge from company configuration:
  /// percentage of [baseTotal] when `amount_type` is `PERCENTAGE`, or direct
  /// amount when `AMOUNT`.
  double? computeCreditCardChargeFromConfig(double baseTotal) {
    final config = _activeCompanyConfig;
    if (config == null) return null;
    final double? rawCharge =
        double.tryParse((config.creditCardCharges ?? '').trim());
    if (rawCharge == null || rawCharge < 0) return null;

    final String type = (config.amountType ?? '').trim().toUpperCase();
    if (type == 'PERCENTAGE') {
      return double.parse(((baseTotal * rawCharge) / 100).toStringAsFixed(2));
    }
    return double.parse(rawCharge.toStringAsFixed(2));
  }

  /// Applies (when Credit Card is selected) or removes (when switched away)
  /// the configured credit card surcharge on both `fixedFare` and
  /// `creditCardChargesController` (Extra Fares -> CREDIT CARD).
  void applyCreditCardCharges() {
    final double currentTotal = double.tryParse(fixedFare.value.trim()) ?? 0.0;
    double baseTotal = currentTotal - _appliedCreditCardCharge;
    if (baseTotal < 0) baseTotal = 0.0;

    if (baseTotal == 0.0 && _appliedCreditCardCharge == 0.0) {
      final double slugVal = double.tryParse(slugController.text.trim()) ?? 0.0;
      if (slugVal > 0) baseTotal = slugVal;
    }

    if (isCreditCardPaymentSelected) {
      final double? charge = computeCreditCardChargeFromConfig(baseTotal);
      if (charge == null) return;

      final String formattedCharge = charge.toStringAsFixed(2);
      creditCardChargesController.text = formattedCharge;
      _lastAutoCreditCardText = formattedCharge;
      _appliedCreditCardCharge = charge;
      fixedFare.value = (baseTotal + charge).toStringAsFixed(2);
    } else {
      final bool wasAuto = _appliedCreditCardCharge != 0.0 ||
          (_lastAutoCreditCardText != null &&
              creditCardChargesController.text.trim() ==
                  _lastAutoCreditCardText);
      if (wasAuto) {
        fixedFare.value = baseTotal.toStringAsFixed(2);
        creditCardChargesController.clear();
      }
      _appliedCreditCardCharge = 0.0;
      _lastAutoCreditCardText = null;
    }
  }

  /// Updates the selected payment type and syncs credit card surcharge.
  void onPaymentTypeChanged(PaymentTypeObject? value) {
    selectPaymentTypeValue = value;
    applyCreditCardCharges();
    update();
  }

  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get Fare API
  getFaresCalculation({bool extraFare = false}) async {
    final String currentCcText = creditCardChargesController.text.trim();
    final bool clearedInExtraFares = extraFare &&
        currentCcText.isEmpty &&
        _lastAutoCreditCardText != null;
    final bool hasManualCc =
        currentCcText.isNotEmpty && currentCcText != _lastAutoCreditCardText;
    final bool shouldAutoApplyCc = isCreditCardPaymentSelected &&
        !clearedInExtraFares &&
        !hasManualCc &&
        _activeCompanyConfig?.creditCardCharges != null;

    if (clearedInExtraFares) {
      _appliedCreditCardCharge = 0.0;
      _lastAutoCreditCardText = null;
    }

    final storedTemFare = await getFares(
      // day: ,
      journeyTypeId: selectJourneyTypeValue!.id,
      multiReservationList:
          multiReservationList.isEmpty ? null : multiReservationList,
      dropOff: dropOffController.text,
      pickup: pickupController.text,
      miles: tempStoreMils,
      dropoffPlotId:
          dashboardDZoneValue != null ? dashboardDZoneValue!.id : null,
      pickUpPlotId: dashboardZoneValue != null ? dashboardZoneValue!.id : null,
      // Return-journey zones — without these the fare API never sees them.
      returnpickUpPlotId: pickupTwoWayController.text.isNotEmpty &&
              dashboardRNZoneValue != null
          ? dashboardRNZoneValue!.id
          : null,
      returndropoffPlotId: dropOffTwoWayController.text.isNotEmpty &&
              dashboardRN1ZoneValue != null
          ? dashboardRN1ZoneValue!.id
          : null,

      pickupDate: "${pickUpDate!.year}-${pickUpDate!.month}-${pickUpDate!.day}",
      pickupTime: pickUpTimeController.text,
      vehicleTypeId: selectVehicleValue == null ? null : selectVehicleValue!.id,
      returnVehicleTypeId :selectVehicleValueReturn == null ? null : selectVehicleValueReturn!.id,
      congestionCharges: congestionChargesController.text.isEmpty
          ? null
          : congestionChargesController.text,
      partingCharges: parkingChargesController.text.isEmpty
          ? null
          : parkingChargesController.text,
      meetGreet:
          meetGreetController.text.isEmpty ? null : meetGreetController.text,
      waitingCharges: waitingChargesController.text.isEmpty
          ? null
          : waitingChargesController.text,
      extraDropCharges: extraDropChargesController.text.isEmpty
          ? null
          : extraDropChargesController.text,
      creditCardCharges: shouldAutoApplyCc || creditCardChargesController.text.isEmpty
          ? null
          : creditCardChargesController.text,
      companyPrice: companyPriceController.text.isEmpty
          ? null
          : companyPriceController.text,

      withReturnPickUp: pickupTwoWayController.text.isEmpty
          ? null
          : pickupTwoWayController.text,
      withReturnDropOff: dropOffTwoWayController.text.isEmpty
          ? null
          : dropOffTwoWayController.text,
      returnPickupDate:
          "${pickUpDateReturn!.year}-${pickUpDateReturn!.month}-${pickUpDateReturn!.day}",
      returnPickupTime:
      // pickUpTimeControllerReturn.text.isEmpty
      //     ? null
      //     :
      pickUpTimeControllerReturn.text,
      // selectVehicleValueReturn
      returnCompanyPrice: companyPriceController.text.isEmpty
          ? null
          : companyPriceController.text,
      returnParkingCharges: returnCompanyPriceController.text.isEmpty
          ? null
          : returnCompanyPriceController.text,
      returnMiles: dropOffTwoWayController.text.isNotEmpty &&
          pickupTwoWayController.text.isNotEmpty &&
          tempStoreReturnMils != null
          ? tempStoreReturnMils
          : null,
      isOneWay: isOneWayJourney,
      isWaitAndReturn: jourValue == 'W/R',
    );
    var fareValue = jsonDecode(storedTemFare);
    // Extract fares safely
    final totalFare =
        fareValue == null ? "0" : (fareValue['total_fare'] ?? "0").toString();
    final returnFare =
        fareValue == null ? "0" : (fareValue['return_fare'] ?? "0").toString();
    // Calculate one-way fare (excluding return segment)
    double total = double.tryParse(totalFare) ?? 0.0;
    double ret = double.tryParse(returnFare) ?? 0.0;
    final oneWayFare = (total - ret).toStringAsFixed(2);
    fixedFare.value = total.toStringAsFixed(2);
    // fixedFare.value = oneWayFare;
    returnFareValue = returnFare;
    slugControllerReturn.text = returnFare;
    if(extraFare == false){
      slugController.text = oneWayFare;
    }
    if (shouldAutoApplyCc) {
      _appliedCreditCardCharge = 0.0;
      applyCreditCardCharges();
    } else {
      _lastAutoCreditCardText = null;
      _appliedCreditCardCharge =
          double.tryParse(creditCardChargesController.text.trim()) ?? 0.0;
    }
    print("Fixed fare Value-- ${fixedFare.value}");
    print("returnFareValue-- ${returnFareValue}");
    print("slugControllerReturn-- ${slugControllerReturn.text}");
    print("slugController-- ${slugController.text}");
    update();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Multi Reservation variables
  var datePickerResetKey = UniqueKey();
  DateTime? multiReservationFromDate = DateTime.now();
  DateTime? multiReservationToDate = DateTime.now();
  final multiReservationToTimeController = TextEditingController(
      text:
          "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}");
  final returnMultiReservationToTimeController = TextEditingController(
      text:
          "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}");

  List<MultiReservation> multiReservationList = [];
  List<String> multiReservationDaysList = [];

  void addDayToTempList(String day) {
    if (multiReservationDaysList.contains(day)) {
      multiReservationDaysList.remove(day);
    } else {
      multiReservationDaysList.add(day);
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> start to end date are filters
  List<DateTime> getDatesBetween({
    required DateTime start,
    required DateTime end,
  }) {
    List<DateTime> dates = [];

    DateTime current = DateTime(start.year, start.month, start.day);

    while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
      dates.add(current);
      current = current.add(const Duration(days: 1));
    }

    return dates;
  }


  Future<void> checkDriverSinBinStatus(DashboardDriverObject? driver, {bool isReturn = false}) async {
    if (driver == null) {
      if (isReturn) {
        selectDriverValueReturn = null;
      } else {
        selectDriverValue = null;
      }
      update();
      return;
    }

    BotToast.showLoading();
    try {
      // driver.id is either a String or incessantly parse/cast  String to int
      final dynamic driverId = driver.id is String ? int.tryParse(driver.id.toString()) ?? driver.id : driver.id;

      var response = await Api().get(
        "sinbin/driver-check",
        sendCompanyId: true,
        queryParameters: {"driver_id": driverId},
      ).timeout(const Duration(seconds: 20));

      BotToast.closeAllLoading();

      if (response.statusCode == 200) {
        final sinBinData = CheckSinBinDriver.fromJson(response.data);
        if (sinBinData.isInSinbin) {
          Get.defaultDialog(
            title: "SinBin Alert",
            middleText: "This driver is in SinBin. Are you sure to dispatch this driver?",
            textConfirm: "Yes",
            textCancel: "No",
            confirmTextColor: Colors.white,
            buttonColor: DynamicColors.primaryClr,
            onConfirm: () {
              if (isReturn) {
                selectDriverValueReturn = driver;
              } else {
                selectDriverValue = driver;
              }
              Get.back();
              update();
            },
            onCancel: () {
              if (isReturn) {
                selectDriverValueReturn = null;
              } else {
                selectDriverValue = null;
              }
              update();
            },
          );
        } else {
          if (isReturn) {
            selectDriverValueReturn = driver;
          } else {
            selectDriverValue = driver;
          }
          update();
        }
      }
    } catch (e) {
      BotToast.closeAllLoading();
      print("API Error or Timeout: $e");

      // Timeout or parsing failure fallback
      if (isReturn) {
        selectDriverValueReturn = driver;
      } else {
        selectDriverValue = driver;
      }
      update();
      BotToast.showText(text: "Check SinBin failed (Timeout). Driver selected by default.");
    }
  }


  addToMultiReservation({
    DateTime? startTime,
    DateTime? endTime,
    required List<String> selectedDays,
    required String time,
    returnTime,
  }) async {
    if (startTime == null || endTime == null) {
      return BotToast.showText(
          text: "Please select start and end date with time");
    }

    if (selectedDays.isEmpty) {
          return BotToast.showText(text: "Please select day");
    }

    multiReservationList.clear();

    final allDates = getDatesBetween(start: startTime, end: endTime);

    // Convert selected day names → weekday numbers
    final selectedWeekdays = selectedDays.map(dayNameToWeekday).toList();

    for (final DateTime date in allDates) {
      if (selectedWeekdays.contains(date.weekday)) {
        final dayIndex = selectedWeekdays.indexOf(date.weekday);

        multiReservationList.add(
          MultiReservation(
            startDate: "${date.year}-${date.month}-${date.day}",
            day: selectedDays[dayIndex],
            exclude: false,
            // time: time,
            // returnTime: returnTime,
            returnTime: time,
            endTime: returnTime,
          ),
        );
      }
    }

    refreshMultiReservationData();
  }

  int dayNameToWeekday(String day) {
    switch (day.toLowerCase()) {
      case 'monday':
        return DateTime.monday;
      case 'tuesday':
        return DateTime.tuesday;
      case 'wednesday':
        return DateTime.wednesday;
      case 'thursday':
        return DateTime.thursday;
      case 'friday':
        return DateTime.friday;
      case 'saturday':
        return DateTime.saturday;
      case 'sunday':
        return DateTime.sunday;
      default:
        throw Exception("Invalid day name");
    }
  }

  void resetMultiReservationFields() {
    multiReservationFromDate = DateTime.now();
    multiReservationToDate = DateTime.now();
    String currentTime =
        "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
    multiReservationToTimeController.text = currentTime;
    returnMultiReservationToTimeController.text = currentTime;
    multiReservationList.clear();
    multiReservationDaysList.clear();
    mondayValue.value = false;
    tuesdayValue.value = false;
    wednesdayValue.value = false;
    thursdayValue.value = false;
    fridayValue.value = false;
    saturdayValue.value = false;
    sundayValue.value = false;
    datePickerResetKey = UniqueKey();
    update();
  }

  refreshMultiReservationData() async {
    multiReservationDaysList.clear();
    mondayValue.value = false;
    tuesdayValue.value = false;
    wednesdayValue.value = false;
    thursdayValue.value = false;
    fridayValue.value = false;
    saturdayValue.value = false;
    sundayValue.value = false;
    update();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo post dashboard api
  final pickUpNoteController = TextEditingController();
  final dropUpNoteController = TextEditingController();
  final returnPickUpNoteController = TextEditingController();
  final returnDropUpNoteController = TextEditingController();
  ZoneObject? dashboardZoneValue;
  ZoneObject? dashboardRNZoneValue;
  ZoneObject? dashboardRN1ZoneValue;
  ZoneObject? dashboardDZoneValue;
  DateTime? pickUpDate = DateTime.now();
  DateTime? pickUpDateReturn = DateTime.now();
  /// Pickup time defaults to the current time, matching [pickUpDate] above.
  /// TimePickerField reads and writes this as a 24h `HH:mm` string.
  final pickUpTimeController = TextEditingController(text: nowHHmm);
  final pickUpTimeControllerReturn = TextEditingController(text: nowHHmm);

  /// Set as soon as the user picks a value in the matching date/time field on
  /// the dashboard form. Anything still false counts as "never chosen".
  bool pickUpDatePicked = false;
  bool pickUpTimePicked = false;
  bool pickUpDateReturnPicked = false;
  bool pickUpTimeReturnPicked = false;
  bool arrivalTimePicked = false;
  bool arrivalReturnTimePicked = false;

  /// Re-seeds every date/time field the user never touched with "now", leaving
  /// user-picked values exactly as chosen. Called just before the booking is
  /// posted: this controller can stay alive for hours, so the date/time seeded
  /// when it was created would otherwise be posted stale.
  void refreshUntouchedDateTimeFields() {
    final now = DateTime.now();
    final nowTime = DateFormat('HH:mm').format(now);
    if (!pickUpDatePicked) pickUpDate = now;
    // An airport pickup's time is left blank on purpose; don't refill it.
    if (!pickUpTimePicked && !isAirportResponse.value) {
      pickUpTimeController.text = nowTime;
    }
    if (!pickUpDateReturnPicked) pickUpDateReturn = now;
    if (!pickUpTimeReturnPicked) pickUpTimeControllerReturn.text = nowTime;
    // if (!arrivalTimePicked) arrivalTimeController.text = nowTime;
    // if (!arrivalReturnTimePicked) arrivalReturnTimeController.text = nowTime;
    update();
  }

  TextEditingController passController = TextEditingController(text: '1');
  final luggController = TextEditingController();
  final sluggController = TextEditingController();
  dynamic selectOrderValue;
  final bookedByController = TextEditingController();

  /// ESCORT dropdown on both booking forms (dashboard_form_widget.dart and
  /// create_new_booking_form.dart). Not yet sent with the booking.
  Escorts? selectEscortValue;

  /// The company's active escorts, from the same `escorts/get` endpoint the
  /// Accounts > Escort screen lists. Loaded by [fetchEscortList].
  List<Escorts> escortList = [];

  Future<void> fetchEscortList() async {
    try {
      // One big page: this feeds a dropdown, not a paginated table.
      final response = await Api().get('escorts/get',
          // queryParameters: {"page": 1, "limit": 1000},
          sendCompanyId: true,
          auth: true);
      if (response.statusCode == 200) {
        final escorts = EscortModel.fromJson(response.data).escorts ?? [];
        escortList = escorts.where((e) => e.active != false).toList();
        // A reload hands out new objects; drop a pick that is not among them.
        if (selectEscortValue != null &&
            !escortList.contains(selectEscortValue)) {
          selectEscortValue = escortList.firstWhereOrNull(
              (e) => e.id == selectEscortValue!.id);

        }
        print(response.data);
        update();
      }
    } catch (e) {
      debugPrint('Error loading escorts: $e');
    }
  }
  List restrictedDrivers = [];
  List childSeatList = [];
  List extraFaresList = [];
  List extraFaresReturnList = [];
  RxList<DriverAttribute> selectedBookingAttributes = <DriverAttribute>[].obs;
  List bookingAttributesList = [];
  List viaPostList = [];
  List viaReturnPostList = [];
  List multiReservationTemp = [];
  List<DashboardVehicleTypeObject> multiVehicleList = [];
  List multiVehicleTempList = [];
  bool isPickBooking = false;
  /// True when the loaded job is the return leg of a paired R/N booking so
  /// edits and updates only apply to this return booking without touching the
  /// outbound one-way booking.
  bool isEditingReturnBooking = false;
  /// Validates the booking form and, when it passes, posts it.
  ///
  /// Returns `true` only when the booking actually reached the backend with a
  /// 200 — every validation bail and every failed request returns `false`, so
  /// callers that navigate away on save (edit_jobs' SAVE [HOME]) can tell a
  /// real save from a toast. Callers that ignore the result are unaffected.
  Future<bool> dashBoardApiValidation({int? id, String? stripeCustomerId}) async {
    if (pickupController.text.isEmpty) {
      BotToast.showText(text: "Please select pickup location");
      return false;
    }

    if (dropOffController.text.isEmpty) {
      BotToast.showText(text: "Please select dropoff location");
      return false;
    }

    if (selectSubsidiariesValue == null) {
      BotToast.showText(text: "Please select subsidiaries");
      return false;
    }

    // if (nameController.text.isEmpty) {
    //   return BotToast.showText(text: "Please write name");
    // }
    //
    // if (emailController.text.isEmpty) {
    //   return BotToast.showText(text: "Please write email");
    // }

    if (mobileController.text.isEmpty) {
      BotToast.showText(text: "Please write mobile");
      return false;
    }
    if (pickUpTimeController.text.isEmpty) {
      BotToast.showText(text: "Please select pickup time");
      return false;
    }
    if (selectJourneyTypeValue == null) {
      BotToast.showText(text: "Please select journey type");
      return false;
    }
    if (selectPaymentTypeValue == null) {
      BotToast.showText(text: "Please select payment type");
      return false;
    }
    if (selectVehicleValue == null) {
      BotToast.showText(text: "Please select vehicle type");
      return false;
    }
// ==================== PASSENGER CHECK START ====================
    if (passController.text.trim().isEmpty) {
      isPassengerError.value = true;
      BotToast.showText(text: "Please enter number of passengers");
      return false;
    }

    int enteredPassengers = int.tryParse(passController.text.trim()) ?? 0;
    int maxAllowedPassengers = selectVehicleValue?.passengers ?? 0;

    // Save validation check: Limit se zyada par Toast show hoga
    if (enteredPassengers > maxAllowedPassengers) {
      isPassengerError.value = true;
      BotToast.showText(
        text: "Passenger limit exceeded for ${selectVehicleValue?.name ?? 'vehicle'}",
      );
      return false;
    } else {
      isPassengerError.value = false;
    }
    // ==================== PASSENGER CHECK END ====================
    // Awaited: the POST used to be fired and forgotten, so an `await` on this
    // method came back while the request was still in flight and the caller
    // could not know whether the booking had saved.
    return await postDashboardApi(
      id: id,
      stripeCustomerId: stripeCustomerId,
    );
  }

  /// Posts the booking. `true` only on a 200 back from the backend.
  Future<bool> postDashboardApi({int? id, String? stripeCustomerId}) async {
    /// Fields the user never opened go out as the current date/time; anything
    /// they picked on the form is posted as selected.
    refreshUntouchedDateTimeFields();

    ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> send restricted driver and child set configuration
    await restrictedDriversListConfig();

    if (viaPoints.isNotEmpty) {
      await postViaListConfig();
    }

    int pickUpTwoIndex =
        markers.indexWhere((test) => test.type == "pickup two way");
    int pickUpIndex = markers.indexWhere((test) => test.type == "pickup");
    int dropOffIndex = markers.indexWhere((test) => test.type == "dropOff");
    int dropOffTwoIndex =
        markers.indexWhere((test) => test.type == "dropOff two way");
    double? pickUpLatLat;
    double? pickUpLngLat;
    double? dropOffLatLat;
    double? dropOffLngLat;
    double? pickUpLatTwoLat;
    double? pickUpLngTwoLat;
    double? dropOffLatTwoLat;
    double? dropOffLngTwoLat;

    // Check if the marker was actually found to avoid errors
    if (pickUpIndex != -1) {
      // Assuming 'lat' is a property or constant available in your scope
      pickUpLatLat = markers[pickUpIndex].point.latitude;
      pickUpLngLat = markers[pickUpIndex].point.longitude;
    }

    // Check if the marker was actually found to avoid errors
    if (dropOffIndex != -1) {
      // Assuming 'lat' is a property or constant available in your scope
      dropOffLatLat = markers[dropOffIndex].point.latitude;
      dropOffLngLat = markers[dropOffIndex].point.longitude;
    }

// Check if the marker was actually found to avoid errors
    if (pickUpTwoIndex != -1) {
      // Assuming 'lat' is a property or constant available in your scope
      pickUpLatTwoLat = markers[pickUpTwoIndex].point.latitude;
      pickUpLngTwoLat = markers[pickUpTwoIndex].point.longitude;
    }
// Check if the marker was actually found to avoid errors
    if (dropOffTwoIndex != -1) {
      // Assuming 'lat' is a property or constant available in your scope
      dropOffLatTwoLat = markers[dropOffTwoIndex].point.latitude;
      dropOffLngTwoLat = markers[dropOffTwoIndex].point.longitude;
    }

    var formData = {
      'pickup': pickupController.text,
      if (dashboardZoneValue != null) 'pickup_plot': dashboardZoneValue!.id,
      'pickup_door_number': pickUpNoteController.text,

      'pickup_latitude': pickUpLatLat,
      'pickup_longitude': pickUpLngLat,
      'dropoff': dropOffController.text,
      if (dashboardDZoneValue != null) 'dropoff_plot': dashboardDZoneValue!.id,
      'dropoff_door_number': dropUpNoteController.text,
      'dropoff_latitude': dropOffLatLat,
      'dropoff_longitude': dropOffLngLat,
      if (viaPostList.isNotEmpty) 'viapoints': jsonEncode(viaPostList),
      // if (nameController.text.isNotEmpty) 'name': nameController.text,
      // if (emailController.text.isNotEmpty) 'email': emailController.text,

      'name':
          nameController.text.isNotEmpty ? nameController.text : 'Passenger',

      'email': emailController.text.isNotEmpty
          ? emailController.text
          : 'Dumy@gmail.com',

      if (mobileController.text.isNotEmpty) 'mobile': mobileController.text,
      if (telController.text.isNotEmpty) 'telephone': telController.text,
      'customer': // '[{name: "${nameController.text}", email: "${emailController.text}", mobile: "${mobileController.text}", telephone: "${telController.text}", blacklist: false}]',
          '[{name: "${nameController.text == "" ? "Passenger" : nameController.text}", email: "${emailController.text == '' ? "Dumy@gmail.com" : emailController.text}", mobile: "${mobileController.text}", telephone: "${telController.text}", blacklist: false}]',
      'pickup_date':
          "${pickUpDate!.year}-${pickUpDate!.month}-${pickUpDate!.day}",
      if (pickUpTimeController.text.isNotEmpty)
        'pickup_time': pickUpTimeController.text.trim(),
      if (minController.text.isNotEmpty) 'lead_time': minController.text,
      'journey_type_id':
          selectJourneyTypeValue != null ? selectJourneyTypeValue!.id : 1,
      if (selectAccountValue != null) 'account_id': selectAccountValue!.id,
      if (selectDepartmentData != null) 'department': selectDepartmentData!.id,
      // ORDER / BY / ESCORT are sent only while the selected account shows
      // them, so a value left over from another account isn't posted.
      if (selectOrderValue != null &&
          (selectAccountValue?.hasOrderNumber == true ||
              (selectAccountValue?.orderNumbers?.isNotEmpty ?? false)))
        'order_number': selectOrderValue is Map
            ? selectOrderValue["order_number"]
            : selectOrderValue.toString(),
      if (bookedByController.text.trim().isNotEmpty &&
          selectAccountValue?.hasBookedBy == true)
        'booked_by': bookedByController.text.trim(),
      'quotation': quotationSwitch.value,
      'sms': true /*smsCheckbox.value*/,
      'emailFlag': emailCheckbox.value,
      if (passController.text.isNotEmpty) 'passengers': passController.text,

      if (luggController.text.isNotEmpty) 'luggages': luggController.text,

      if (sluggController.text.isNotEmpty)
        'hand_luggages': sluggController.text,
      if (selectPaymentTypeValue != null)
        'payment_type_id': selectPaymentTypeValue!.id,
      if (selectVehicleValue != null) 'vehicle_type_id': selectVehicleValue!.id,
      if (selectEscortValue != null && selectAccountValue?.hasEscort == true)
        'escort_id': selectEscortValue!.id,
      if (restrictedDrivers.isNotEmpty)
        'restricted_drivers': jsonEncode(restrictedDrivers),
      if (childSeatList.isNotEmpty) 'child_seat': jsonEncode(childSeatList),
      if (bookingAttributesList.isNotEmpty)
        'driver_attributes': jsonEncode(bookingAttributesList),
      if (parkingChargesController.text.isNotEmpty)
        'parking_charges': parkingChargesController.text,
      if (congestionChargesController.text.isNotEmpty)
        'congestion_charges': congestionChargesController.text,

      if (meetGreetController.text.isNotEmpty)
        'meet_and_greet': meetGreetController.text,

      if (waitingChargesController.text.isNotEmpty)
        'waiting_charges': waitingChargesController.text,
      if (extraDropChargesController.text.isNotEmpty)
        'extra_drop_charges': extraDropChargesController.text,

      if (creditCardChargesController.text.isNotEmpty)
        'credit_card_charges': creditCardChargesController.text,
      if (companyPriceController.text.isNotEmpty)
        'company_price': companyPriceController.text,
      if (!isEditingReturnBooking && returnCompanyPriceController.text.isNotEmpty)
        'return_company_price': returnCompanyPriceController.text,
      if (!isEditingReturnBooking &&
          parkingChargesReturnController.text.isNotEmpty &&
          selectJourneyTypeValue!.id == 3)
        'return_parking_charges': parkingChargesReturnController.text,
      if (!isEditingReturnBooking &&
          congestionChargesReturnController.text.isNotEmpty &&
          selectJourneyTypeValue!.id == 3)
        'return_congestion_charges': congestionChargesReturnController.text,
      if (!isEditingReturnBooking &&
          waitingChargesReturnController.text.isNotEmpty &&
          selectJourneyTypeValue!.id == 3)
        'return_waiting_charges': waitingChargesReturnController.text,
      if (!isEditingReturnBooking &&
          extraDropChargesReturnController.text.isNotEmpty &&
          selectJourneyTypeValue!.id == 3)
        'return_extra_drop_charges': extraDropChargesReturnController.text,
      if (!isEditingReturnBooking &&
          meetGreetReturnController.text.isNotEmpty &&
          selectJourneyTypeValue!.id == 3)
        'return_meet_and_greet': meetGreetReturnController.text,
      // "total_charges": ,
      // "RETURN COMPANY PRICE": "????????????????????????????????????????????? taj missing",
      if (specialRequirementsController.text.isNotEmpty)
        'special_instructions': specialRequirementsController.text,
      if (!isEditingReturnBooking &&
          specialRequirementsReturnController.text.isNotEmpty)
        'return_special_instructions': specialRequirementsReturnController.text,
      if (extraFaresList.isNotEmpty) 'notes': jsonEncode(extraFaresList),
      if (selectDriverValue != null) 'driver_id': selectDriverValue!.id,

      if (slugController.text.isNotEmpty) 'fares': slugController.text,
      'eta': totalTimeDuration.value,
      'miles': totalDistance,

      if (selectSubsidiariesValue != null)
        'subsidiary_id': selectSubsidiariesValue!.id,
      'booking_status_id': quotationSwitch.value
          ? '16'
          : (id != null ? jobDetails!.bookingStatusId.toString() : '1'),
      'booking_type_id':
          multiVehicleTempList.isNotEmpty || multiReservationTemp.isNotEmpty
              ? '2'
              : '1',
      'booking_source': 'dashboard',
      'employee_id': Employee.selectedEmployee?.id,

      if (multiReservationTemp.isNotEmpty)
        "multi_reservation": jsonEncode(multiReservationTemp),
      if (multiVehicleTempList.isNotEmpty)
        "multi_vehicle": jsonEncode(multiVehicleTempList),

      /// todo waiting return
      if (!isEditingReturnBooking) ...{
        if (pickupTwoWayController.text.isNotEmpty)
          "return_pickup": pickupTwoWayController.text,
        if (dropOffTwoWayController.text.isNotEmpty)
          "return_dropoff": dropOffTwoWayController.text,
        if (pickUpLatTwoLat != null) "return_pickup_latitude": pickUpLatTwoLat,
        if (pickUpLngTwoLat != null) "return_pickup_longitude": pickUpLngTwoLat,
        if (dropOffLatTwoLat != null)
          "return_dropoff_latitude": dropOffLatTwoLat,
        if (dropOffLngTwoLat != null)
          "return_dropoff_longitude": dropOffLngTwoLat,
        'return_pickup_door_number': returnPickUpNoteController.text,
        'return_dropoff_door_number': returnDropUpNoteController.text,
        if (pickupTwoWayController.text.isNotEmpty)
          "return_pickup_date":
              "${pickUpDateReturn!.year}-${pickUpDateReturn!.month}-${pickUpDateReturn!.day}",
        if (dropOffTwoWayController.text.isNotEmpty)
          "return_pickup_time": pickUpTimeControllerReturn.text,
        if (pickupTwoWayController.text.isNotEmpty &&
            dashboardRNZoneValue != null)
          "return_pickup_plot": dashboardRNZoneValue!.id,
        if (pickupTwoWayController.text.isNotEmpty &&
            dashboardRN1ZoneValue != null)
          "return_dropoff_plot": dashboardRN1ZoneValue!.id,
        if (pickupTwoWayController.text.isNotEmpty)
          "return_lead_time": minControllerReturn.text,
        if (viaReturnPostList.isNotEmpty)
          'return_viapoints': jsonEncode(viaReturnPostList),
        if (selectDriverValueReturn != null)
          "return_driver_id": selectDriverValueReturn!.id,
        if (selectVehicleValueReturn != null)
          "return_vehicle_type_id": selectVehicleValueReturn!.id,
        if (pickupTwoWayController.text.isNotEmpty)
          "return_fare": returnFareValue,
        if (extraFaresReturnList.isNotEmpty)
          "return_notes": jsonEncode(extraFaresReturnList),
        if (selectAirportControllerReturn.text.isNotEmpty)
          "return_flight_number": selectAirportControllerReturn.text,
        if (arrivalReturnTimeController.text.isNotEmpty &&
            selectAirportControllerReturn.text.isNotEmpty)
          "return_arriving_from": arrivalReturnTimeController.text,
      },
      if (selectAirportController.text.isNotEmpty)
        "flight_number": selectAirportController.text,
      if (arrivalTimeController.text.isNotEmpty && selectAirportController.text.isNotEmpty)
        "arriving_from": arrivalTimeController.text,
      if (stripeCustomerId != null && stripeCustomerId.trim().isNotEmpty)
        "stripe_customer_id": stripeCustomerId.trim(),
      "total_charges": double.parse(fixedFare.value).toStringAsFixed(1)


      /// todo waiting return
    };
    print(markers);
    print("------------------------- ${formData}");
    var response = await Api().post(formData,  id == null ?
    "bookings/add" :
    "bookings/update/$id",
      auth: true,
      sendCompanyId: true, );
    // Null-checked: Api.post returns nothing on the "No Internet connection"
    // branch, so reading statusCode straight off it threw instead of failing
    // the save.
    if (response != null && response.statusCode == 200) {
      if (dashboardSessionKey != null && dashboardSessionKey!.isNotEmpty) {
        if (Get.isRegistered<CliController>()) {
          Get.find<CliController>().removeSession(dashboardSessionKey!);
        }
        dashboardSessionKey = null;
      }
      refreshPostAllFields();
      print(response.data);
      return true;
    }
    return false;
  }

  restrictedDriversListConfig() async {
    if (driversList.isNotEmpty) {
      restrictedDrivers.clear();
      for (var driverss in driversList) {
        restrictedDrivers.add({
          "id": driverss.id,
          "username": driverss.username,
          "name": driverss.name,
        });
      }
    }
    if (childSeatAlert.isNotEmpty) {
      childSeatList.clear();
      for (var ele in childSeatAlert) {
        childSeatList.add({
          "child": ele.sets,
          "age": ele.age,
        });
      }
    }
    if (controllerAlert.isNotEmpty) {
      extraFaresList.clear();
      extraFaresReturnList.clear();
      String currentTime = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
      String currentEmployee = Employee.selectedEmployee?.username ?? "";
      for (var index in controllerAlert) {
        if (index.title == "controller return note") {
          extraFaresReturnList.add({
            "note": index.note,
            "created_at": currentTime,
            "created_by": currentEmployee
          });
        } else {
          extraFaresList.add({
            "note": index.note,
            "created_at": currentTime,
            "created_by": currentEmployee
          });
        }
      }
    }

    if (selectedBookingAttributes.isNotEmpty) {
      bookingAttributesList.clear();
      for (var ele in selectedBookingAttributes) {
        bookingAttributesList.add({
          "id": ele.id,
          "attribute_name": ele.attributeName,
          "short_name": ele.shortName,
        });
      }
    } else {
      bookingAttributesList.clear();
    }

    if (multiReservationList.isNotEmpty) {
      for (var element in multiReservationList) {
        DateTime parsedDate = DateFormat('yyyy-M-d').parse(element.startDate!);

// 2. Format it into your desired output (yyyy-MM-dd)
        String tempDateStore = DateFormat('yyyy-MM-dd').format(parsedDate);

        print(tempDateStore); // Output: 2026-01-05
        multiReservationTemp.add({
          "exclude": element.exclude,
          "day": element.day,
          "pickup_date": tempDateStore,
          "pickup_time": element.returnTime,
          "return_pickup_time": element.endTime,
        });
      }
    }

    if (multiVehicleList.isNotEmpty) {
      for (var element in multiVehicleList) {
        multiVehicleTempList.add({
          "vehicle_type": element.id,
        });
      }
    }
    update();
  }

  postViaListConfig() async {
    viaPostList.clear();
    viaReturnPostList.clear();
    print(viaPoints);
    for (var action in viaPoints) {
      print(action.withReturnWay);
      if (action.withReturnWay == 'via') {
        viaPostList.add({
          "viapoint": action.address,
          "name": action.name,
          "mobile": action.mobile,
          "arrived": null,
          "passenger_on_board": null,
          "active": false,
          "latitude": action.lat,
          "longitude": action.lng
        });
      } else {
        viaReturnPostList.add({
          "viapoint": action.address,
          "name": action.name,
          "mobile": action.mobile,
          "arrived": null,
          "passenger_on_board": null,
          "active": false,
          "latitude": action.lat,
          "longitude": action.lng
        });
      }
    }
    update();
  }

  // captureFormState / clearFormTextFields / restoreFormState used to live
  // here. They existed only because the dashboard form and the edit screen
  // shared this one controller: the edit screen took a copy of the form on
  // the way in and put it back on the way out so the dashboard did not lose
  // what was typed into it. The edit screen now runs on a DashboardController
  // of its own ([formTag]), so there is nothing left to snapshot.

  refreshPostAllFields() async {
    final LocationController _controller =
    Get.isRegistered<LocationController>()
        ? Get.find<LocationController>()
        : Get.put(LocationController());
    pickupController.clear();
    tempStoreMils = null;
    pickUpNoteController.clear();
    returnPickUpNoteController.clear();
    returnDropUpNoteController.clear();
    dropOffController.clear();
    dropUpNoteController.clear();
    nameController.clear();
    emailController.clear();
    mobileController.clear();
    selectAirportController.clear();
    arrivalTimeController.clear();
    arrivalReturnTimeController.clear();
    pickupTwoWayController.clear();
    dropOffTwoWayController.clear();
    telController.clear();
    minController.clear();
    minControllerReturn.clear();
    passController.text = "1";
    luggController.clear();
    sluggController.clear();
    selectEscortValue = null;
    parkingChargesController.clear();
    congestionChargesController.clear();
    meetGreetController.clear();
    waitingChargesController.clear();
    extraDropChargesController.clear();
    creditCardChargesController.clear();
    companyPriceController.clear();
    returnCompanyPriceController.clear();
    parkingChargesReturnController.clear();
    congestionChargesReturnController.clear();
    waitingChargesReturnController.clear();
    extraDropChargesReturnController.clear();
    meetGreetReturnController.clear();
    specialRequirementsController.clear();
    specialRequirementsReturnController.clear();
    controllerNoteController.clear();
    controllerNoteReturnController.clear();
    slugController.clear();
    slugControllerReturn.clear();
    // Back to "now" rather than empty — the field is pre-filled for a new
    // booking, and the controller can outlive the booking it was created for
    // (a loaded job overwrites this via dashBoardDataBinding).
    pickUpTimeController.text = nowHHmm;
    pickUpTimeControllerReturn.text = nowHHmm;
    pickUpDate = DateTime.now();
    pickUpDateReturn = DateTime.now();
    // Nothing is user-picked on a fresh form, so every date/time field tracks
    // "now" again until the operator opens one.
    pickUpDatePicked = false;
    pickUpTimePicked = false;
    pickUpDateReturnPicked = false;
    pickUpTimeReturnPicked = false;
    arrivalTimePicked = false;
    arrivalReturnTimePicked = false;
    viaPostList.clear();
    viaReturnPostList.clear();
    selectedBookingAttributes.clear();
    bookingAttributesList.clear();
    restrictedDrivers.clear();
    childSeatList.clear();
    extraFaresList.clear();
    extraFaresReturnList.clear();
    driversList.clear();
    childSeatAlert.clear();
    controllerAlert.clear();
    multiReservationTemp.clear();
    multiVehicleList.clear();
    multiVehicleTempList.clear();
    viaPoints.clear();
    dashboardZoneValue = null;
    dashboardDZoneValue = null;
    dashboardRNZoneValue = null;
    dashboardRN1ZoneValue = null;
    _controller.zoneValue = null;
    _controller.zoneDValue = null;
    selectAccountValue = null;
    selectDepartmentData = null;
    selectOrderValue = null;
    bookedByController.clear();
    selectDriverValueReturn = null;
    switchController.value = false;
    dropDownShow.value = false;
    quotationSwitch.value = false;
    smsCheckbox.value = true;
    emailCheckbox.value = false;
    markers.clear();
    polylines.clear();
    polylinePointsCoordinate.clear();
    polyLineMarkerInfo.clear();
    polylinePoints.clear();
    // Back to the current time rather than blank, like TIME / R/TIME above.
    multiReservationToTimeController.text = nowHHmm;
    returnMultiReservationToTimeController.text = nowHHmm;
    multiReservationDaysList.clear();
    multiReservationList.clear();
    viaTextEditingController.clear();
    totalDistance.value = "0";
    totalTimeDuration.value = "0";
    fixedFare.value = "0";
    returnFareValue = "0";
    _appliedCreditCardCharge = 0.0;
    _lastAutoCreditCardText = null;

    // ---- FL (Flight) row hide ----
    isAirportResponse.value = false;

    // ---- Journey type reset to O/W & return section hidden ----
    jourValue = 'O/W';
    returnTrip.value = false;
    selectJourneyTypeValue = dashboardAllData!.journeyTypes![0];

    // ---- Dropdown labels reset back to placeholder text ----
    selectedJourneyType = 'O/W';
    selectedVehicleType = 'SELECT VEHICLE';
    selectedAccountType = 'SELECT ACCOUNT';
    selectedPaymentMethod = 'SELECT PAYMENT';
    selectedDriver = 'SELECT DRIVER';

    selectSubsidiariesValue = dashboardAllData!.subsidiaries![0];
    selectPaymentTypeValue = dashboardAllData!.paymentTypes![0];
    selectVehicleValue = dashboardAllData!.vehicleTypes![0];
    selectVehicleValueReturn = dashboardAllData!.vehicleTypes![0];
    selectDriverValue = null;
    jobDetails = null;
    isPickBooking = false;
    isEditingReturnBooking = false;
    cliJobHit = false;
    dashboardDataLoader(false);
    update();
  }

  /// Clear button k liye alag call — same reset use hoga
  clearAllFields() {
    refreshPostAllFields();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo data binding for update
  BookingObjectData? jobDetails;
  JobsDetailsJobs? jobDataaa;

  dashBoardDataBinding({
    BookingObjectData? jobData,
    id,
    bool hitAddBooking = false,
    bool cliHit = false,
    bool pickBooking = false,
    String? swappedPickup,
    String? swappedDropoff,
  }) async {
    // Wait for the response first. Nothing on the controller (flags, form
    // fields, markers, job data) is touched until a valid booking has arrived,
    // so a slow, failed or empty response leaves the current form untouched.
    dynamic response;
    try {
      response = await Api().get("bookings/getbyid/$id");
    } catch (e) {
      debugPrint('dashBoardDataBinding: request failed: $e');
      return;
    }

    if (response != null && response.statusCode == 200) {
      final JobsDetailsJobs parsedJob = JobsDetailsJobs.fromJson(response.data);

      if (parsedJob.booking.isEmpty) {
        BotToast.showText(text: "BOOKING NOT FOUND");
        return;
      }

      // Response is good — only now start assigning data.
      this.isPickBooking = pickBooking;
      DateTime now = DateTime.now();
      String currentDateStr = DateFormat('yyyy-MM-dd').format(now);
      String currentTimeStr = DateFormat('HH:mm').format(now);

      // Ensure the booking requested by [id] is at index 0, and detect whether
      // it is the return leg of a paired R/N booking (created after the
      // outbound leg, so its numeric id is higher).
      BookingObjectData primaryBooking = parsedJob.booking[0];
      if (id != null) {
        final matched = parsedJob.booking.firstWhereOrNull(
          (b) => b.id?.toString() == id.toString(),
        );
        if (matched != null) {
          primaryBooking = matched;
        }
      }
      if (parsedJob.booking.length > 1 && primaryBooking != parsedJob.booking[0]) {
        parsedJob.booking.remove(primaryBooking);
        parsedJob.booking.insert(0, primaryBooking);
      }

      final BookingObjectData? otherBooking = parsedJob.booking.length > 1
          ? parsedJob.booking.firstWhereOrNull(
              (b) => b.id?.toString() != primaryBooking.id?.toString(),
            )
          : null;

      bool editingReturnLeg = false;
      if (!pickBooking && otherBooking != null) {
        final primaryId = int.tryParse(primaryBooking.id ?? '');
        final otherId = int.tryParse(otherBooking.id ?? '');
        if (primaryId != null && otherId != null) {
          editingReturnLeg = primaryId > otherId;
        }
      }
      isEditingReturnBooking = editingReturnLeg;

      if (isEditingReturnBooking || pickBooking) {
        _clearReturnLegState(nowHHmm);
      }

      jobDataaa = parsedJob;
      controllerAlert.clear();

      jobDetails = jobDataaa!.booking[0];
      polyLineMarkerInfo.clear();
      viaPoints.clear();
      // Cleared with viaPoints, not separately: the two lists are read by
      // index against each other below and in the via dialog, so leaving the
      // controllers behind pairs the new points with the old booking's names.
      viaTextEditingController.clear();
      polylinePoints.clear();

      // 1. SWAPPED ADDRESS OVERRIDE
      if (cliHit && swappedPickup != null && swappedDropoff != null) {
        pickupController.text = swappedPickup.toUpperCase();
        dropOffController.text = swappedDropoff.toUpperCase();
      } else {
        pickupController.text = jobDataaa!.booking[0].pickup.toString().toUpperCase();
        dropOffController.text = jobDataaa!.booking[0].dropoff.toString().toUpperCase();
      }

      //  COORDINATES & MAP POINTS HANDLE
      double pLat = double.parse(jobDataaa!.booking[0].pickupLatitude!);
      double pLng = double.parse(jobDataaa!.booking[0].pickupLongitude!);
      double dLat = double.parse(jobDataaa!.booking[0].dropoffLatitude!);
      double dLng = double.parse(jobDataaa!.booking[0].dropoffLongitude!);

      // Agar swap hua ho toh polyline markers/points swap kar ke add karein
      if (cliHit && swappedPickup != null) {
        polylinePoints.add(LatLng(dLat, dLng));
        polylinePoints.add(LatLng(pLat, pLng));

        polyLineMarkerInfo.add(ViaPoint(
          lat: dLat,
          lng: dLng,
          markerType: "PICKUP LOCATION",
          address: '',
        ));
        polyLineMarkerInfo.add(ViaPoint(
          lat: pLat,
          lng: pLng,
          markerType: "DROP LOCATION",
          address: '',
        ));
      } else {
        polylinePoints.add(LatLng(pLat, pLng));
        polylinePoints.add(LatLng(dLat, dLng));

        polyLineMarkerInfo.add(ViaPoint(
          lat: pLat,
          lng: pLng,
          markerType: "PICKUP LOCATION",
          address: '',
        ));
        polyLineMarkerInfo.add(ViaPoint(
          lat: dLat,
          lng: dLng,
          markerType: "DROP LOCATION",
          address: '',
        ));
      }

      for (var item in jobDataaa!.booking[0].viapoints!) {
        final p = LatLng(
          double.parse(item.latitude.toString()),
          double.parse(item.longitude.toString()),
        );
        polylinePoints.add(LatLng(p.latitude, p.longitude));

        viaPoints.add(ViaPoint(
          withReturnWay: 'via',
          address: item.viapoint!,
          lat: p.latitude,
          lng: p.longitude,
        ));
        viaTextEditingController.add(ViaTextEditingControllerClass(
          TextEditingController(text: item.name ?? ""),
          TextEditingController(text: item.mobile ?? ""),
        ));
      }

      fetchRouteFromOSRM();

      nameController.text = jobDataaa!.booking[0].name!.toUpperCase();
      emailController.text = jobDataaa!.booking[0].email!;
      mobileController.text = jobDataaa!.booking[0].mobile!;
      if (jobDataaa!.booking[0].telephone != null) {
        telController.text = jobDataaa!.booking[0].telephone!;
      }
      totalTimeDuration.value = jobDataaa!.booking[0].eta.toString().toUpperCase();

      if (cliHit == true || pickBooking == true) {
        pickUpTimeController.text = DateFormat('HH:mm').format(DateTime.now());
      } else {
        pickUpTimeController.text = jobDataaa!.booking[0].pickupTime!;
      }

      pickUpTimePicked = true;

      if (jobDataaa!.booking[0].pickupDate != null) {
        if (cliHit == true || pickBooking == true) {
          pickUpDate = DateTime.now();
          pickUpDatePicked = true;
        } else {
          pickUpDate = jobDataaa!.booking[0].pickupDate;
          pickUpDatePicked = true;
        }
      }

      if(jobDataaa!.booking[0].flightNumber != null && jobDataaa!.booking[0].flightNumber != ""){
        isAirportResponse.value = true;
        selectAirportController.text = jobDataaa!.booking[0].flightNumber.toString();
      }
      if(jobDataaa!.booking[0].arrivingFrom != null && jobDataaa!.booking[0].arrivingFrom != ""){
        isAirportResponse.value = true;
        arrivalTimeController.text = jobDataaa!.booking[0].arrivingFrom.toString();
      }

      minController.text = jobDataaa!.booking[0].leadTime ?? "";

      if (jobDataaa!.booking[0].passengers != null) {
        passController.text = jobDataaa!.booking[0].passengers.toString();
      }
      if (jobDataaa!.booking[0].luggages != null) {
        luggController.text = jobDataaa!.booking[0].luggages.toString();
      }
      if (jobDataaa!.booking[0].handLuggages != null) {
        sluggController.text = jobDataaa!.booking[0].handLuggages.toString();
      }
      if (jobDataaa!.booking[0].parkingCharges != null) {
        parkingChargesController.text = jobDataaa!.booking[0].parkingCharges.toString();
      }
      if (jobDataaa!.booking[0].congestionCharges != null) {
        congestionChargesController.text = jobDataaa!.booking[0].congestionCharges.toString();
      }
      if (jobDataaa!.booking[0].meetAndGreet != null) {
        meetGreetController.text = jobDataaa!.booking[0].meetAndGreet.toString();
      }
      if (jobDataaa!.booking[0].waitingCharges != null) {
        waitingChargesController.text = jobDataaa!.booking[0].waitingCharges.toString();
      }
      if (jobDataaa!.booking[0].extraDropCharges != null) {
        extraDropChargesController.text = jobDataaa!.booking[0].extraDropCharges.toString();
      }
      if (jobDataaa!.booking[0].creditCardCharges != null) {
        creditCardChargesController.text = jobDataaa!.booking[0].creditCardCharges.toString();
      }
      _appliedCreditCardCharge = 0.0;
      _lastAutoCreditCardText = null;
      if (jobDataaa!.booking[0].companyPrice != null) {
        companyPriceController.text = jobDataaa!.booking[0].companyPrice.toString();
      }
      if (!isEditingReturnBooking) {
        if (jobDataaa!.booking[0].returnParkingCharges != null) {
          parkingChargesReturnController.text = jobDataaa!.booking[0].returnParkingCharges.toString();
        }
        if (jobDataaa!.booking[0].returnCongestionCharges != null) {
          congestionChargesReturnController.text = jobDataaa!.booking[0].returnCongestionCharges.toString();
        }
        if (jobDataaa!.booking[0].returnWaitingCharges != null) {
          waitingChargesReturnController.text = jobDataaa!.booking[0].returnWaitingCharges.toString();
        }
        if (jobDataaa!.booking[0].returnExtraDropCharges != null) {
          extraDropChargesReturnController.text = jobDataaa!.booking[0].returnExtraDropCharges.toString();
        }
        if (jobDataaa!.booking[0].returnMeetAndGreet != null) {
          meetGreetReturnController.text = jobDataaa!.booking[0].returnMeetAndGreet.toString();
        }
        if (jobDataaa!.booking[0].returnCompanyPrice != null) {
          returnCompanyPriceController.text = jobDataaa!.booking[0].returnCompanyPrice.toString();
        }
      }
      if (jobDataaa!.booking[0].specialInstructions != null) {
        specialRequirementsController.text =
            jobDataaa!.booking[0].specialInstructions.toString();
      }
      if (!isEditingReturnBooking &&
          jobDataaa!.booking[0].returnSpecialInstructions != null) {
        specialRequirementsReturnController.text =
            jobDataaa!.booking[0].returnSpecialInstructions.toString();
      }
      jobDataaa!.booking[0].notes?.forEach((action) {
        controllerAlert.add(NoteClass(
            note: action.note,
            title: 'controller note'
        ));
      });
      if (!isEditingReturnBooking) {
        jobDataaa!.booking[0].returnNotes?.forEach((action) {
          controllerAlert.add(NoteClass(
              note: action.note,
              title: 'controller return note'
          ));
        });
      }
      slugController.text = jobDataaa!.booking[0].fares.toString();

      if (jobDataaa!.booking[0].pickupDoorNumber != null) {

        pickUpNoteController.text = jobDataaa!.booking[0].pickupDoorNumber.toString();
      }
      if (jobDataaa!.booking[0].dropoffDoorNumber != null) {
        dropUpNoteController.text = jobDataaa!.booking[0].dropoffDoorNumber.toString();
      }
      quotationSwitch.value = jobDataaa!.booking[0].quotation ?? false;

      if (jobDataaa!.booking[0].childSeat!.isNotEmpty) {
        for (var action in jobDataaa!.booking[0].childSeat!) {
          childSeatAlert.add(ChildSeatClass(
            sets: action.child,
            age: action.age, 
          ));
        }
      }

      if (jobDataaa!.booking[0].restrictedDrivers?.isNotEmpty ?? false) {
        final restrictedIds =
        jobDataaa!.booking[0].restrictedDrivers!.map((e) => e.id.toString()).toSet();
        if(allDriverData != null && allDriverData!.drivers!.isNotEmpty){
          driversList.addAll(allDriverData!.drivers!
              .where((driver) => restrictedIds.contains(driver.id.toString())));
        }else{
          driversList.clear();
        }
      }

      if (jobDataaa!.booking[0].subsidiaryId != null) {
        selectSubsidiariesValue =
            dashboardAllData?.subsidiaries?.firstWhereOrNull(
                  (subsidiary) => subsidiary.id == jobDataaa!.booking[0].subsidiaryId,
            );
      }

      await getAccountData(subsidiariesId: selectSubsidiariesValue!.id ?? 1);
      selectAccountValue = dashboardAccountData?.accounts?.firstWhereOrNull(
            (account) => account.id == jobDataaa!.booking[0].accountId,
      );

      if (jobDataaa!.booking[0].bookedBy != null) {
        bookedByController.text = jobDataaa!.booking[0].bookedBy.toString();
      }
      if (jobDataaa!.booking[0].orderNumber != null) {
        final orderNum = jobDataaa!.booking[0].orderNumber.toString();
        if (selectAccountValue?.orderNumbers != null) {
          selectOrderValue = selectAccountValue!.orderNumbers!.firstWhereOrNull((ord) {
            if (ord is Map) {
              return ord['order_number']?.toString() == orderNum;
            } else {
              return ord.toString() == orderNum;
            }
          }) ?? orderNum;
        } else {
          selectOrderValue = orderNum;
        }
      }

      selectDepartmentData = dashboardAccountData?.accounts
          ?.expand((account) => account.departments ?? [])
          .firstWhere(
            (dept) => dept.id.toString() == jobDataaa!.booking[0].department.toString(),
        orElse: () => null,
      );

      if (jobDataaa!.booking[0].paymentTypeId != null) {
        selectPaymentTypeValue =
            dashboardAllData?.paymentTypes?.firstWhereOrNull(
                  (payment) => payment.id == jobDataaa!.booking[0].paymentTypeId,
            );
      }

      // dashboardAllData!.journeyTypes
      // selectJourneyTypeValue
      // // journey_type_id

      if (jobDataaa!.booking[0].journeyTypeId != null) {
        selectJourneyTypeValue =
            dashboardAllData?.journeyTypes?.firstWhereOrNull(
                  (journey) => journey.id == jobDataaa!.booking[0].journeyTypeId,
            );
      }

      if (jobDataaa!.booking[0].vehicleTypeId != null) {
        selectVehicleValue = dashboardAllData?.vehicleTypes?.firstWhereOrNull(
              (vehicle) => vehicle.id == jobDataaa!.booking[0].vehicleTypeId,
        );
      }

      if (escortList.isEmpty) {
        await fetchEscortList();
      }
      if (jobDataaa!.booking[0].escortId != null) {
        selectEscortValue = escortList.firstWhereOrNull(
          (escort) => escort.id.toString() == jobDataaa!.booking[0].escortId.toString(),
        );
      } else {
        selectEscortValue = null;
      }

      if (pickBooking == true ) {
        selectDriverValue = null;
      }else if (jobDataaa!.booking[0].driverId != null) {
        selectDriverValue = dashboardAllData?.drivers?.firstWhereOrNull(
              (vehicle) => vehicle.id == jobDataaa!.booking[0].driverId,
        );
      }

      final LocationController _controller = Get.isRegistered<LocationController>()
          ? Get.find<LocationController>()
          : Get.put(LocationController());

      final zones = _controller.locationtypezoneModel?.zonesList;

      if (zones != null) {
        _controller.updateLocationValue.value == true;

        if (jobDataaa!.booking[0].pickupPlot != null) {
          dashboardZoneValue =
              zones.firstWhereOrNull((z) => z.id == jobDataaa!.booking[0].pickupPlot);

          _controller.zoneValue =
              zones.firstWhereOrNull((z) => z.id == jobDataaa!.booking[0].pickupPlot);
        }

        if (jobDataaa!.booking[0].dropoffPlot != null) {

          dashboardDZoneValue =
              zones.firstWhereOrNull((z) => z.id == jobDataaa!.booking[0].dropoffPlot);

          _controller.zoneDValue =
              zones.firstWhereOrNull((z) => z.id == jobDataaa!.booking[0].dropoffPlot);
        }

        _controller.updateLocationValue.value == false;
      }
            // ── JOURNEY TYPE & FARE HANDLING ──
      if ((jobDataaa!.booking.length > 1) &&
          !pickBooking &&
          !isEditingReturnBooking &&
          jobDataaa != null) {
        jourValue = 'R/N';
        selectJourneyTypeValue =
            dashboardAllData?.journeyTypes?.firstWhereOrNull(
                  (journey) => journey.id == jobDataaa!.booking[0].journeyTypeId,
            );
        fixedFare.value = (double.parse(jobDataaa!.booking[1].fares!)+ double.parse(jobDataaa!.booking[0].fares!)).toString();

        if(jobDataaa!.booking[1].flightNumber != null && jobDataaa!.booking[1].flightNumber !=""){
          isAirportResponse.value = true;
          selectAirportControllerReturn.text = jobDataaa!.booking[1].flightNumber.toString();
        }
        if(jobDataaa!.booking[1].arrivingFrom != null && jobDataaa!.booking[1].arrivingFrom !=""){
          isAirportResponse.value = true;
          arrivalReturnTimeController.text = jobDataaa!.booking[1].arrivingFrom.toString();
        }
        withReturnDataBinding(jobDataaa!.booking[1]);
      }else{
        if(pickBooking == true){
          selectJourneyTypeValue = dashboardAllData?.journeyTypes?.firstWhereOrNull(
                (journey) => journey.id == 1,);
        }else{  selectJourneyTypeValue =
            dashboardAllData?.journeyTypes?.firstWhereOrNull(
                  (journey) => journey.id == jobDataaa!.booking[0].journeyTypeId);
        }
        if (isEditingReturnBooking) {
          jourValue = "O/W";
        } else if(selectJourneyTypeValue?.id == 1){
          jourValue = "O/W";

        }else if (selectJourneyTypeValue?.id == 2){
          jourValue = "W/R";
        }
        fixedFare.value = jobDataaa!.booking[0].fares.toString();

        getFaresCalculation();
      }

      if (pickBooking) {
        // Agar controller me booking ID store ki jaa rahi ho to usko null kar dein
        // Example: selectedBookingId = null;

        // Pick booking k waqt ensure karein driver reset ho
        selectDriverValue = null;
      }

      if (hitAddBooking == true) {
        dashBoardApiValidation();
      } else {
        update();
      }
    }
  }

  /// Clears return-leg inputs and selections when binding a single-leg or
  /// return-only booking so stale return values cannot leak into updates.
  void _clearReturnLegState(String defaultTime) {
    pickupTwoWayController.clear();
    dropOffTwoWayController.clear();
    returnPickUpNoteController.clear();
    returnDropUpNoteController.clear();
    pickUpTimeControllerReturn.text = defaultTime;
    pickUpDateReturn = DateTime.now();
    pickUpDateReturnPicked = false;
    pickUpTimeReturnPicked = false;
    arrivalReturnTimePicked = false;
    minControllerReturn.clear();
    slugControllerReturn.clear();
    returnCompanyPriceController.clear();
    parkingChargesReturnController.clear();
    congestionChargesReturnController.clear();
    waitingChargesReturnController.clear();
    extraDropChargesReturnController.clear();
    meetGreetReturnController.clear();
    specialRequirementsReturnController.clear();
    controllerNoteReturnController.clear();
    selectAirportControllerReturn.clear();
    arrivalReturnTimeController.clear();
    isAirportResponseReturn.value = false;
    selectDriverValueReturn = null;
    dashboardRNZoneValue = null;
    dashboardRN1ZoneValue = null;
    extraFaresReturnList.clear();
    viaReturnPostList.clear();
    returnFareValue = "0";
  }

  withReturnDataBinding(BookingObjectData bookingData){
    pickupTwoWayController.text = bookingData.pickup.toString().toUpperCase();
    dropOffTwoWayController.text = bookingData.dropoff.toString().toUpperCase();

    polylinePoints.add(
      LatLng(double.parse(bookingData.pickupLatitude!),
          double.parse(bookingData.pickupLongitude!)),
    );
    polylinePoints.add(
      LatLng(double.parse(bookingData.dropoffLatitude!),
          double.parse(bookingData.dropoffLongitude!)),
    );
    polyLineMarkerInfo.add(ViaPoint(
      lat: double.parse(bookingData.pickupLatitude!),
      lng: double.parse(bookingData.pickupLongitude!),
      markerType: "PICKUP TWO WAY LOCATION",
      address: '',
    ));
    polyLineMarkerInfo.add(ViaPoint(
      lat: double.parse(bookingData.dropoffLatitude!),
      lng: double.parse(bookingData.dropoffLongitude!),
      markerType: "DROP TWO WAY LOCATION",
      address: '',
    ));


    for (var action in bookingData.viapoints!) {

      final p = LatLng(double.parse(action.latitude.toString()),
          double.parse(action.longitude.toString()));
      polylinePoints.add(LatLng(p.latitude, p.longitude));

      viaPoints.add(ViaPoint(
        withReturnWay: 'via with return',
        // name: currentTypeName,
        address: action.viapoint!,
        lat: action.latitude!,
        lng: action.longitude!,
      ));
      viaTextEditingController.add(ViaTextEditingControllerClass(
          TextEditingController(text: action.name ?? ""),
          TextEditingController(text: action.mobile ?? "")));
    }

    fetchRouteFromOSRM();

    returnFareValue = bookingData.fares.toString();
    minControllerReturn.text = bookingData.leadTime ?? "";
    slugControllerReturn.text = bookingData.fares.toString();

    if (bookingData.pickupDate != null) {
      pickUpDateReturn = bookingData.pickupDate;
      pickUpDatePicked = true;
    }
    if (bookingData.pickupTime != null) {
      pickUpTimeControllerReturn.text = bookingData.pickupTime!;
    }
    if (bookingData.parkingCharges != null) {
      parkingChargesReturnController.text = bookingData.parkingCharges.toString();
    }
    if (bookingData.congestionCharges != null) {
      congestionChargesReturnController.text = bookingData.congestionCharges.toString();
    }
    if (bookingData.waitingCharges != null) {
      waitingChargesReturnController.text = bookingData.waitingCharges.toString();
    }
    if (bookingData.extraDropCharges != null) {
      extraDropChargesReturnController.text = bookingData.extraDropCharges.toString();
    }
    if (bookingData.meetAndGreet != null) {
      meetGreetReturnController.text = bookingData.meetAndGreet.toString();
    }
    if (bookingData.companyPrice != null) {
      returnCompanyPriceController.text = bookingData.companyPrice.toString();
    }
    if (bookingData.returnParkingCharges != null) {
      parkingChargesReturnController.text = bookingData.returnParkingCharges.toString();
    }
    if (bookingData.returnCongestionCharges != null) {
      congestionChargesReturnController.text = bookingData.returnCongestionCharges.toString();
    }
    if (bookingData.returnWaitingCharges != null) {
      waitingChargesReturnController.text = bookingData.returnWaitingCharges.toString();
    }
    if (bookingData.returnExtraDropCharges != null) {
      extraDropChargesReturnController.text = bookingData.returnExtraDropCharges.toString();
    }
    if (bookingData.returnMeetAndGreet != null) {
      meetGreetReturnController.text = bookingData.returnMeetAndGreet.toString();
    }
    if (bookingData.returnCompanyPrice != null) {
      returnCompanyPriceController.text = bookingData.returnCompanyPrice.toString();
    }
    if (bookingData.specialInstructions != null) {
      specialRequirementsReturnController.text = bookingData.specialInstructions.toString();
    }
    if (bookingData.returnSpecialInstructions != null) {
      specialRequirementsReturnController.text = bookingData.returnSpecialInstructions.toString();
    }
    bookingData.notes?.forEach((action){
      controllerAlert.add(NoteClass(
          note: action.note,
          title: 'controller return note'
      ));
    });
    bookingData.returnNotes?.forEach((action){
      controllerAlert.add(NoteClass(
          note: action.note,
          title: 'controller return note'
      ));
    });
    // 1. Using firstWhereOrNull (Cleanest & Safest)
    if (bookingData.driverId != null) {
      selectDriverValueReturn = dashboardAllData?.drivers?.firstWhereOrNull(
            (vehicle) => vehicle.id == bookingData.driverId,
      );
    }

    final LocationController _controller =
    Get.isRegistered<LocationController>()
        ? Get.find<LocationController>()
        : Get.put(LocationController());

    final zones = _controller.locationtypezoneModel?.zonesList;



    if (zones != null) {
      _controller.updateLocationValue.value == true;
      // Find pickup zone
      if (bookingData.pickupPlot != null) {
        dashboardRNZoneValue =
            zones.firstWhereOrNull((z) => z.id == bookingData.pickupPlot);
        _controller.zoneValue =
            zones.firstWhereOrNull((z) => z.id == bookingData.pickupPlot);
      }

      // Find dropoff zone
      if (bookingData.dropoffPlot != null) {
        dashboardRN1ZoneValue =
            zones.firstWhereOrNull((z) => z.id == bookingData.dropoffPlot);
        _controller.zoneDValue =
            zones.firstWhereOrNull((z) => z.id == bookingData.dropoffPlot);
      }
      _controller.updateLocationValue.value == false;
    }

    if (bookingData.pickupDoorNumber != null) {
      returnPickUpNoteController.text = bookingData.pickupDoorNumber.toString();
    }

    if (bookingData.dropoffDoorNumber != null) {
      returnDropUpNoteController.text = bookingData.dropoffDoorNumber.toString();
    }

    if (bookingData.vehicleTypeId != null) {
      selectVehicleValueReturn = dashboardAllData?.vehicleTypes?.firstWhereOrNull(
            (vehicle) => vehicle.id == bookingData.vehicleTypeId,
      );
    }

    if(bookingData.flightNumber != null){
      isAirportResponseReturn.value = true;
      selectAirportControllerReturn.text = bookingData.flightNumber.toString();
    }
    if(bookingData.arrivingFrom != null){
      isAirportResponseReturn.value = true;
      arrivalReturnTimeController.text = bookingData.arrivingFrom.toString();
    }
    getFaresCalculation();
  }

  bool cliJobHit = false;


  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo data binding for update

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo cli data binding without api hit
  cliDataBinding({
    String? pickup,
    String? dropoff,
    String? pickupLatitude,
    String? pickupLongitude,
    String? dropoffLatitude,
    String? dropoffLongitude,
    email,
    name,
    mobile,
    phoneNumber,

  }) async {
    polyLineMarkerInfo.clear();
    viaPoints.clear();
    polylinePoints.clear();
    pickupController.text = pickup.toString().toUpperCase();
    dropOffController.text = dropoff.toString().toUpperCase();

    polylinePoints.add(
      LatLng(double.parse(pickupLatitude!), double.parse(pickupLongitude!)),
    );
    polylinePoints.add(
      LatLng(double.parse(dropoffLatitude!), double.parse(dropoffLongitude!)),
    );
    polyLineMarkerInfo.add(ViaPoint(
      lat: double.parse(pickupLatitude),
      lng: double.parse(pickupLongitude),
      markerType: "PICKUP LOCATION",
      address: '',
    ));
    polyLineMarkerInfo.add(ViaPoint(
      lat: double.parse(dropoffLatitude),
      lng: double.parse(dropoffLongitude),
      markerType: "DROP LOCATION",
      address: '',
    ));

    nameController.text = name.toUpperCase();
    emailController.text = email;
    mobileController.text = mobile;
    telController.text = phoneNumber ?? "";

    Get.back();
    fetchRouteFromOSRM();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo cli data binding without api hit

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo post dashboard api

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo create booking functionality

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final mobileController = TextEditingController();
  final telController = TextEditingController();
  final minController = TextEditingController();
  final minControllerReturn = TextEditingController();
  final slugController = TextEditingController(text: "0.0");
  final slugControllerReturn = TextEditingController(text: "0.0");
  final accountNoController = TextEditingController();

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo create booking functionality

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo passenger function

  RxBool isPassengerError = false.obs;

// 1. Text field typing/onChanged check + Popup
//   bool validatePassengerLimit(String value) {
//     if (value.isEmpty || selectVehicleValue == null) {
//       isPassengerError.value = false;
//       return true;
//     }
//
//     int enteredCount = int.tryParse(value) ?? 0;
//     int maxLimit = selectVehicleValue?.passengers ?? 0;
//
//     if (enteredCount > maxLimit) {
//       isPassengerError.value = true;
//
//       Get.defaultDialog(
//         title: "Limit Exceeded",
//         middleText: "Maximum passenger limit exceeded.",
//         textConfirm: "OK",
//         confirmTextColor: Colors.white,
//         buttonColor: DynamicColors.primaryClr,
//         onConfirm: () => Get.back(),
//       );
//       return false;
//     } else {
//       isPassengerError.value = false;
//       return true;
//     }
//   }

  bool validatePassengerLimit(String value) {
    // Agar input empty hai to filhal error clear karein taake typing disrupt na ho
    if (value.isEmpty) {
      isPassengerError.value = false;
      return true;
    }

    int enteredCount = int.tryParse(value) ?? 0;

    // Vehicle select na hui ho to 0, aksar API se max limit milti hai
    int maxLimit = selectVehicleValue?.passengers ?? 0;

    // Check 1: Minimum 1 passenger check (0 enter karne par)
    if (enteredCount < 1) {
      isPassengerError.value = true;
      return false;
    }

    // Check 2: Maximum Limit Validation (API Vehicle Limit)
    if (maxLimit > 0 && enteredCount > maxLimit) {
      isPassengerError.value = true;

      // Value ko exceed hone par automatically Max Limit par clamp kar dein
      passController.text = maxLimit.toString();
      passController.selection = TextSelection.fromPosition(
        TextPosition(offset: passController.text.length),
      );

      // Dialog Popup
      Get.defaultDialog(
        title: "Limit Exceeded",
        middleText: "Maximum limit for selected vehicle is $maxLimit passengers.",
        textConfirm: "OK",
        confirmTextColor: Colors.white,
        buttonColor: DynamicColors.primaryClr,
        onConfirm: () {
          Get.back();
        },
      );
      return false;
    } else {
      isPassengerError.value = false;
      return true;
    }
  }


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo passenger function

  /// Closes every socket and stops every poll this controller owns.
  ///
  /// Logout calls this, not just [onClose]: the dashboard controller is put
  /// with `Get.put` and survives `Get.offAllNamed(loginScreen)`, so logging
  /// out does not tear it down. Its three sockets and its 5-second pollers
  /// otherwise kept hitting the backend with a token that had just been
  /// erased — which is the "socket still hitting after logout" symptom.
  ///
  /// Safe to call more than once: a closed sink ignores a second close, a
  /// cancelled timer ignores a second cancel, and the socket list is emptied
  /// as it goes. Reconnecting afterwards is just the usual connectToCli /
  /// connectToDriverLogin / connectToBusyDriver on the next login.
  Future<void> disposeSockets() async {
    _resyncTimer?.cancel();
    _resyncTimer = null;

    // Set before the first close: onDone can fire synchronously from
    // sink.close(), and the reconnect in connectToDriverLogin reads these.
    _socketsDisposed = true;
    _socketGeneration++;
    _cliRetry?.cancel();
    _cliRetry = null;
    _cliReconnectAttempts = 0;
    _cliConnectedAt = null;
    _driverLoginRetry?.cancel();
    _driverLoginRetry = null;
    _busyDriverRetry?.cancel();
    _busyDriverRetry = null;

    for (final socket in _openSockets) {
      // Started, not awaited - see _closeQuietly. Awaiting a socket that never
      // connected is what left logout parked instead of navigating.
      _closeQuietly(socket.sink);
    }
    _openSockets.clear();
    _channel = null;
    _cliChannel = null;
    _driverLoginChannel = null;
    _busyDriverChannel = null;
    _cliConnectedUrl = null;
    _driverLoginConnectedUrl = null;
    _busyDriverConnectedUrl = null;
    isConnected = false;

    // The periodic pollers. _timer is the one that matters most: it is
    // re-armed from getDashboardTableData's own 200 branch, so it refetches
    // the booking table every 5s forever unless it is cancelled here.
    _timer?.cancel();
    _timer = null;
    _bookingCountTimer?.cancel();
    _bookingCountTimer = null;
    timer?.cancel();
    timer = null;
    dashboardTimer?.cancel();
    dashboardTimer = null;

    // Debounces are one-shot, but one already in flight would still fire its
    // request a moment after the token was cleared.
    _debounce?.cancel();
    _tableDashboardBebounce?.cancel();
    _phoneNumberBebounce?.cancel();
    _newCustomDebounce?.cancel();
  }

  @override
  void onClose() {
    // suggestionFocusNode.dispose();
    // keyboardFocusNode.dispose();
    // Not awaited: onClose is synchronous and the close only has to be
    // started, not finished, before the controller goes away.
    disposeSockets();
    pickupFocusNode.dispose();
    dropoffFocusNode.dispose();
    via1FocusNode.dispose();
    via2FocusNode.dispose();
    pickupController.dispose();
    dropOffController.dispose();
    viaLocation1Controller.dispose();
    viaLocation2Controller.dispose();
    referenceNumberController.dispose();
    dateController.dispose();
    phoneKeyboardFocusNode.dispose();
    // Only the edit screen's throwaway instances. The permanent dashboard one
    // is torn down with the app, and widening what it disposes would buy
    // nothing while risking a use-after-dispose on the way out.
    if (isDetachedForm) _disposeDetachedFormControllers();
    super.onClose();
  }

  /// Frees the text controllers a detached form owns.
  ///
  /// Called from [onClose], i.e. from `Get.delete<DashboardController>(tag:)`
  /// in the edit screen's dispose(), by which point every widget that was
  /// listening to them has already been unmounted. The four the block above
  /// already disposes are deliberately absent — disposing twice throws.
  void _disposeDetachedFormControllers() {
    for (final c in <TextEditingController>[
      arrivalReturnTimeController,
      arrivalTimeController,
      companyPriceController,
      congestionChargesController,
      controllerNoteController,
      controllerNoteReturnController,
      creditCardChargesController,
      dropOffTwoWayController,
      dropUpNoteController,
      emailController,
      extraDropChargesController,
      luggController,
      meetGreetController,
      minController,
      minControllerReturn,
      mobileController,
      multiReservationToTimeController,
      nameController,
      parkingChargesController,
      passController,
      pickUpNoteController,
      pickUpTimeController,
      pickUpTimeControllerReturn,
      pickupTwoWayController,
      returnCompanyPriceController,
      returnDropUpNoteController,
      returnMultiReservationToTimeController,
      returnPickUpNoteController,
      selectAirportController,
      selectAirportControllerReturn,
      slugController,
      slugControllerReturn,
      sluggController,
      specialRequirementsController,
      specialRequirementsReturnController,
      telController,
      waitingChargesController,
    ]) {
      c.dispose();
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Alert Multi Booking
  RxBool mondayValue = false.obs;
  final FocusNode mondayNode = FocusNode();
  RxBool tuesdayValue = false.obs;
  final FocusNode tuesdayNode = FocusNode();
  RxBool wednesdayValue = false.obs;
  final FocusNode wednesdayNode = FocusNode();
  RxBool thursdayValue = false.obs;
  final FocusNode thursdayNode = FocusNode();
  RxBool fridayValue = false.obs;
  final FocusNode fridayNode = FocusNode();
  RxBool saturdayValue = false.obs;
  final FocusNode saturdayNode = FocusNode();
  RxBool sundayValue = false.obs;
  final FocusNode sundayNode = FocusNode();

  String? account;
  String? departmentType;
  String? cash;
  String? selectDriver;

  RxBool returnTrip = false.obs;
  final FocusNode returnTripNode = FocusNode();

  final weeks = TextEditingController();

  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo create booking

  Future<List<String>> getNamesRequest(String query) async {
    if (query.isEmpty) return [];

    const duration = Duration(milliseconds: 800);

    // 👇 cancel previous debounce timer
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    // 👇 Completer to wait for API completion
    final completer = Completer<List<String>>();
    selectedTextFieldsValue.value = "createPickUp";
    _debounce = Timer(duration, () async {
      await getAddresses(fieldsName: "VIA", searchingText: query);

      // ✅ Prepare list after data fetched
      final list = allAddressesData
          .map((m) => "${m.name ?? ''} ${m.postcode ?? ''}")
          .toList();

      completer.complete(list); // mark as finished
    });

    // ✅ Wait until completer completes
    return completer.future;
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> get all drivers
  final FocusNode phoneNumberFieldKey = FocusNode();
  List<DriverObject> driversList = [];
  RestricDriverModel? allDriverData;
  DriverObject? selectDriverObject;

  getAllDrivers() async {
    var response = await Api().get("drivers/get",sendCompanyId: true);
    if (response.statusCode == 200) {
      allDriverData = RestricDriverModel.fromJson(response.data);
      update();
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> child seat alert
  List<ChildSeatClass> childSeatAlert = [];

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> controller note alert
  List<NoteClass> controllerAlert = [];

  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo create booking
  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo booking recover
  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo driver right click option


  /// Fetches active booking ID for a given driver from backend
  getActiveBookingId(dynamic driverId) async {
    if (driverId == null) return null;
    try {
      final response = await Api().get(
        "bookings/check-active-booking?driver_id=$driverId",
        auth: true,
      );
      if (response != null && response.statusCode == 200) {
        var data = response.data;
        if (data != null && data["booking_id"] != null) {
          return data["booking_id"];
        }
      }
    } catch (e) {
      debugPrint("Error fetching active booking ID for driver $driverId: $e");
    }
    return null;
  }
  bool isRecoverLoading = false;

  recoverBooking(dynamic bookingId, {paramUrl}) async {
    isRecoverLoading = true;
    update();
      var formData = {};
      var response = await Api().post(
        formData,
        paramUrl??"bookings/recover-booking/$bookingId",
        auth: true,
      );
      if (response.statusCode == 200) {
        BotToast.showText(text: "BOOKING RECOVERED SUCCESSFULLY");
        isRecoverLoading = false;
        update();
      }  else {
        BotToast.showText(text: "FAILED TO RECOVER BOOKING");
        print("Error recovering booking: ${response.data['message']}");
      }
  }



    checkAndRecoverActiveBooking(dynamic driverId) async {
    if (driverId == null) return;
    isRecoverLoading = true;
    update();
      final bookingId = await getActiveBookingId(driverId);
      if (bookingId != null) {
        await recoverBooking(bookingId);
      isRecoverLoading = false;
      update();
      } else {
        BotToast.showText(text: "No active booking found for this driver");
      }
  }


  bool bookingRequest = false;
  bookingRequests(dynamic bookingId, {paramUrl}) async {
    bookingRequest = true;
    update();
    try {
      var formData = {};
      var response = await Api().post(
        formData,
        paramUrl ?? "bookings/no-pickup-booking/$bookingId",
        auth: true,
      );
      if (response.statusCode == 200) {
        String msg = (response.data != null && response.data['message'] != null)
            ? response.data['message']
            : "NO PICKUP SUBMITTED SUCCESSFULLY";
        BotToast.showText(text: msg.toUpperCase());
      } else {
        String errMsg = (response?.data != null && response?.data['message'] != null)
            ? response.data['message']
            : "FAILED TO PROCESS NO PICKUP";
        BotToast.showText(text: errMsg.toUpperCase());
        print("Error processing no pickup: ${response?.data?['message']}");
      }
    } catch (e) {
      BotToast.showText(text: "FAILED TO PROCESS NO PICKUP");
      print("Error in bookingRequests: $e");
    } finally {
      bookingRequest = false;
      update();
    }
  }

  bool isCheckNoPickupBookingLoading = false;
  checkNoPickupActiveBooking(dynamic driverId) async {
    if (driverId == null) return;
    isCheckNoPickupBookingLoading = true;
    update();
    final bookingId = await getActiveBookingId(driverId);
    if (bookingId != null) {
      await bookingRequests(bookingId);
      isCheckNoPickupBookingLoading = false;
      update();
    } else {
      BotToast.showText(text: "No active booking found for this driver");
    }
  }

  bool isCheckActiveBookingLoading = false;

checkCompleteActiveBooking(dynamic driverId) async {
    if (driverId == null) return;
    isCheckActiveBookingLoading = true;
    update();
      final bookingId = await getActiveBookingId(driverId);
      if (bookingId != null) {
        await fobController.postCancelBooking(bookingId, bookingStatus:  11, driverCompleteStatus: true);
      isCheckActiveBookingLoading = false;
      update();
      } else {
        BotToast.showText(text: "No active booking found for this driver");
      }
  }


  bool isCheckNoShowBookingLoading = false;
  checkNoShowActiveBooking(dynamic driverId) async {
    if (driverId == null) return;
    isCheckNoShowBookingLoading = true;
    update();
    final bookingId = await getActiveBookingId(driverId);
    if (bookingId != null) {
      await fobController.postCancelBooking(bookingId, bookingStatus:  7);
      isCheckNoShowBookingLoading = false;
      update();
    } else {
      BotToast.showText(text: "No active booking found for this driver");
    }

  }




  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo booking recover
  /// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo delete booking

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo send email / sms search & config
  fetchSendEmailCompanyConfiguration() async {
    try {
      var subsidiaryId = Employee.selectedEmployee?.subsidiaryId
          ?? Api().sp.read('userData')?['subsidiary_id']
          ?? Api.singleton.globalCompanyId;

      var response = await Api().get("company-configuration/subsidiary_id/$subsidiaryId");
      if (response.statusCode == 200) {
        final configJson = response.data['company_configuration'];
        if (configJson != null && configJson['email_username'] != null) {
          final email = configJson['email_username'].toString();
          if (email.isNotEmpty) {
            sendEmailController.text = email;
            update();
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching company email: $e");
    }
  }

  /// Core reusable method to search contacts for Email and SMS dialogs
  Future<void> searchContacts({
    required String? selectedRole,
    required String searchText,
    required String defaultRole,
    required Function(List<SearchContactItem> items) onResults,
  }) async {
    final queryText = searchText.trim().toLowerCase();
    final role = (selectedRole ?? defaultRole).toLowerCase();

    BotToast.showLoading();
    try {
      var response = await Api().get(
        "sms-email/search",
        queryParameters: {'type': role},
        sendCompanyId: true,
      );
      BotToast.closeAllLoading();
      if (response.statusCode == 200) {
        SmsEmailSearchModel searchModel = SmsEmailSearchModel.fromJson(response.data);
        List<SearchContactItem> items = searchModel.data ?? [];
        if (queryText.isNotEmpty) {
          items = items.where((item) =>
            (item.name ?? '').toLowerCase().contains(queryText) ||
            (item.email ?? '').toLowerCase().contains(queryText) ||
            (item.mobile ?? '').toLowerCase().contains(queryText)
          ).toList();
        }
        if (items.isEmpty) {
          BotToast.showText(text: "No contacts found");
          return;
        }
        onResults(items);
      } else {
        BotToast.showText(text: "Failed to search contacts");
      }
    } catch (e) {
      BotToast.closeAllLoading();
      BotToast.showText(text: "Error: $e");
    }
  }

  void searchEmailContacts(String? selectedRole, Function(List<SearchContactItem> items) onResults) {
    searchContacts(
      selectedRole: selectedRole,
      searchText: emailToController.text,
      defaultRole: 'customer',
      onResults: onResults,
    );
  }

  void searchSmsContacts(String? selectedRole, Function(List<SearchContactItem> items) onResults) {
    searchContacts(
      selectedRole: selectedRole,
      searchText: mobileNoController.text,
      defaultRole: 'driver',
      onResults: onResults,
    );
  }

  sendEmail(String recipientEmailsText) async {
    if (recipientEmailsText.trim().isEmpty) {
      BotToast.showText(text: "Please enter or select TO EMAIL");
      return;
    }
    if (subjectController.text.trim().isEmpty) {
      BotToast.showText(text: "Please enter a subject");
      return;
    }
    if (typeEmailController.text.trim().isEmpty) {
      BotToast.showText(text: "Please enter email content");
      return;
    }

    List<String> toEmails = recipientEmailsText
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (toEmails.isEmpty) {
      BotToast.showText(text: "Please provide valid recipient email(s)");
      return;
    }

    var subsidiaryId = Employee.selectedEmployee?.subsidiaryId
        ?? Api().sp.read('userData')?['subsidiary_id']
        ?? 3;

    var formData = {
      "subsidiary_id": subsidiaryId is int ? subsidiaryId : int.tryParse(subsidiaryId.toString()) ?? 3,
      "to": toEmails,
      "subject": subjectController.text.trim(),
      "text": typeEmailController.text.trim(),
    };

    try {
      var response = await Api().post(formData, "emails/send", sendCompanyId: true);
      if (response.statusCode == 200) {
        BotToast.showText(text: response.data['message'] ?? "Email sent successfully!");
        emailToController.clear();
        subjectController.clear();
        typeEmailController.clear();
        Get.back();
      } else {
        BotToast.showText(text: response?.data?['message'] ?? "Failed to send email");
      }
    } catch (e) {
      debugPrint("Error sending email: $e");
      BotToast.showText(text: "Error sending email: $e");
    }
  }

  sendSms(String recipientNumbersText) async {
    if (recipientNumbersText.trim().isEmpty) {
      BotToast.showText(text: "Please enter or select CONTACT NUMBER");
      return;
    }
    if (typeYourMessageController.text.trim().isEmpty) {
      BotToast.showText(text: "Please enter message content");
      return;
    }

    List<String> toNumbers = recipientNumbersText
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (toNumbers.isEmpty) {
      BotToast.showText(text: "Please provide valid recipient mobile number(s)");
      return;
    }

    var subsidiaryId = Employee.selectedEmployee?.subsidiaryId
        ?? Api().sp.read('userData')?['subsidiary_id']
        ?? 3;

    dynamic port = 1;
    try {
      var configRes = await Api().get("company-configuration/subsidiary_id/$subsidiaryId");
      if (configRes != null && configRes.statusCode == 200) {
        final configJson = configRes.data['company_configuration'];
        if (configJson != null) {
          port = configJson['port'] ?? configJson['sms_port'] ?? configJson['default_port'] ?? 1;
          if (port is String) {
            port = int.tryParse(port) ?? 1;
          }
        }
      }
    } catch (e) {

      debugPrint("Error fetching port from company-configuration: $e");
    }

    var formData = {
      "company_id": subsidiaryId is int ? subsidiaryId : int.tryParse(subsidiaryId.toString()) ?? 3,
      "mobile": toNumbers,
      "custom_message": typeYourMessageController.text.trim(),
      "port": port,
    };

    try {
      var response = await Api().post(formData, "sms/send-sms", sendCompanyId: true);
      if (response != null && response.statusCode == 200) {
        String msg = (response.data is Map && response.data['message'] != null)
            ? response.data['message'].toString()
            : "SMS sent successfully!";
        BotToast.showText(text: msg);
        mobileNoController.clear();
        smsToController.clear();
        typeYourMessageController.clear();
        Get.back();
      } else {
        String errMsg = (response?.data is Map && response?.data['message'] != null)
            ? response.data['message'].toString()
            : "Failed to send SMS";
        BotToast.showText(text: errMsg);
      }
    } catch (e) {
      debugPrint("Error sending SMS: $e");
      BotToast.showText(text: "Error sending SMS: $e");
    }
  }

  deleteBooking(dynamic id) async {
    var response = await Api().delete("bookings/delete/$id");
    if (response.statusCode == 200) {
      BotToast.showText(text: "BOOKING DELETED SUCCESSFULLY!");
      print(json.encode(response.data));
    }
  }

  confirmBooking(dynamic bookingId) async {
    var formData = {
      "bookingId": bookingId,
    };
    var response = await Api().post(formData, "bookings/confirm", sendCompanyId: true);
    if (response != null && (response.statusCode == 200 || response.statusCode == 201)) {
      BotToast.showText(text: "BOOKING CONFIRMED SUCCESSFULLY!");
      getTableDataStatus(index: selectionIndex);
    } else {
      String msg = (response?.data != null && response?.data['message'] != null)
          ? response.data['message']
          : "FAILED TO CONFIRM BOOKING";
      BotToast.showText(text: msg.toUpperCase());
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo driver right click break etc
  breakACCEPT(driveID, ONBreak, forceBreak) async {
    var formData = {
      "driver_id": driveID,
      "on_break": ONBreak,
      "force_break": forceBreak,
    };
    var response =
        await Api().post(formData, 'drivers/break-request', auth: false);
    if (response.statusCode == 200) {
      Get.back();
      print(response.data);
      BotToast.showText(text: response.data['message']);
    }
  }


  DisablePanic(driveID) async {
    var response =
        await Api().get('drivers/panic-disable/$driveID', auth: false);
    if (response.statusCode == 200) {
      Get.back();
    }
  }


 endDriverBreak(int driverId) async {
    var formData = {
      "driver_id": driverId,
      "force_end_break": "enabled"
    };
    var response = await Api().post(formData, "drivers/end-break");
    if (response.statusCode == 200) {
      print(response.data);
      BotToast.showText(text: response.data['message']);
      return true;
    }
    return false;
  }
 forceLogoutDriver(int driverId) async {
    var formData = {
      "driverId": driverId,
    };
    var response = await Api().post(formData, "drivers/forced-logout");
    if (response.statusCode == 200) {
      if (response.data != null && response.data['message'] != null) {
        BotToast.showText(text: response.data['message']);
      }
      return true;
    }
    return false;
  }



}


class DashBoardBindings implements Bindings {
  @override
  void dependencies() {
    // TODO: implement dependencies
    Get.lazyPut<DashboardController>(() => DashboardController());
  }
}

/// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>todo Get Mobile Number With Name Dashboard
