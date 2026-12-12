import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_date_picker/flutter_web_date_picker.dart';
import 'package:get/get.dart';
import 'package:timepickerfield/timepickerfield.dart';
import '../../../alert/restrict_drivers_alert.dart';
import '../../alert/account_details_alert.dart';
import '../../alert/child_seats_alert.dart';
import '../../alert/extra_fares_alert.dart';
import '../../alert/extra_info_alert.dart';
import '../../alert/search_booking.dart';
import '../payment/controller/payment_controller.dart';
import '../../alert/setting_dialog.dart';
import '../../component/marker_class.dart';
import '../../component/text_field.dart';
import '../dashboard_view/Controller/dashboard_controller.dart';
import '../dashboard_view/dashboard/F8_widget_alert.dart';
import '../dashboard_view/dashboard/F9_widget_alert.dart';
import '../dashboard_view/models/account_darshboard_model.dart';
import '../dashboard_view/models/all_addresses_model.dart';
import '../dashboard_view/models/dashboard_model.dart';
import '../dashboard_view/models/users_phone_numbers_model.dart';
import '../dashboard_view/utils/address_query_match.dart';
import '../dashboard_view/utils/page_arrow_scroll.dart';
import '../dashboard_view/widgets/fare_configuration.dart';
import '../dashboard_view/widgets/via_location.dart';
import '../locations_view/Model/location_types_zoneModel.dart' show ZoneObject;
import '../locations_view/controller/locations_controller.dart';
import '../accounts/model/list_escort_model.dart' show Escorts;

// ════════════════════════════════════════════════════════════════════
// Typography
// ════════════════════════════════════════════════════════════════════
/// Declared in pubspec.yaml against assets/font-family/MozillaText-Regular.ttf.
const _kFontFamily = 'MozillaText-Regular';

/// Hints, field labels and section titles — the chrome around the values —
/// are set in Outfit instead, so they read as a separate layer from the data
/// the user typed. Declared in pubspec.yaml against
/// assets/font-family/Outfit-Regular.ttf.
const _kChromeFontFamily = 'Outfit-Regular';

/// What the user typed or picked: bold, tracked, pure black — so a filled
/// field reads apart from an empty one at a glance.
const _kValueTextStyle = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w700,
  letterSpacing: 0.5,
  color: Colors.black,
);

/// Placeholder text, unchanged from before [_kValueTextStyle] went bold.
///
/// The weight and the tracking have to be spelled out even though they are the
/// old values: InputDecorator derives the hint from `titleMedium` merged with
/// the field's own `style`, and the Material 2 defaults this app runs on
/// contribute only a colour — so without this the bold and the tracking of the
/// value style would bleed into every empty field. `color` is deliberately
/// left null so the theme's hint colour still comes through the merge.
const _kHintTextStyle = TextStyle(
  fontFamily: _kChromeFontFamily,
  fontSize: 12,
  fontWeight: FontWeight.w400,
  letterSpacing: 0.15,
);

/// Floating field labels — pinned for the same reason as [_kHintTextStyle].
const _kLabelTextStyle = TextStyle(
  fontFamily: _kChromeFontFamily,
  fontSize: 11,
  fontWeight: FontWeight.w400,
  letterSpacing: 0.15,
  color: Colors.black,
);

/// The chrome every field on this form wears — border, focus tint, floating
/// label. Lives at top level so the dropdowns can be decorated from the same
/// place as the text fields instead of drawing a look-alike box of their own.
InputDecoration _kFieldDecoration() => InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      // Focused fields tint their background. InputDecorator resolves fillColor
      // against its own state set (which carries WidgetState.focused), so this
      // covers every field, dropdown, the date field and the time field in one
      // place. The unfocused value is white — the same as the card behind it —
      // so nothing looks different until focus actually arrives.
      filled: true,
      fillColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.focused) ? _kFocusFill : Colors.white),
      hintStyle: _kHintTextStyle,
      labelStyle: _kLabelTextStyle,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.7))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.7))),
      disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.7))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _kPurple, width: 2)),
    );

const _kPurple = Color(0xFF312E81);

/// Background of the focused field. #EEF2FF is too close to white to register
/// as "selected" on this dense form; indigo-100 reads clearly while keeping
/// black 12px text well above contrast minimums.
const _kFocusFill = Color(0xFFE0E7FF);

/// Applies [_kFontFamily] to a whole subtree instead of to every TextStyle.
///
/// Two layers, because Flutter resolves text in two different ways: the
/// [Theme] override reaches widgets that build their style from the theme
/// (TextField, dropdown menus, buttons) and also re-flows into any [Material]
/// below it, while [DefaultTextStyle] reaches plain [Text] widgets, whose
/// explicit styles here set only size / weight / colour and inherit the rest.
///
/// Needed a second time inside every suggestion panel: those are hand-rolled
/// [OverlayEntry]s, so they hang off the Overlay — not off the field that
/// opened them — and inherit nothing from the screen.
///
/// It also applies [_formTextScale], so every text on the form — fields,
/// dropdowns, buttons, labels and the suggestion panels — grows or shrinks
/// with the screen from this one place.
Widget _withFormFont(BuildContext context, Widget child) {
  final base = Theme.of(context);
  final mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(textScaler: _formTextScaler(mq)),
    child: Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: _kFontFamily),
        primaryTextTheme: base.primaryTextTheme.apply(fontFamily: _kFontFamily),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: _kFontFamily),
        child: child,
      ),
    ),
  );
}

/// How much the form's text is scaled for the current screen. The font sizes
/// above were tuned on a 1440×900 screen; bigger screens scale up, smaller ones
/// down, taking the tighter of width and height so a wide-but-short screen
/// does not overflow vertically. Clamped so text never gets unreadable or
/// oversized. Phones keep 1.0 — the mobile layout is already stacked.
double _formTextScale(Size size) {
  if (size.width < 640) return 1.0;
  final byWidth = size.width / 1440;
  final byHeight = size.height / 900;
  return (byWidth < byHeight ? byWidth : byHeight).clamp(0.9, 1.3);
}

/// The system text scale (accessibility setting) times [_formTextScale].
///
/// Only [_withFormFont] calls this, always with a MediaQuery from OUTSIDE the
/// form (the screen root, or the Overlay a suggestion panel hangs off), so the
/// factor is applied exactly once.
TextScaler _formTextScaler(MediaQueryData mq) {
  final system = mq.textScaler.scale(100) / 100;
  return TextScaler.linear(system * _formTextScale(mq.size));
}

/// Scales a fixed box dimension that holds text (a label column, a
/// fixed-width field, a list row) by the same factor as the text, so bigger
/// text does not get clipped. [context] must sit inside [_withFormFont].
double _sp(BuildContext context, double px) =>
    MediaQuery.textScalerOf(context).scale(px);

class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({super.key});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  // ────────── palette
  static const _purple = Color(0xFF312E81);
  static const _purpleDark = Color(0xFF312E81);
  static const _purpleSoft = Color(0xFFEEF2FF);
  static const _border = Colors.black;
  static const _surface = Color(0xFFF5F6FA);
  static const _red = Color(0xFFEF4444);
  static const _green = Color(0xFF22C55E);

  // ────────── font sizes (compact)
  static const _fsLabel = 11.0;

  /// Width of the tag column that every row of the form starts with, and the
  /// gap between two fields sitting side by side. Both are shared so the rows
  /// cannot drift apart one edit at a time.
  static const _kLabelColumnWidth = 62.0;
  static const _kFieldGap = 4.0;

  /// Width the slot between the tag column and the PICKUP / DROP field opens
  /// to while the search loader shows. It is 0 the rest of the time, so the
  /// field only gives up this width while a search is running.
  static const _kLoaderSlotWidth = 22.0;
  static const _fsField = 12.0;
  static const _fsSection = 12.0;
  static const _fsTab = 12.0;

  /// Same scaler [_withFormFont] hands the form, captured in [build] because
  /// this State's own context sits above that MediaQuery override.
  TextScaler _scaler = TextScaler.noScaling;

  /// A fixed box size that holds text, scaled with the form's text.
  double _sz(double px) => _scaler.scale(px);

  // ────────── state
  String? driver;

  // String? account = 'DEMO';
  // String? vehicleType = 'Saloon';
  // bool quotation = true;
  AllAddressesModel? _selectedPickup;
  AllAddressesModel? _selectedDrop;

  // Kept focused (instead of a plain unfocus()) when the PICKUP/DROP
  // autocomplete is dismissed by a tap outside it, so the arrow-key page
  // scrolling below keeps working — unfocus() moves primary focus to the
  // ambient FocusScope *outside* this form, and key events only bubble up from
  // whichever node currently has focus. NOT used when a suggestion is picked:
  // that path keeps focus on the field itself and preserves the Tab position.
  final FocusNode _shortcutFocusNode = FocusNode();

  /// Focus node of the PICKUP address field, so the screen-level F2
  /// (BOOKING FORM / CREATE BOOKING) shortcut in DashboardShortcuts can drop
  /// the caret into the first field of a fresh booking.
  final FocusNode _pickupFieldFocusNode = FocusNode();

  // ────────── return-journey state
  ZoneObject? returnDropZone;

  // DashboardVehicleTypeObject? returnVehicleValue;
  // DashboardDriverObject? returnDriverValue;
  // late final _rDropoff = TextEditingController();
  // DateTime? returnDate = DateTime.now();
  // late final _rTime = TextEditingController(text: '15:03');
  // late final _rLead = TextEditingController();
  // late final _rFare = TextEditingController(text: '4.9');
  bool get _isReturnJourney {
    if (controller.isEditingReturnBooking) return false;
    final j =
        controller.selectJourneyTypeValue?.journeyType?.toUpperCase().trim();
    return j == 'R/N' || j == 'RETURN';
  }

  // late final _pass = TextEditingController(text: '0');
  // late final _lugg = TextEditingController(text: '0');
  // late final _slugg = TextEditingController(text: '0');
  //_isReturnJourney ? 46 : 31
  void _onMultiReservation() => debugPrint('F8 / Multi Reservation tapped');

  void _onAddVehicles() => debugPrint('F9 / Vehicles tapped');

  void _onVia() => debugPrint('Via tapped');

  void _onClear() => debugPrint('F7 / Clear tapped');

  void _showPickBookingAlert() {
    showDialog(
      context: context,
      builder: (ctx) => SearchBookingAlert(
        pickMobileNumber: controller.mobileController.text,
        pickName: controller.nameController.text,
        pickTeleNumber: controller.telController.text,
      ),
    );
  }

  final DashboardController controller = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());
  final LocationController _controller = Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : Get.put(LocationController());
  final PaymentController _paymentController =
      Get.isRegistered<PaymentController>()
          ? Get.find<PaymentController>()
          : Get.put(PaymentController());

  @override
  void initState() {
    super.initState();
    // F2 is bound on the dashboard shell (DashboardShortcuts), which knows
    // nothing about this form's fields — hand it a way in while we are mounted.
    controller.focusBookingFormFirstField = _focusFirstField;
    if (controller.dashboardAllData == null) {
      controller.dashboardData();
    }
  }

  @override
  void dispose() {
    // Only clear it if it is still ours: a newer form instance may already have
    // replaced the hook (the dashboard rebuilds this widget on layout changes).
    if (controller.focusBookingFormFirstField == _focusFirstField) {
      controller.focusBookingFormFirstField = null;
    }
    _shortcutFocusNode.dispose();
    _pickupFieldFocusNode.dispose();
    super.dispose();
  }

  /// Puts the caret in the PICKUP field — the first stop of the booking form.
  void _focusFirstField() {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(_pickupFieldFocusNode);
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final isMobile = w < 640;
    final isTablet = w >= 640 && w < 1024;
    final isDesktop = w >= 1024;
    final cols = isMobile ? 1 : (isTablet ? 2 : 4);
    final formWidth = isDesktop ? w * 0.5 : double.infinity;
    _scaler = _formTextScaler(MediaQuery.of(context));
    // The F1-F12 / "/" shortcuts used to be declared here, so they only fired
    // while focus sat inside this form. They now live in DashboardShortcuts,
    // wrapped around the whole dashboard screen, so the same keys also work
    // from the booking table, the drivers panel, the map and every other
    // widget on the screen.
    return _withFormFont(
      context,
      Focus(
        // No autofocus: DashboardShortcuts owns the initial focus for the
        // screen, and two autofocus nodes in one scope is ambiguous.
        focusNode: _shortcutFocusNode,
        // Focusable (so a dismissed autocomplete can park focus here instead
        // of dropping it) but NOT a Tab stop — otherwise Shift+Tab off the
        // first field lands on this invisible full-screen node and the focus
        // ring appears to vanish.
        skipTraversal: true,
        // Arrow up / down scrolls the hosting page. Handled with a raw key
        // handler rather than a shortcut binding so a key REPEAT scrolls
        // without re-animating. DashboardShortcuts does the same at screen
        // level; whichever node is nearer the focused one wins.
        onKeyEvent: (node, event) => handlePageArrowScroll(context, event),
        child: GetBuilder<DashboardController>(
          initState: (_) {
            controller.seeZoneOnMapp();
            if (_controller.locationtypezoneModel == null) {
              _controller.getLocationTypeZone();
            }
            if (controller.escortList.isEmpty) {
              controller.fetchEscortList();
            }
          },
          builder: (controller) {
            return SafeArea(
              child: SizedBox(
                width: formWidth,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 0 : 4,
                    vertical: isMobile ? 0 : 6,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(isMobile ? 0 : 10),
                      border: Border.all(color: _border.withOpacity(0.2)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: FocusTraversalGroup(
                      policy: OrderedTraversalPolicy(),
                      child: Column(
                        children: [
                          _topTabs(isMobile),
                          Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 4, vertical: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _locationRow<ZoneObject>(
                                  'PICKUP',
                                  _green,
                                  controller.pickupController,
                                  controller.allAddressesData,
                                  controller.dashboardZoneValue,
                                  _controller.updateLocationValue.value ==
                                              true ||
                                          _controller.locationtypezoneModel ==
                                              null
                                      ? []
                                      : _controller
                                          .locationtypezoneModel!.zonesList!,
                                  (v) => setState(() {
                                    controller.dashboardZoneValue = v;
                                    controller.getFaresCalculation();
                                  }),
                                  isMobile,
                                  (value) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      if (value.isEmpty) {
                                        controller.dropDownShow.value = false;
                                      } else {
                                        controller.dropDownShow.value = true;
                                      }
                                      controller.onChangeHandler(
                                          fieldName: "PICKUP LOCATION",
                                          searchingText: value);
                                    });
                                  },
                                  (addr) =>
                                      setState(() => _selectedPickup = addr),
                                  1,
                                  zoneLabel: (z) => z.name!,
                                  searchFieldName: "PICKUP LOCATION",
                                  onPickIndex: (index) {
                                    controller.tapSelect(index);
                                  },
                                  onPressed: () {
                                    final pickupPolylineIndex = controller
                                        .polyLineMarkerInfo
                                        .indexWhere((e) =>
                                            e.markerType == "PICKUP LOCATION");
                                    if (pickupPolylineIndex >= 0) {
                                      controller.polyLineMarkerInfo
                                          .removeAt(pickupPolylineIndex);
                                    }
                                    final pickupMarkerIndex = controller.markers
                                        .indexWhere((e) => e.type == "pickup");
                                    if (pickupMarkerIndex >= 0) {
                                      controller.markers
                                          .removeAt(pickupMarkerIndex);
                                    }
                                    controller.pickupController.clear();
                                    // controller.dropOffController.clear();
                                    controller.dropDownShow.value = false;
                                    controller.suggestions.clear();
                                    controller.clearViaIfNoPickupAndDrop();
                                    controller.totalDistance.value = "0.00";
                                    controller.totalTimeDuration.value =
                                        "0 min";
                                    controller.fixedFare.value = "0";
                                    controller.returnFareValue = "0";
                                    controller.tempStoreViaMils = "0";
                                    controller.slugController.clear();
                                    controller.slugControllerReturn.clear();
                                    controller.tempStoreMils = null;
                                    controller.fetchRouteFromOSRM();
                                    FocusScope.of(Get.context!)
                                        .requestFocus(_pickupFieldFocusNode);
                                    controller.update();
                                  },
                                  notesController:
                                      controller.pickUpNoteController,
                                  addressFocusNode: _pickupFieldFocusNode,
                                  onCurrentLocation: () {
                                    controller.swapeToChangeLocation();
                                  },
                                ),
                                Visibility(
                                  visible: controller.isAirportResponse.value,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: isMobile
                                        ? Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              _field('FL',
                                                  tab: 4.3,
                                                  controller: controller
                                                      .selectAirportController),
                                              const SizedBox(height: 4),

                                              _field('ARP',
                                                  tab: 4.6,
                                                  controller: controller
                                                      .arrivalTimeController),
                                              // _timeField('ARP',
                                              //     tab: 4.6,
                                              //     controller: controller
                                              //         .arrivalTimeController,
                                              //     onPicked: () => controller
                                              //         .arrivalTimePicked = true),
                                            ],
                                          )
                                        : Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                  width:
                                                      _sz(_kLabelColumnWidth),
                                                  child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.circle,
                                                            size: 9,
                                                            color:
                                                                Colors.green),
                                                        const SizedBox(
                                                            width: 6),
                                                        Text("FL",
                                                            style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                fontSize:
                                                                    _fsLabel)),
                                                      ])),
                                              const SizedBox(width: 2),
                                              Expanded(
                                                flex: 5,
                                                child: _field('FL',
                                                    tab: 4.3,
                                                    controller: controller
                                                        .selectAirportController),
                                              ),
                                              const SizedBox(width: _kFieldGap),
                                              SizedBox(
                                                width: _sz(200),
                                                child: _field('ARP',
                                                    tab: 4.6,
                                                    controller: controller
                                                        .arrivalTimeController),
                                              ),
                                              const SizedBox(width: _kFieldGap),
                                              // SizedBox(
                                              //   width: _sz(90),
                                              //   child: const SizedBox(),
                                              // ),
                                            ],
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _locationRow<ZoneObject>(
                                  'DROP   ',
                                  _red,
                                  controller.dropOffController,
                                  controller.allAddressesData,
                                  controller.dashboardDZoneValue,
                                  _controller.updateLocationValue.value ==
                                              true ||
                                          _controller.locationtypezoneModel ==
                                              null
                                      ? []
                                      : _controller
                                          .locationtypezoneModel!.zonesList!,
                                  (v) => setState(() {
                                    controller.dashboardDZoneValue = v;
                                    controller.getFaresCalculation();
                                  }),
                                  isMobile,
                                  (value) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      if (value.isEmpty) {
                                        controller.dropDownShow.value = false;
                                      } else {
                                        controller.dropDownShow.value = true;
                                      }
                                      controller.onChangeHandler(
                                          fieldName: "DROP LOCATION",
                                          searchingText: value);
                                    });
                                  },
                                  (addr) =>
                                      setState(() => _selectedDrop = addr),
                                  4,
                                  zoneLabel: (z) => z.name!,
                                  searchFieldName: "DROP LOCATION",
                                  onPickIndex: (index) =>
                                      controller.tapSelect(index),
                                  onPressed: () {
                                    final dropPolylineIndex = controller
                                        .polyLineMarkerInfo
                                        .indexWhere((e) =>
                                            e.markerType == "DROP LOCATION");

                                    if (dropPolylineIndex >= 0) {
                                      controller.polyLineMarkerInfo
                                          .removeAt(dropPolylineIndex);
                                    }
                                    final dropOffMarkerIndex = controller
                                        .markers
                                        .indexWhere((e) => e.type == "dropOff");

                                    if (dropOffMarkerIndex >= 0) {
                                      controller.markers
                                          .removeAt(dropOffMarkerIndex);
                                    }
                                    // controller.viaPoints.clear();
                                    // controller.viaTextEditingController.clear();
                                    // controller.pickupController.clear();
                                    controller.dropOffController.clear();
                                    controller.clearViaIfNoPickupAndDrop();
                                    controller.dropDownShow.value = false;
                                    controller.suggestions.clear();
                                    // controller.polyLineMarkerInfo.removeWhere((item) => item.markerType == "DROP LOCATION" || item.markerType == "Create Booking DROP LOCATION");
                                    controller.totalDistance.value = "0.00";
                                    controller.totalTimeDuration.value =
                                        "0 min";
                                    controller.fixedFare.value = "0";
                                    controller.returnFareValue = "0";
                                    controller.tempStoreViaMils = "0";
                                    controller.slugController.clear();
                                    controller.slugControllerReturn.clear();
                                    controller.tempStoreMils = null;
                                    controller.fetchRouteFromOSRM();
                                    FocusScope.of(Get.context!).requestFocus(
                                        controller.dropOffTextFieldFocusNode);
                                    controller.update();
                                  },
                                  notesController:
                                      controller.dropUpNoteController,
                                  addressFocusNode:
                                      controller.dropOffTextFieldFocusNode,
                                  // The route button opens the via-points
                                  // dialog. PICK's swap button keeps calling
                                  // swapeToChangeLocation() — no branch on the
                                  // icon is needed, because each row chooses
                                  // both its glyph and its handler here.
                                  onCurrentLocation: () {
                                    if (controller
                                            .pickupController.text.isEmpty &&
                                        controller
                                            .dropOffController.text.isEmpty) {
                                      BotToast.showText(
                                          text:
                                              "Please write pickup and dropoff location");
                                      return;
                                    }
                                    // No formController: this screen runs on
                                    // the untagged dashboard instance, which is
                                    // what ViaLocation falls back to — the same
                                    // form its Via tab already opens.
                                    showDialog(
                                      context: context,
                                      builder: (_) => ViaLocation(),
                                    );
                                  },
                                  actionIcon: Icons.route,
                                  actionTooltip: 'Via locations',
                                ),
                                const Divider(height: 14),
                                _sectionHeader(Icons.person,
                                    'PASSENGER & BOOKING DETAILS'),
                                const SizedBox(height: 4),
                                _grid(isMobile ? 1 : (isTablet ? 3 : 5), [
                                  _field('Name',
                                      tab: 8,
                                      controller: controller.nameController),
                                  _field('Email',
                                      tab: 9,
                                      controller: controller.emailController),
                                  _customerAutocompleteField(
                                    'Mobile',
                                    tab: 10,
                                    controller: controller.mobileController,
                                    customers: controller.customerPhoneNumber
                                            ?.customerInfo ??
                                        const [],
                                    onChanged: (q) {
                                      if (q.trim().isEmpty) return;
                                      controller.onPhoneNoChangeHandler(
                                        fieldName: "Phone Number",
                                        searchingText: q,
                                      );
                                    },
                                    onPicked: (c) {
                                      setState(() {
                                        controller.mobileController.text =
                                            c.mobile ?? '';
                                        controller.nameController.text =
                                            c.name ?? '';
                                        controller.emailController.text =
                                            c.email ?? '';
                                        controller.telController.text =
                                            c.telephone ?? '';
                                      });
                                    },
                                  ),
                                  _field('Tel.',
                                      tab: 11,
                                      controller: controller.telController),
                                  FocusTraversalOrder(
                                    order: const NumericFocusOrder(11.5),
                                    child: SizedBox(
                                      height: _sz(32),
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          // print("PICK BOOKING COMMIT");
                                          _showPickBookingAlert();
                                        },
                                        icon: const Icon(Icons.search,
                                            size: 16, color: Colors.white),
                                        label: const Text(
                                          'Pick Booking',
                                          style: TextStyle(
                                              fontSize: _fsField,
                                              color: Colors.white),
                                        ),
                                        style: ButtonStyle(
                                          backgroundColor:
                                              WidgetStateProperty.all(_purple),
                                          padding: WidgetStateProperty.all(
                                              EdgeInsets.zero),
                                          shape: WidgetStateProperty.all(
                                            RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                          side: WidgetStateProperty.resolveWith(
                                              (states) {
                                            if (states.contains(
                                                WidgetState.focused)) {
                                              return const BorderSide(
                                                  color: Colors.white,
                                                  width: 2);
                                            }
                                            return BorderSide.none;
                                          }),
                                        ),
                                      ),
                                    ),
                                  ),
                                ]),
                                _grid(cols, [
                                  WebDateField('Date',
                                      tab: 12,
                                      // The calendar is an overlay off the
                                      // root Overlay, so _withFormFont at the
                                      // top of this screen never reaches it.
                                      // baseTextStyle is merged under every
                                      // string in the field AND the popup, so
                                      // the family lands in one place instead
                                      // of per slot.
                                      baseTextStyle: const TextStyle(
                                          fontFamily: _kFontFamily),
                                      textStyle: _kValueTextStyle,
                                      // fieldTextColor is what the package
                                      // paints the value with while the field
                                      // is at rest (black87 by default); the
                                      // focused/open value stays the accent.
                                      style: WebDatePickerStyle.of(context)
                                          .copyWith(
                                              fieldTextColor: Colors.black),
                                      // Unfocused / disabled border comes from
                                      // the form's own decoration (grey 0.7) —
                                      // the package default leaves it to the
                                      // theme. Focused stays the purple accent.
                                      decoration: _inputDecoration(),
                                      value: controller.pickUpDate,
                                      onChanged: (d) => setState(() {
                                            controller.pickUpDate = d;
                                            controller.pickUpDatePicked = true;
                                          })),
                                  _timeField('Time',
                                      tab: 13,
                                      controller:
                                          controller.pickUpTimeController,
                                      onPicked: () =>
                                          controller.pickUpTimePicked = true),
                                  _dropdown<JourneyTypeObject>(
                                      'Journey Type'.toUpperCase(),
                                      controller.selectJourneyTypeValue,
                                      controller
                                              .dashboardAllData!.journeyTypes ??
                                          const [], (v) {
                                    // 1. Validation check for pickup and dropoff locations
                                    if (controller
                                            .pickupController.text.isNotEmpty &&
                                        controller.dropOffController.text
                                            .isNotEmpty) {
                                      setState(() {
                                        // Dropdown menu close
                                        controller.dropDownShow.value = false;

                                        // Selected value assign
                                        controller.selectJourneyTypeValue = v;

                                        // Debug prints
                                        print(
                                            "RAW journeyType from API => '${v?.journeyType}'");

                                        // String normalization (trim + lowercase)
                                        final type = (v?.journeyType ?? "")
                                            .trim()
                                            .toLowerCase();
                                        print("NORMALIZED type => '$type'");

                                        // Map journeyType value
                                        if (type == "o/w") {
                                          controller.jourValue = "O/W";
                                          controller.changeJourneyFtn();
                                        } else if (type == "r/n") {
                                          controller.jourValue = "R/N";
                                        } else if (type == "w/r") {
                                          controller.jourValue = "W/R";
                                          controller.changeJourneyFtn();
                                        } else {
                                          controller.jourValue = null;
                                          print(
                                              "⚠️ NO MATCH FOUND for type: '$type' — jourValue set to null");
                                        }

                                        print(
                                            "FINAL controller.jourValue => ${controller.jourValue}");
                                      });

                                      // 2. Fares calculation trigger
                                      controller.getFaresCalculation();
                                    } else {
                                      // 3. Validation fail warning
                                      BotToast.showText(
                                          text:
                                              "Please select pickup and drop location first");
                                    }
                                  }, 14,
                                      itemLabel: (p) => p.journeyType!,
                                      allowUnselect: false),
                                  _field('Lead Time',
                                      tab: 15,
                                      controller: controller.minController),
                                ]),
                                _grid(isMobile ? 1 : 4, [
                                  Obx(
                                    () => _field(
                                      'No. of Passengers',
                                      tab: 16,
                                      prefix: Icons.person_outline,
                                      controller: controller.passController,
                                      isError:
                                          controller.isPassengerError.value,
                                      onChanged: (val) => controller
                                          .validatePassengerLimit(val),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(2),
                                      ],
                                    ),
                                  ),
                                  luggageField(
                                    'luggage'.toUpperCase(),
                                    Icons.luggage,
                                    controller.luggController,
                                    _isReturnJourney ? 17 : 17,
                                  ),
                                  luggageField(
                                    'small luggage'.toUpperCase(),
                                    Icons.luggage,
                                    controller.sluggController,
                                    _isReturnJourney ? 18 : 18,
                                  ),
                                  _dropdown<DashboardAccountObject>(
                                    'SELECT ACCOUNT',
                                    controller.selectAccountValue,
                                    controller.dashboardAccountData?.accounts ??
                                        const [],
                                    (v) {
                                      setState(() {
                                        controller.selectAccountValue = v;
                                        controller.selectDepartmentData = null;
                                        controller.selectOrderValue = null;
                                        if (controller.escortList.isEmpty) {
                                          controller.fetchEscortList();
                                        }
                                      });
                                      if (v?.information != null &&
                                          v!.information!.trim().isNotEmpty) {
                                        showDialog(
                                          context: context,
                                          builder: (context) =>
                                              AccountDetailsAlert(
                                            information: v.information,
                                          ),
                                        );
                                      }
                                    },
                                    19,
                                    itemLabel: (p) => p.name!,
                                  ),
                                ]),

                                if (_isReturnJourney)
                                  _returnJourneySection(
                                      isMobile, cols, controller),
                                const Divider(height: 10),
                                _sectionHeader(
                                    Icons.directions_car, 'VEHICLE & PAYMENT'),
                                const SizedBox(height: 4),
                                _grid(isMobile ? 1 : (isTablet ? 2 : 4), [
                                  if (controller.selectAccountValue != null &&
                                      controller.selectAccountValue!
                                              .departments !=
                                          null &&
                                      controller.selectAccountValue!
                                          .departments!.isNotEmpty)
                                    _dropdown<DepartmentObject>(
                                      'Select Department',
                                      controller.selectDepartmentData,
                                      controller
                                          .selectAccountValue!.departments!,
                                      (v) => setState(() {
                                        controller.selectDepartmentData = v;
                                        controller.update();
                                      }),
                                      _isReturnJourney ? 34 : 20,
                                      itemLabel: (p) => p.name ?? "",
                                    ),
                                  if (controller.selectAccountValue != null &&
                                      controller
                                              .selectAccountValue!.hasEscort ==
                                          true)
                                    _dropdown<Escorts>(
                                      'Select Escort',
                                      controller.selectEscortValue,
                                      controller.escortList,
                                      (v) => setState(() =>
                                          controller.selectEscortValue = v),
                                      _isReturnJourney ? 35 : 21,
                                      itemLabel: (e) =>
                                          (e.name ?? '').toUpperCase(),
                                    ),
                                  if (controller.selectAccountValue != null &&
                                      (controller.selectAccountValue!
                                                  .hasOrderNumber ==
                                              true ||
                                          (controller.selectAccountValue!
                                                      .orderNumbers !=
                                                  null &&
                                              controller.selectAccountValue!
                                                  .orderNumbers!.isNotEmpty)))
                                    _dropdown<dynamic>(
                                      'ORDER',
                                      controller.selectOrderValue,
                                      controller.selectAccountValue
                                              ?.orderNumbers ??
                                          [],
                                      (v) => setState(() =>
                                          controller.selectOrderValue = v),
                                      _isReturnJourney ? 35.5 : 22,
                                      itemLabel: (p) => p is Map
                                          ? (p['order_number']?.toString() ??
                                              '')
                                          : p.toString(),
                                    ),
                                  if (controller.selectAccountValue != null &&
                                      controller.selectAccountValue!
                                              .hasBookedBy ==
                                          true)
                                    _field(
                                      'BY',
                                      tab: _isReturnJourney ? 35.8 : 23,
                                      prefix: Icons.perm_identity,
                                      controller: controller.bookedByController,
                                    ),
                                  _dropdown<DashboardVehicleTypeObject>(
                                    'Vehicle Type',
                                    controller.selectVehicleValue,
                                    controller.dashboardAllData!.vehicleTypes!,
                                    (v) => setState(() {
                                      controller.selectVehicleValue = v;

                                      // Auto fill passenger count from API
                                      if (v != null && v.passengers != null) {
                                        controller.passController.text =
                                            v.passengers.toString();
                                      }

                                      // Auto-fill ke baad validation update karein
                                      controller.validatePassengerLimit(
                                          controller.passController.text);
                                      controller.getFaresCalculation();
                                    }),
                                    _isReturnJourney ? 36 : 24,
                                    itemLabel: (p) => p.name!,
                                    allowUnselect: false,
                                  ),
                                  _dropdown<PaymentTypeObject>(
                                      'Pay By',
                                      controller.selectPaymentTypeValue,
                                      controller
                                              .dashboardAllData!.paymentTypes ??
                                          const [],
                                      (v) => setState(() => controller
                                          .selectPaymentTypeValue = v),
                                      _isReturnJourney ? 37 : 25,
                                      itemLabel: (p) => p.name!,
                                      allowUnselect: false),
                                  _field('FARE',
                                      tab: _isReturnJourney ? 38 : 26,
                                      prefix: Icons.currency_pound,
                                      controller: controller.slugController),
                                ]),

                                ///todo multi reservation
                                // _grid(cols, [
                                //   WebDateField('Date',
                                //       tab: _isReturnJourney?36.1:21.1,
                                //       // The calendar is an overlay off the
                                //       // root Overlay, so _withFormFont at the
                                //       // top of this screen never reaches it.
                                //       // baseTextStyle is merged under every
                                //       // string in the field AND the popup, so
                                //       // the family lands in one place instead
                                //       // of per slot.
                                //       baseTextStyle:
                                //       const TextStyle(fontFamily: _kFontFamily),
                                //       textStyle: _kValueTextStyle,
                                //       // fieldTextColor is what the package
                                //       // paints the value with while the field
                                //       // is at rest (black87 by default); the
                                //       // focused/open value stays the accent.
                                //       style: WebDatePickerStyle.of(context)
                                //           .copyWith(fieldTextColor: Colors.black),
                                //       // Unfocused / disabled border comes from
                                //       // the form's own decoration (grey 0.7) —
                                //       // the package default leaves it to the
                                //       // theme. Focused stays the purple accent.
                                //       decoration: _inputDecoration(),
                                //       value: controller.pickUpDate,
                                //       onChanged: (d) => setState(() {
                                //         controller.pickUpDate = d;
                                //         controller.pickUpDatePicked = true;
                                //       })),
                                //   _timeField('Time',
                                //       tab: _isReturnJourney?36.2:21.2,
                                //       controller:
                                //       controller.pickUpTimeController,
                                //       onPicked: () =>
                                //       controller.pickUpTimePicked = true),
                                //   WebDateField('Date',
                                //       tab: _isReturnJourney?36.3:21.3,
                                //       baseTextStyle:
                                //       const TextStyle(fontFamily: _kFontFamily),
                                //       textStyle: _kValueTextStyle,
                                //       style: WebDatePickerStyle.of(context)
                                //           .copyWith(fieldTextColor: Colors.black),
                                //       decoration: _inputDecoration(),
                                //       value: controller.pickUpDate,
                                //       onChanged: (d) => setState(() {
                                //         controller.pickUpDate = d;
                                //         controller.pickUpDatePicked = true;
                                //       })),
                                //   _timeField('Time',
                                //       tab: _isReturnJourney?36.4:21.4,
                                //       controller:
                                //       controller.pickUpTimeController,
                                //       onPicked: () =>
                                //       controller.pickUpTimePicked = true),
                                // ]),
                                ///todo multi reservation

                                const SizedBox(height: 4),
                                _commsAndLuggageRow(isMobile),
                                const SizedBox(height: 4),
                                _statusCards(isMobile),
                                const SizedBox(height: 4),
                                _driverRow(isMobile),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ────────── RETURN JOURNEY SECTION
  /// Shared cleanup for two-way pickup/drop clear buttons.
  void _clearTwoWayData(DashboardController ctrl, {bool recalcRoute = false}) {
    // Remove two-way polyline markers
    ctrl.polyLineMarkerInfo.removeWhere(
      (e) =>
          e.markerType == "PICKUP TWO WAY LOCATION" ||
          e.markerType == "DROP TWO WAY LOCATION",
    );
    // Remove two-way map markers
    ctrl.markers.removeWhere(
      (m) =>
          m.type == "pickup two way" ||
          m.type == "dropOff two way" ||
          m.type == "via with return",
    );
    // Remove via points tied to return way
    for (int i = ctrl.viaPoints.length - 1; i >= 0; i--) {
      if (ctrl.viaPoints[i].withReturnWay == "via with return") {
        ctrl.viaPoints.removeAt(i);
        if (i < ctrl.viaTextEditingController.length) {
          ctrl.viaTextEditingController.removeAt(i);
        }
      }
    }
    // Clear two-way text controllers
    ctrl.pickupTwoWayController.clear();
    ctrl.dropOffTwoWayController.clear();
    // Reset fare/temp state
    ctrl.returnFareValue = "";
    if (recalcRoute) {
      ctrl.tempStoreMils = null;
      ctrl.fetchRouteFromOSRM();
    }
    ctrl.update();
  }

  Widget _returnJourneySection(
      bool isMobile, int cols, DashboardController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 20),
        _sectionHeader(Icons.swap_horiz, 'RETURN JOURNEY'),
        const SizedBox(height: 8),
        _locationRow<ZoneObject>(
            'PICK',
            _green,
            controller.pickupTwoWayController,
            controller.allAddressesData,
            _controller.RNzoneValue,
            _controller.updateLocationValue.value == true
                ? []
                : _controller.locationtypezoneModel!.zonesList!,
            (v) => setState(() {
                  controller.dashboardRNZoneValue = v;
                  _controller.RNzoneValue = v;
                  controller.getFaresCalculation();
                }),
            isMobile,
            (value) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                controller.onChangeHandler(
                    fieldName: "PICKUP TWO WAY LOCATION", searchingText: value);
              });
            },
            (addr) {
              setState(() => _selectedDrop = addr);
            },
            20,
            zoneLabel: (z) => z.name!,
            searchFieldName: "PICKUP TWO WAY LOCATION",
            onPickIndex: (index) => controller.tapSelect(index),
            onPressed: () {
              FocusScope.of(Get.context!)
                  .requestFocus(controller.pickupTwoTextFieldFocusNode);

              final pickupPolylineIndex = controller.polyLineMarkerInfo
                  .indexWhere((e) => e.markerType == "PICKUP TWO WAY LOCATION");

              if (pickupPolylineIndex >= 0) {
                controller.polyLineMarkerInfo.removeAt(pickupPolylineIndex);
              }
              final pickupMarkerIndex = controller.markers
                  .indexWhere((e) => e.type == "pickup two way");
              if (pickupMarkerIndex >= 0) {
                controller.markers.removeAt(pickupMarkerIndex);
              }
              controller.pickupTwoWayController.clear();
              controller.clearReturnViaIfNoPickupAndDrop();
              controller.selectAirportControllerReturn.clear();
              controller.arrivalReturnTimeController.clear();
              controller.isAirportResponseReturn.value = false;
              // controller.dropOffTwoWayController.clear();
              controller.polyLineMarkerInfo.removeWhere(
                  (item) => item.markerType == "PICKUP TWO WAY LOCATION");
              if (controller.markers is List<CustomMarker>) {
                controller.markers.removeWhere(
                    (marker) => marker.type == "PICKUP TWO WAY LOCATION");
              }
              // controller.tempStoreReturnMils = null;
              // controller.fixedFare.value = "0";
              // controller.returnFareValue = "";
              // controller.slugControllerReturn.clear();
              // // controller.slugController.clear();
              controller.dropDownShow.value = false;
              // controller.tempStoreMils = null;
              controller.fetchRouteFromOSRM();
              controller.update();
              // FocusScope.of(Get.context!)
              //     .requestFocus(controller.pickupTwoTextFieldFocusNode);
              // _clearTwoWayData(controller);
            },
            addressFocusNode: controller.pickupTwoTextFieldFocusNode,
            onCurrentLocation: () async {
              controller.swapeToChangeReturnLocation();
            },
            notesController: controller.returnPickUpNoteController),
        Visibility(
          visible: controller.isAirportResponseReturn.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field('FL',
                          tab: 23.3,
                          controller: controller.selectAirportControllerReturn),
                      const SizedBox(height: 4),

                      _field('ARP',
                          tab: 23.6,
                          controller: controller.arrivalReturnTimeController),
                      // _timeField('ARP',
                      //     tab: 22.6,
                      //     controller: controller
                      //         .arrivalReturnTimeController,
                      //     onPicked: () =>
                      //         controller.arrivalReturnTimePicked = true),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                          width: _sz(_kLabelColumnWidth),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.circle, size: 9, color: Colors.green),
                            const SizedBox(width: 6),
                            Text("FL",
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: _fsLabel)),
                          ])),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: 5,
                        child: _field('FL',
                            tab: 23.3,
                            controller:
                                controller.selectAirportControllerReturn),
                      ),
                      const SizedBox(width: _kFieldGap),
                      SizedBox(
                        width: _sz(200),
                        child: _field('ARP',
                            tab: 23.6,
                            controller: controller.arrivalReturnTimeController),
                      ),
                      const SizedBox(width: _kFieldGap),
                      // SizedBox(
                      //   width: _sz(90),
                      //   child: const SizedBox(),
                      // ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 4),
        _locationRow<ZoneObject>(
            'DROP',
            _red,
            controller.dropOffTwoWayController,
            controller.allAddressesData,
            _controller.RN1zoneValue,
            _controller.updateLocationValue.value == true
                ? []
                : _controller.locationtypezoneModel!.zonesList!,
            (v) => setState(() {
                  controller.dashboardRN1ZoneValue = v;
                  _controller.RN1zoneValue = v;
                  controller.getFaresCalculation();
                }),
            isMobile,
            (value) {
              controller.onChangeHandler(
                  fieldName: "DROP TWO WAY LOCATION", searchingText: value);
            },
            (addr) {
              setState(() => _selectedDrop = addr);
            },
            24,
            zoneLabel: (z) => z.name!,
            searchFieldName: "DROP TWO WAY LOCATION",
            onPickIndex: (index) => controller.tapSelect(index),
            onPressed: () {
              FocusScope.of(Get.context!)
                  .requestFocus(controller.dropOffTwoWayTextFieldFocusNode);

              ///-------------///
              final dropPolylineIndex = controller.polyLineMarkerInfo
                  .indexWhere((e) => e.markerType == "DROP TWO WAY LOCATION");

              if (dropPolylineIndex >= 0) {
                controller.polyLineMarkerInfo.removeAt(dropPolylineIndex);
              }
              final dropOffMarkerIndex = controller.markers
                  .indexWhere((e) => e.type == "dropOff two way");

              if (dropOffMarkerIndex >= 0) {
                controller.markers.removeAt(dropOffMarkerIndex);
              }
              controller.markers
                  .removeWhere((marker) => marker.type == "via with return");
              // 1. Only Two-Way controllers clear karein
              controller.dropOffTwoWayController.clear();
              controller.clearReturnViaIfNoPickupAndDrop();
              // 3. Fares aur temporaries reset
              // controller.tempStoreMils = null;
              // // controller.fixedFare.value = "0";
              // controller.returnFareValue = "";
              // controller.tempStoreReturnMils = null;
              // controller.slugControllerReturn.clear();
              // // controller.slugController.clear();
              // // controller.totalDistance.value = "0";
              // // controller.totalTimeDuration.value = "0";
              controller.dropDownShow.value = false;
              //  Route API
              controller.fetchRouteFromOSRM();
              controller.update();
              // FocusScope.of(Get.context!)
              //     .requestFocus(controller.dropOffTwoWayTextFieldFocusNode);
              // _clearTwoWayData(controller, recalcRoute: true);
            },
            addressFocusNode: controller.dropOffTwoWayTextFieldFocusNode,
            // The return row's route button opens the same via dialog the
            // outbound DROP does. R/PICK keeps the swap arrows and
            // swapeToChangeReturnLocation().
            onCurrentLocation: () {
              if (controller.pickupTwoWayController.text.isEmpty) {
                BotToast.showText(
                    text: "Please write return pickup and dropoff location");
                return;
              }
              // ViaLocation takes no outbound/return argument — it reads
              // viaSelectionOneWay, the toggle inside the dialog, to decide
              // whether a point is added as 'via' or 'via with return'. Opened
              // off the RETURN row it should land on the return side, so set it
              // first; the user can still flip it in the dialog.
              controller.viaSelectionOneWay.value = false;
              showDialog(
                context: context,
                builder: (_) => ViaLocation(),
              );
            },
            actionIcon: Icons.route,
            actionTooltip: 'Via locations',
            notesController: controller.returnDropUpNoteController),
        const SizedBox(height: 8),
        _grid(cols, [
          WebDateField('R/Date',
              tab: 28,
              baseTextStyle: const TextStyle(fontFamily: _kFontFamily),
              textStyle: _kValueTextStyle,
              style: WebDatePickerStyle.of(context)
                  .copyWith(fieldTextColor: Colors.black),
              decoration: _inputDecoration(),
              value: controller.pickUpDateReturn,
              onChanged: (d) => setState(() {
                    controller.pickUpDateReturn = d;
                    controller.pickUpDateReturnPicked = true;
                  })),
          _timeField('R/Time',
              tab: 29,
              controller: controller.pickUpTimeControllerReturn,
              onPicked: () => controller.pickUpTimeReturnPicked = true),
          _field('R/Lead', tab: 30, controller: controller.minControllerReturn),
          _field('R/Fare',
              tab: 31,
              prefix: Icons.currency_pound,
              controller: controller.slugControllerReturn),
        ]),
        const SizedBox(height: 6),
        isMobile
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _addReturnFareCheckbox(),
                const SizedBox(height: 8),
                _dropdown<DashboardVehicleTypeObject>(
                  'Select R/VEH',
                  controller.selectVehicleValueReturn,
                  controller.dashboardAllData!.vehicleTypes!,
                  (v) {
                    print('tap 01');
                    setState(() async {
                      print('tap 02');
                      // controller.selectVehicleValueReturn = v;
                      if (v == null) return;

                      print('tap 03');
                      controller.selectVehicleValueReturn = v;
                      controller.dropDownShow.value = false;
                      controller.getFaresCalculation();

                      // // Jab user khud badlega tab naye wale ki ID direct jayegi
                      // final fare = await getActiveFareForVehicle(
                      //   controller.dashboardAllData!.fareConfigurations!,
                      //   v.id!,
                      // );
                      // print('tap 04');
                      // if (fare != null) {
                      //   print('Vehicle: ${fare.vehicleTypeName} → Fare: ${fare.minimumFares}');
                      //   controller.getFaresCalculation();
                      //   print('tap 05');
                      //   double inttt = (double.parse(controller.totalDistance.value) - double.parse(fare.minimumMiles.toString()));
                      //   controller.fixedFare.value = (inttt * double.parse(fare.minimumFares.toString())).toString();
                      //   print('tap 06');
                      // } else {
                      //   print('tap 07');
                      //   print('No active fare found for this vehicle');
                      // }
                      print('tap 08');
                      controller.update();
                    });
                  },
                  32,
                  itemLabel: (p) => p.name!,
                  allowUnselect: false,
                ),
                const SizedBox(height: 8),
                _dropdown<DashboardDriverObject>(
                  'Select R/DRV',
                  controller.selectDriverValueReturn,
                  controller.dashboardAllData?.drivers ?? const [],
                  (v) {
                    // Direct call karein, setState ke andar wraps na karein
                    controller.checkDriverSinBinStatus(v, isReturn: true);
                  },
                  33,
                  itemLabel: (p) => p.name ?? '',
                ),
              ])
            : Row(children: [
                _addReturnFareCheckbox(),
                const SizedBox(width: 16),
                Expanded(
                  child: _dropdown<DashboardVehicleTypeObject>(
                    'Select R/VEH',
                    controller.selectVehicleValueReturn,
                    controller.dashboardAllData!.vehicleTypes!,
                    (v) {
                      print('tap 01');
                      setState(() async {
                        print('tap 02');
                        // controller.selectVehicleValueReturn = v;
                        if (v == null) return;

                        print('tap 03');
                        controller.selectVehicleValueReturn = v;
                        controller.getFaresCalculation();

                        controller.dropDownShow.value = false;
                        //
                        //   // Jab user khud badlega tab naye wale ki ID direct jayegi
                        //   final fare = await getActiveFareForVehicle(
                        //     controller.dashboardAllData!.fareConfigurations!,
                        //     v.id!,
                        //   );
                        //   print('tap 04');
                        //   if (fare != null) {
                        //     print('Vehicle: ${fare.vehicleTypeName} → Fare: ${fare.minimumFares}');
                        //     controller.getFaresCalculation();
                        //     print('tap 05');
                        //     double inttt = (double.parse(controller.totalDistance.value) - double.parse(fare.minimumMiles.toString()));
                        //     controller.fixedFare.value = (inttt * double.parse(fare.minimumFares.toString())).toString();
                        //     print('tap 06');
                        //   } else {
                        //     print('tap 07');
                        //     print('No active fare found for this vehicle');
                        //   }
                        //   print('tap 08');
                        //   controller.update();
                      });
                    },
                    32,
                    itemLabel: (p) => p.name!,
                    allowUnselect: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GetBuilder<DashboardController>(
                    builder: (controller) {
                      final availableReturnDrivers = List<DashboardDriverObject>.from(controller.onlineDriversList);
                      if (controller.selectDriverValueReturn != null &&
                          !availableReturnDrivers.any((d) => d.id == controller.selectDriverValueReturn!.id)) {
                        availableReturnDrivers.insert(0, controller.selectDriverValueReturn!);
                      }
                      return     _dropdown<DashboardDriverObject>(
                        'Select R/DRV',
                        controller.selectDriverValueReturn,
                        availableReturnDrivers, // <--- Sirf online/available drivers
                            (v) => controller.checkDriverSinBinStatus(v, isReturn: true),
                        33,
                        itemLabel: (p) => p.name ?? '',
                      );
                    },
                  ),
                ),
              ]),
      ],
    );
  }

  Widget _addReturnFareCheckbox() =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        // Between R/Fare (31) and Select R/VEH (32). Orderless before this, so
        // Tab reached it only after the whole form had been traversed.
        FocusTraversalOrder(
          order: const NumericFocusOrder(31.5),
          child: GlowFocus(
            radius: 4,
            child: SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                value: controller.addReturnFare.value,
                onChanged: (v) =>
                    setState(() => controller.addReturnFare.value = v ?? false),
                activeColor: _purple,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        const Text('ADD RETURN FARE',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: _fsField)),
      ]);

  // ────────── top tabs (Subsidiary dd → tab 1)
  Widget _topTabs(bool isMobile) {
    // [order] < 1 so the tab strip is traversed before the Subsidiary dropdown
    // (order 1). Without an explicit order OrderedTraversalPolicy pushes these
    // InkWells behind every numbered field, i.e. to the end of the form.
    Widget tab(String label,
            {required double order,
            bool active = false,
            VoidCallback? onTap}) =>
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Material(
            color: Colors.transparent,
            child: FocusTraversalOrder(
              order: NumericFocusOrder(order),
              child: GlowFocus(
                radius: 8,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(8),
                  mouseCursor: SystemMouseCursors.click,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: active ? _purple : Colors.white,
                      border: Border.all(color: active ? _purple : _border),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: active ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: _fsTab,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: 8),
      // decoration: const BoxDecoration(
      //   border: Border(bottom: BorderSide(color: _border)),
      // ),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  tab('BOOKING', order: 0.1, active: true, onTap: () {}),
                  tab('+ Multi Reservation (F8)', order: 0.2, onTap: () {
                    if (controller.pickupController.text.isEmpty &&
                        controller.dropOffController.text.isEmpty) {
                      BotToast.showText(
                          text: "Please write pickup and dropoff location");
                      return;
                    }
                    DashboardF8Alert.show();
                  }),
                  tab('+ Vehicles (F9)', order: 0.3, onTap: () {
                    if (controller.pickupController.text.isEmpty &&
                        controller.dropOffController.text.isEmpty) {
                      BotToast.showText(
                          text: "Please write pickup and dropoff location");
                      return;
                    }
                    DashboardF9Alert.show();
                  }),
                  tab('Via (${controller.viaPoints.length})', order: 0.4,
                      onTap: () {
                    if (controller.pickupController.text.isNotEmpty
                        // &&    controller.dropOffController.text.isNotEmpty
                        ) {
                      showDialog(
                          context: context, builder: (_) => ViaLocation());
                    } else {
                      BotToast.showText(
                          text: "Please write pickup and dropoff location");
                    }
                  }),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    child: Text(
                      'Sub',
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: _fsTab,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: _sz(220),
                    child: _dropdown<DashboardSubsidiaryObject>(
                        null,
                        controller.selectSubsidiariesValue,
                        controller.dashboardAllData?.subsidiaries ?? const [],
                        (v) {
                      if (v == null) return;
                      setState(() {
                        controller.selectSubsidiariesValue = v;
                        controller.getAccountData(subsidiariesId: v.id);
                      });
                    }, 1, itemLabel: (p) => p.name ?? '', allowUnselect: false),
                  ),
                ]),
          ),
          Divider(height: 10),
        ],
      ),
    );
  }

// ────────── location row
  Widget _locationRow<T>(
    String label,
    Color dot,
    TextEditingController controller,
    List<AllAddressesModel> addresses,
    T? zone,
    List<T> zoneItems,
    ValueChanged<T?> onZone,
    bool isMobile,
    ValueChanged<String>? onChanged,
    ValueChanged<AllAddressesModel>? onAddressSelected,
    int tabBase, {
    String Function(T)? zoneLabel,
    // The fieldName this row searches under (e.g. "PICKUP LOCATION"); the
    // loader in front of the text shows while that search is running.
    String? searchFieldName,
    VoidCallback? onCurrentLocation,
    ValueChanged<int>? onPickIndex,
    TextEditingController? notesController, // ← notes field controller
    VoidCallback? onPressed,
    FocusNode? addressFocusNode, // ← lets F2 focus the PICKUP field
    // The glyph on the button at the end of the field. PICK carries the
    // swap arrows; DROP carries Icons.route — the two pins joined by
    // a winding path. Both still run [onCurrentLocation], so each row picks
    // its glyph and its handler together at the call site.
    IconData actionIcon = Icons.swap_vert,
    String actionTooltip = 'Use current location',
  }) {
    final tag = Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.circle, size: 9, color: dot),
      const SizedBox(width: 6),
      Text(label,
          style:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: _fsLabel)),
    ]);
    final address = FocusTraversalOrder(
      order: NumericFocusOrder((tabBase + 1).toDouble()),
      child: AddressModelAutocomplete(
        controller: controller,
        items: addresses,
        // Emptying the field by hand (backspace, or select-all + delete)
        // leaves the row half-cleared: the text is gone but the marker,
        // polyline, fare and via points it produced are still live. So the
        // last deletion runs the very same handler the ✕ button does — both
        // paths reset the row identically.
        onChanged: (value) {
          onChanged?.call(value);
          if (value.isEmpty) onPressed?.call();
        },
        onSelected: onAddressSelected,
        onPickIndex: onPickIndex,
        focusNode: addressFocusNode,
        fallbackFocusNode: _shortcutFocusNode,
        decoration: _inputDecoration().copyWith(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          suffixIconConstraints:
              const BoxConstraints(minWidth: 60, minHeight: 32),
          suffixIcon: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              // These live inside the field's suffixIcon, so they would inherit
              // the address field's own order (tabBase + 1) and be tie-broken by
              // geometry. Explicit fractional orders pin them deterministically
              // between the address field and the zone dropdown (tabBase + 2).
              controller.text.isNotEmpty
                  ? FocusTraversalOrder(
                      order: NumericFocusOrder(tabBase + 1.3),
                      child: GlowFocus(
                        radius: 14,
                        child: IconButton(
                          tooltip: 'Clear',
                          onPressed: onPressed,
                          icon: const Icon(Icons.close,
                              size: 16, color: Colors.grey),
                          padding: EdgeInsets.zero,
                          constraints:
                              const BoxConstraints(minWidth: 28, minHeight: 28),
                          splashRadius: 16,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
              FocusTraversalOrder(
                order: NumericFocusOrder(tabBase + 1.6),
                child: GlowFocus(
                  radius: 14,
                  child: IconButton(
                    tooltip: actionTooltip,
                    onPressed: onCurrentLocation,
                    icon: Icon(actionIcon, size: 16, color: Colors.grey),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    splashRadius: 16,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
    // Small loader shown OUTSIDE the field, just before it, while this row's
    // address search (debounce + API call) is waiting on results.
    // `this.controller` is the DashboardController — the `controller`
    // parameter here is the row's TextEditingController.
    bool isSearching() =>
        searchFieldName != null &&
        this.controller.addressSearchField.value == searchFieldName;
    final spinner = SizedBox(
      width: _sz(16),
      height: _sz(16),
      // Stroke drawn INSIDE the 14px box: centred on the edge (the default
      // here), half of it spilled outside and the slot's ClipRect cut it off.
      child: const CircularProgressIndicator(
        strokeWidth: 2.6,
        strokeAlign: CircularProgressIndicator.strokeAlignInside,
        color: _purple,
      ),
    );
    final loader = Obx(() => isSearching() ? spinner : const SizedBox.shrink());
    // Desktop slot: animates open to _kLoaderSlotWidth while searching and
    // back to 0 after, so the address field shrinks a little for the loader
    // and gets its full width back once results land. OverflowBox keeps the
    // spinner at full size while the slot animates; ClipRect hides the part
    // outside the slot.
    final loaderSlot = Obx(() {
      final on = isSearching();
      return ClipRect(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: on ? _sz(_kLoaderSlotWidth) : 0,
          // A fixed height is required: this sits in a Row inside the form's
          // scroll view, so the incoming max height is infinite, and
          // OverflowBox sizes itself to the biggest size it is allowed — an
          // unbounded slot made the whole form infinitely tall.
          height: _sz(14),
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: 0,
            minHeight: 0,
            maxWidth: _sz(_kLoaderSlotWidth),
            // The spinner hugs the tag side, leaving a gap before the field.
            child: on ? spinner : const SizedBox.shrink(),
          ),
        ),
      );
    });
    final zoneDd = _dropdown<T>(
      null,
      zone,
      zoneItems,
      onZone,
      tabBase + 2,
      itemLabel: zoneLabel,
      hint: 'SELECT ZONE',
    );
    // Notes is now an editable text field instead of a button.
    final noteHint =
        '${label[0]}${label.substring(1).toLowerCase().trim()} Notes';
    final notes = FocusTraversalOrder(
      order: NumericFocusOrder((tabBase + 3).toDouble()),
      child: GlowFocus(
        child: TextField(
          controller: notesController,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            UpperCaseTextFormatter(),
          ],
          style: _kValueTextStyle,
          textInputAction: TextInputAction.next,
          decoration: _inputDecoration().copyWith(
            hintText: noteHint,
            hintStyle: _kHintTextStyle.copyWith(color: Colors.black45),
          ),
        ),
      ),
    );
    if (isMobile) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [tag, const SizedBox(width: 6), loader]),
        const SizedBox(height: 4),
        address,
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: zoneDd),
          const SizedBox(width: 4),
          Expanded(child: notes),
        ]),
      ]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 62 is the width of the longest tag ('PICKUP' beside its dot) plus a
        // hair, not a round number picked by eye: the column is fixed so the
        // address fields of the PICK and DROP rows start on the same x, and
        // any wider than the text needs is dead space in front of every row.
        // The FL/ARP rows below use the same 62 so the whole form shares one
        // left edge.
        SizedBox(width: _sz(_kLabelColumnWidth), child: tag),
        loaderSlot,
        Expanded(flex: 5, child: address),
        const SizedBox(width: _kFieldGap),
        // Zone and notes are kept narrow so the Expanded address field gets
        // the leftover width.
        SizedBox(width: _sz(110), child: zoneDd),
        const SizedBox(width: _kFieldGap),
        SizedBox(width: _sz(90), child: notes),
        // gave the field a bounded width
      ],
    );
  }

  int get _settingsBadgeCount {
    int count = 0;
    if (controller.parkingChargesController.text.trim().isNotEmpty) count++;
    if (controller.congestionChargesController.text.trim().isNotEmpty) count++;
    if (controller.waitingChargesController.text.trim().isNotEmpty) count++;
    if (controller.extraDropChargesController.text.trim().isNotEmpty) count++;
    if (controller.creditCardChargesController.text.trim().isNotEmpty) count++;
    if (controller.meetGreetController.text.trim().isNotEmpty) count++;
    if (controller.companyPriceController.text.trim().isNotEmpty) count++;
    if (controller.returnCompanyPriceController.text.trim().isNotEmpty) count++;
    if (controller.parkingChargesReturnController.text.trim().isNotEmpty)
      count++;
    if (controller.congestionChargesReturnController.text.trim().isNotEmpty)
      count++;
    if (controller.waitingChargesReturnController.text.trim().isNotEmpty)
      count++;
    if (controller.extraDropChargesReturnController.text.trim().isNotEmpty)
      count++;
    if (controller.meetGreetReturnController.text.trim().isNotEmpty) count++;
    count += controller.driversList.length;
    count += controller.selectedBookingAttributes.length;
    return count;
  }

  int get _childSeatsBadgeCount {
    int count = controller.childSeatAlert.length;
    if (count == 0) {
      if (controller.noOfChildren.text.trim().isNotEmpty ||
          controller.childAge.text.trim().isNotEmpty) {
        count = 1;
      }
    }
    return count;
  }

  int get _extraInfoBadgeCount {
    int count = controller.controllerAlert.length;
    if (controller.specialRequirementsController.text.trim().isNotEmpty)
      count++;
    if (controller.specialRequirementsReturnController.text.trim().isNotEmpty)
      count++;
    if (controller.controllerNoteController.text.trim().isNotEmpty) count++;
    if (controller.controllerNoteReturnController.text.trim().isNotEmpty)
      count++;
    return count;
  }

  int get _creditCardBadgeCount {
    int count = 0;
    if (controller.creditCardChargesController.text.trim().isNotEmpty) {
      count++;
    }
    return count;
  }

  // ────────── comms + luggage (PASS=22, LUGG=23, SLUGG=24)
  Widget _commsAndLuggageRow(bool isMobile) {
    Widget checkbox(String label, bool value, ValueChanged<bool?> onChanged,
            {required num tab}) =>
        FocusTraversalOrder(
          order: NumericFocusOrder(tab.toDouble()),
          child: GlowFocus(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: value,
                  onChanged: onChanged,
                  activeColor: _purple,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w500, fontSize: _fsField)),
            ]),
          ),
        );


    Widget iconBtn(IconData icon,
            {VoidCallback? onPressed,
            required num tab,
            bool hasBadge = false,
            int? badgeCount}) =>
        FocusTraversalOrder(
          order: NumericFocusOrder(tab.toDouble()),
          child: GlowFocus(
            child: Focus(
              // Key-handling only: the inner IconButton is the single Tab stop.
              // A focusable wrapper here would double every Tab press, and key
              // events still bubble up to this node from the button.
              canRequestFocus: false,
              onKeyEvent: (node, event) {
                if (event is KeyDownEvent &&
                    (event.logicalKey == LogicalKeyboardKey.enter ||
                        event.logicalKey == LogicalKeyboardKey.space)) {
                  onPressed?.call();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                      margin: const EdgeInsets.only(left: 6),
                      decoration: BoxDecoration(
                        color: _purpleSoft,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _border),
                      ),
                      child: IconButton(
                        onPressed: onPressed,
                        padding: const EdgeInsets.all(4),
                        visualDensity: VisualDensity.compact,
                        splashRadius: 18,
                        icon: Icon(
                          icon,
                          size: 17,
                          color: Colors.black,
                        ),
                      )),
                  if (hasBadge)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: (badgeCount != null && badgeCount > 0)
                            ? const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1)
                            : const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 14,
                          minHeight: 14,
                        ),
                        child: (badgeCount != null && badgeCount > 0)
                            ? Text(
                                badgeCount > 99 ? '99+' : '$badgeCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  height: 1.0,
                                ),
                                textAlign: TextAlign.center,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Wrap(
            spacing: 15,
            runSpacing: 15,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // luggageField(
              //   'BY'.toUpperCase(),
              //   Icons.perm_identity_sharp,
              //   controller.sluggController,
              //   _isReturnJourney ? 36 : 25,
              // ),
              // 21.2 / 21.4 (36.2 / 36.4 in return mode): these previously reused 20
              // and 21, which are the Vehicle Type and Department dropdowns in the
              // row above — a duplicate order leaves the relative position of the
              // colliding pair up to a geometry tie-break instead of to us.
              checkbox(
                  'SMS',
                  controller.smsCheckbox.value,
                  (v) =>
                      setState(() => controller.smsCheckbox.value = v ?? false),
                  tab: _isReturnJourney ? 38.2 : 26.1),
              checkbox(
                  'EMAIL',
                  controller.emailCheckbox.value,
                  (v) => setState(
                      () => controller.emailCheckbox.value = v ?? false),
                  tab: _isReturnJourney ? 38.4 : 26.3),
              // luggageField(
              //   'luggage'.toUpperCase(),
              //   Icons.luggage,
              //   controller.luggController,
              //   _isReturnJourney ? 35 : 24,
              // ),
              // luggageField(
              //   'small luggage'.toUpperCase(),
              //   Icons.luggage,
              //   controller.sluggController,
              //   _isReturnJourney ? 36 : 25,
              // ),
              _quotationToggle(),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.selectPaymentTypeValue?.name
                    ?.toUpperCase()
                    .contains('CREDIT') ==
                true)
              iconBtn(Icons.credit_card,
                  tab: _isReturnJourney ? 38.8 : 26.8,
                  hasBadge: _creditCardBadgeCount > 0,
// <<<<<<< HEAD
                  badgeCount: _creditCardBadgeCount,
                  onPressed: () {
                _paymentController.openPaymentLinkAlert(context, controller);
// =======
//                   badgeCount: _creditCardBadgeCount, onPressed: () {
//                 showDialog(
//                   context: context,
//                   builder: (_) => PaymentLinkAlert(),
//                 );
// >>>>>>> 46cc27dd18ba96db96fd9b66f15f4bf8db8599d7
              }),
            iconBtn(Icons.settings_suggest,
                tab: _isReturnJourney ? 39 : 27,
                hasBadge: _settingsBadgeCount > 0,
                badgeCount: _settingsBadgeCount, onPressed: () {
              showDialog(
                context: context,
                builder: (_) => SettingsDialog(),
              );
            }),
            iconBtn(Icons.attach_money,
                tab: _isReturnJourney ? 40 : 28,
                hasBadge: _childSeatsBadgeCount > 0,
                badgeCount: _childSeatsBadgeCount, onPressed: () {
              showDialog(
                context: context,
                builder: (_) => ChildSeatsAlert(),
              );
            }),
            iconBtn(Icons.sticky_note_2,
                tab: _isReturnJourney ? 41 : 29,
                hasBadge: _extraInfoBadgeCount > 0,
                badgeCount: _extraInfoBadgeCount, onPressed: () {
              showDialog(
                context: context,
                builder: (_) => ExtraInfoAlert(),
              );
            }),
          ],
        ),
      ],
    );
  }

  // ────────── status cards
  Widget _statusCards(bool isMobile) {
    Widget card({
      required IconData icon,
      required String label,
      required String value,
      bool emphasized = false,
    }) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: emphasized ? _purpleDark : _purpleSoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Icon(icon, size: 20, color: emphasized ? Colors.white : _purple),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: emphasized ? Colors.white70 : _purpleDark,
                    )),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: emphasized ? Colors.white : Colors.black87,
                    )),
              ],
            ),
          ),
        ]),
      );
    }

    final cards = [
      card(
          icon: Icons.schedule,
          label: 'ETA',
          value: '${controller.totalTimeDuration}'),
      // card(icon: Icons.timer_outlined, label: 'JOURNEY', value: '0.0 mins'),
      card(
          icon: Icons.place_outlined,
          label: 'DISTANCE',
          value: '${controller.totalDistance}'),
      card(icon: Icons.timer_outlined, label: 'MILEAGE FARE', value: '0.0'),
      card(
          icon: Icons.payments_outlined,
          label: 'FARE',
          value:
              '£ ${double.parse(controller.fixedFare.value).toStringAsFixed(1)}',
          emphasized: true),
    ];
    if (isMobile) {
      return Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            cards[i],
            if (i < cards.length - 1) const SizedBox(height: 8),
          ],
        ],
      );
    }
    return Row(children: [
      for (var i = 0; i < cards.length; i++) ...[
        Expanded(child: cards[i]),
        if (i < cards.length - 1) const SizedBox(width: 10),
      ],
    ]);
  }

  // ────────── driver row (Driver dd → tab 25)
  Widget _driverRow(bool isMobile) {
    final availableDrivers =
        List<DashboardDriverObject>.from(controller.onlineDriversList);

    // Agar koi driver pehle se selected ho aur list me na ho (edge case), usko list me top par add kar do:
    if (controller.selectDriverValue != null &&
        !availableDrivers
            .any((d) => d.id == controller.selectDriverValue!.id)) {
      availableDrivers.insert(0, controller.selectDriverValue!);
    }

    final dd = _dropdown<DashboardDriverObject>(
      null,
      controller.selectDriverValue,
      availableDrivers, // <--- Sirf online/available drivers
      (v) => controller.checkDriverSinBinStatus(v),
      _isReturnJourney ? 42 : 30,
      itemLabel: (p) => p.name ?? '',
      hint: 'Select Driver',
    );

    final clear = FocusTraversalOrder(
      order: NumericFocusOrder((_isReturnJourney ? 43 : 31).toDouble()),
      child: GlowFocus(
        child: ElevatedButton(
          onPressed: () {
            controller.refreshPostAllFields();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: _red,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            textStyle: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: _fsField),
          ),
          child: Text('CLEAR [F7]'.toUpperCase()),
        ),
      ),
    );
    final home = FocusTraversalOrder(
      order: NumericFocusOrder((_isReturnJourney ? 44 : 32).toDouble()),
      child: GlowFocus(
        child: Focus(
          // Intercept Tab so focus jumps from the Home button directly to the
          // Driver panel's first focusable item, skipping any remaining items
          // inside this FocusTraversalGroup.
          //
          // Key-handling only: the inner ElevatedButton must own the single Tab
          // stop. A focusable wrapper took the stop for itself, so the button's
          // own focus node never became primary and Enter / Space had no
          // ButtonActivateIntent target — the press did nothing. Key events
          // still bubble up here from the focused button, so the Tab handoff
          // below keeps working.
          canRequestFocus: false,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.tab &&
                !HardwareKeyboard.instance.isShiftPressed &&
                // Only claim Tab when the Driver panel is actually mounted —
                // otherwise requestFocus() is a no-op and returning `handled`
                // would swallow the keypress, stranding focus on this button.
                controller.driverPanelFocusNode.context != null) {
              // Hand off focus to the Driver panel.
              controller.driverPanelFocusNode.requestFocus();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: ElevatedButton.icon(
            onPressed: () async {
              if (!controller.isEditingReturnBooking &&
                  controller.jourValue == 'R/N' &&
                  controller.pickupTwoWayController.text.isEmpty &&
                  controller.dropOffTwoWayController.text.isEmpty) {
                BotToast.showText(text: "Please chose waiting return");
                return;
              }
              bool success = await controller.dashBoardApiValidation(
                id: (controller.jobDetails == null ||
                        controller.cliJobHit == true ||
                        controller.isPickBooking ==
                            true) // <-- Yahan check add karein
                    ? null
                    : int.parse(controller.jobDetails!.id!),
              );
              if (success) {
                controller.refreshPostAllFields();
              }
            },
            icon: const Icon(Icons.home_outlined, size: 16),
            label: const Text('SAVE [HOME]'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _purple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              textStyle: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: _fsField),
            ),
          ),
        ),
      ),
    );
    if (isMobile) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Driver',
            style: TextStyle(fontSize: _fsLabel, color: Colors.black)),
        const SizedBox(height: 4),
        dd,
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: clear),
          const SizedBox(width: 10),
          Expanded(child: home),
        ]),
      ]);
    }
    return Row(children: [
      SizedBox(
        width: _sz(70),
        child: const Text('Driver',
            style: TextStyle(fontSize: _fsField, fontWeight: FontWeight.w600)),
      ),
      Expanded(child: dd),
      const SizedBox(width: 10),
      clear,
      const SizedBox(width: 8),
      home,
    ]);
  }

  // ────────── shared primitives
  Widget _sectionHeader(IconData icon, String title) => Row(children: [
        Icon(icon, size: 16, color: _purple),
        const SizedBox(width: 6),
        Text(title.toUpperCase(),
            style: const TextStyle(
                fontFamily: _kChromeFontFamily,
                color: _purple,
                fontWeight: FontWeight.w700,
                fontSize: _fsSection)),
      ]);

  Widget _grid(int cols, List<Widget> children) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += cols) {
      final slice = children.sublist(i, (i + cols).clamp(0, children.length));
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          for (var j = 0; j < slice.length; j++) ...[
            Expanded(child: slice[j]),
            if (j < slice.length - 1) const SizedBox(width: 12),
          ],
          for (var k = slice.length; k < cols; k++) ...[
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
          ],
        ]),
      ));
    }
    return Column(children: rows);
  }

  Widget _customerAutocompleteField(
    String label, {
    required int tab,
    required TextEditingController controller,
    required List<CustomerObject> customers,
    required ValueChanged<CustomerObject> onPicked,
    ValueChanged<String>? onChanged,
    IconData? prefix,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Text(label.toUpperCase(),
      //     style: const TextStyle(fontSize: _fsLabel, color: Colors.black)),
      const SizedBox(height: 4),
      FocusTraversalOrder(
        order: NumericFocusOrder(tab.toDouble()),
        child: CustomerModelAutocomplete(
          controller: controller,
          items: customers,
          onSelected: onPicked,
          onChanged: onChanged,
          decoration: _inputDecoration().copyWith(
            label: Text(
              label.toUpperCase(),
            ),
            labelStyle: _kLabelTextStyle,
            prefixIconConstraints:
                const BoxConstraints(minWidth: 28, minHeight: 0),
            prefixIcon: prefix != null
                ? Padding(
                    padding: const EdgeInsets.only(left: 8, right: 4),
                    child: Icon(prefix, size: 15, color: Colors.grey),
                  )
                : null,
          ),
        ),
      ),
    ]);
  }

  /// [onPicked] fires only when the user confirms a time in the dropdown, so
  /// the controller can tell a chosen time apart from the pre-filled "now".
  Widget _timeField(String label,
      {required num tab,
      required TextEditingController controller,
      VoidCallback? onPicked}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Text(label.toUpperCase(),
      //     style: const TextStyle(fontSize: _fsLabel, color: Colors.black)),
      // const SizedBox(height: 2),
      FocusTraversalOrder(
        order: NumericFocusOrder(tab.toDouble()),
        child: GlowFocus(
          child: TimePickerField(
            controller: controller,
            onChanged: onPicked == null ? null : (_) => onPicked(),
            textStyle: _kValueTextStyle,
            decoration: _inputDecoration().copyWith(
              label: Text(label.toUpperCase(), style: _kLabelTextStyle),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget luggageField(String label, IconData icon,
          TextEditingController controller, num tab) =>
      SizedBox(
        width: _sz(130),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 2),
          FocusTraversalOrder(
            order: NumericFocusOrder(tab.toDouble()),
            child: GlowFocus(
              child: TextField(
                controller: controller,
                style: _kValueTextStyle,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: false),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: _inputDecoration().copyWith(
                  label: Text(label, style: _kLabelTextStyle),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 26, minHeight: 0),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 6, right: 2),
                    child: Icon(icon, size: 13, color: Colors.grey),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );

  Widget _field(
    String label, {
    required num tab,
    IconData? prefix,
    VoidCallback? onPrefixTap,
    TextEditingController? controller,
    List<TextInputFormatter>? inputFormatters,
    bool isError = false, // New parameter
    ValueChanged<String>? onChanged, // New parameter
  }) {
    Widget? prefixWidget;
    if (prefix != null) {
      final iconPadding = Padding(
        padding: const EdgeInsets.only(left: 8, right: 4),
        child: Icon(prefix, size: 15, color: Colors.grey),
      );
      prefixWidget = onPrefixTap != null
          ? InkWell(
              onTap: onPrefixTap,
              borderRadius: BorderRadius.circular(4),
              child: iconPadding,
            )
          : iconPadding;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Text(label.toUpperCase(),
      //     style: const TextStyle(fontSize: _fsLabel, color: Colors.black)),
      // const SizedBox(height: 2),
      FocusTraversalOrder(
        order: NumericFocusOrder(tab.toDouble()),
        child: GlowFocus(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            // Listener added
            textCapitalization: TextCapitalization.characters,
            inputFormatters: inputFormatters ??
                [
                  UpperCaseTextFormatter(),
                ],
            style: _kValueTextStyle,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onPrefixTap?.call(),
            decoration: _inputDecoration().copyWith(
              label: Text(
                label.toUpperCase(),
              ),
              labelStyle: _kLabelTextStyle,
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 28, minHeight: 0),
              prefixIcon: prefixWidget,
              // Border handling for Red error indicator
              enabledBorder: isError
                  ? const OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.red, width: 2.0))
                  : null,
              focusedBorder: isError
                  ? const OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.red, width: 2.0))
                  : null,
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _dropdown<T>(
    String? label,
    T? value,
    List<T> items,
    ValueChanged<T?> onChanged,
    num tab, {
    String Function(T item)? itemLabel,
    String? hint,
    bool isExpanded = true,
    bool allowUnselect = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          // Text(label.toUpperCase(),
          //     style: const TextStyle(fontSize: _fsLabel, color: Colors.black)),
          // const SizedBox(height: 2),
        ],
        FocusTraversalOrder(
          order: NumericFocusOrder(tab.toDouble()),
          child: GlowFocus(
            child: _DropdownField<T>(
              value: value,
              items: items,
              onChanged: onChanged,
              isExpanded: isExpanded,
              labelText: (hint ?? label ?? '').toUpperCase(),
              itemLabel: itemLabel,
              allowUnselect: allowUnselect,
            ),
          ),
        ),
      ],
    );
  }

  Widget _quotationToggle() {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      // Last cell of the PAY BY / VEHICLE / DEPARTMENT row, so it sits just
      // after Department (21, or 36 in return mode). Previously orderless,
      // which parked it behind every numbered field.
      FocusTraversalOrder(
        order: NumericFocusOrder(_isReturnJourney ? 38.6 : 26.5),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter): () {
              controller.quotationSwitch.value = !controller.quotationSwitch.value;
            },
          },
          child: Focus(
            // The Switch itself is the Tab stop and handles Enter/Space.
            canRequestFocus: false,
            child: GlowFocus(
              radius: 20,
              child: Obx(() => Switch(
                    value: controller.quotationSwitch.value,
                    onChanged: (v) => controller.quotationSwitch.value = v,
                    activeColor: _purple,
                  )),
            ),
          ),
        ),
      ),
      const SizedBox(width: 4),
      Text('Quotation'.toUpperCase(),
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: _fsField)),
    ]);
  }

  InputDecoration _inputDecoration() => _kFieldDecoration();
}

// ════════════════════════════════════════════════════════════════════
// Focus-aware dropdown with unselect support (matches f3_alert.dart pattern)
// ════════════════════════════════════════════════════════════════════
class _DropdownField<T> extends StatefulWidget {
  const _DropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.labelText,
    this.itemLabel,
    this.isExpanded = true,
    this.allowUnselect = true,
  });

  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String labelText;
  final String Function(T item)? itemLabel;
  final bool isExpanded;
  final bool allowUnselect;

  @override
  State<_DropdownField<T>> createState() => _DropdownFieldState<T>();
}

class _DropdownFieldState<T> extends State<_DropdownField<T>> {
  /// Text size of the open menu's items — a step below the field value so a
  /// long list reads compact. The closed field keeps [_kValueTextStyle].
  static const _fsMenu = 11.0;

  final FocusNode _dropdownFocusNode = FocusNode();

  @override
  void dispose() {
    _dropdownFocusNode.dispose();
    super.dispose();
  }

  String _labelOf(T item) => widget.itemLabel?.call(item) ?? item.toString();

  List<T> get _uniqueItems {
    final list = <T>[];
    for (final item in widget.items) {
      if (!list.contains(item)) {
        list.add(item);
      }
    }
    return list;
  }

  T? get _effectiveValue {
    if (widget.value == null) return null;
    final items = _uniqueItems;
    final matches = items.where((e) => e == widget.value).toList();
    return matches.length == 1 ? matches.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final uniqueItems = _uniqueItems;
    final effectiveVal = _effectiveValue;

    return AnimatedBuilder(
      animation: _dropdownFocusNode,
      builder: (context, child) {
        final isFocused = _dropdownFocusNode.hasFocus;
        // The border, the focus tint and the label all come from the same
        // decoration the TextFields use, so a dropdown is indistinguishable
        // from the field beside it until it is opened.
        return InputDecorator(
          isFocused: isFocused,
          // Drives the label: parked inside the box while nothing is picked,
          // floated up onto the top edge once there is a value — exactly the
          // two states a TextField label has.
          isEmpty: effectiveVal == null,
          decoration: _kFieldDecoration().copyWith(
            label: Text(widget.labelText),
            labelStyle: _kLabelTextStyle,
            // A dense DropdownButton is 24px tall against a 12px field's ~16,
            // so the vertical padding drops by the difference to keep the two
            // controls the same overall height.
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T?>(
              focusNode: _dropdownFocusNode,
              focusColor: Colors.transparent,
              isDense: true,
              value: effectiveVal,
              // No hint: the label already owns the empty state, and a hint
              // would print the same words on top of it.
              hint: const SizedBox.shrink(),
              isExpanded: widget.isExpanded,
              icon: Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
              // Ambient style for the open menu. The closed field is styled
              // separately below.
              style: const TextStyle(
                fontSize: _fsMenu,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              // The closed field and the open menu are otherwise rendered from
              // the same DropdownMenuItem children, so bolding the picked value
              // through `style` would bold the whole list with it. This builder
              // is the only seam between the two: same order and length as
              // `items` (DropdownButton asserts it), value style on the real
              // entries, and nothing at all for the placeholder — that slot is
              // the empty state, which the floating label draws.
              // The Aligns are not decoration: DropdownButton wraps these in
              // a fixed-height SizedBox, and the DropdownMenuItems they stand
              // in for carry a centerStart Align of their own — without it the
              // closed value rides the top of the row instead of its middle.
              selectedItemBuilder: (context) => [
                if (widget.allowUnselect) const SizedBox.shrink(),
                ...uniqueItems.map((e) => Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _labelOf(e).toUpperCase(),
                          maxLines: 1,
                          softWrap: false,
                          style: _kValueTextStyle,
                        ),
                      ),
                    )),
              ],
              items: [
                // Placeholder item: allows the user to unselect / reset. It
                // keeps the label text so the menu says what clearing gives
                // you back.
                if (widget.allowUnselect)
                  DropdownMenuItem<T?>(
                    value: null,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.labelText,
                        style: TextStyle(
                          fontFamily: _kChromeFontFamily,
                          fontSize: _fsMenu,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                // Actual items
                ...uniqueItems.map((e) => DropdownMenuItem<T?>(
                      value: e,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _labelOf(e).toUpperCase(),
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(fontSize: _fsMenu),
                        ),
                      ),
                    )),
              ],
              onChanged: (T? newValue) {
                widget.onChanged(newValue);
              },
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Autocomplete: backed by AllAddressesModel (name + postcode + lat/lon)
// ════════════════════════════════════════════════════════════════════
class AddressModelAutocomplete extends StatefulWidget {
  const AddressModelAutocomplete({
    super.key,
    required this.controller,
    this.textStyle,
    required this.items,
    required this.decoration,
    this.onChanged,
    this.onSelected,
    this.onPickIndex,
    this.focusNode,
    this.fallbackFocusNode,
  });

  final TextEditingController controller;
  final List<AllAddressesModel> items;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;
  final ValueChanged<AllAddressesModel>? onSelected;
  final ValueChanged<int>? onPickIndex;

  /// Optional value text style; defaults to the dashboard form's own.
  final TextStyle? textStyle;

  /// Supplied by the parent when it needs to focus this field from the outside
  /// (F2 → PICKUP). Null means the field owns — and disposes — its own node.
  final FocusNode? focusNode;

  // Focus is redirected here instead of being dropped, so the CallbackShortcuts
  // (F7/F8/F9) ancestor stays in the focused chain after a pick / tap-outside.
  final FocusNode? fallbackFocusNode;

  @override
  State<AddressModelAutocomplete> createState() =>
      _AddressModelAutocompleteState();
}

class _AddressModelAutocompleteState extends State<AddressModelAutocomplete> {
  final _layerLink = LayerLink();
  late final FocusNode _focusNode = widget.focusNode ?? FocusNode();
  final _fieldKey = GlobalKey();
  OverlayEntry? _entry;
  List<AllAddressesModel> _filtered = const [];
  int _highlighted = -1;
  bool _userTyped = false;

  /// Set while [_pick] lets the callbacks write the chosen address into the
  /// controller (onPickIndex → tapSelect does the actual write), so the text
  /// listener does not mistake that write for fresh typing and re-open the
  /// panel over a field the user just finished with.
  bool _picking = false;

  /// Keeps one post-frame re-filter in flight at a time, since didUpdateWidget
  /// runs on every GetBuilder rebuild of the form, not just on new results.
  bool _refilterScheduled = false;
  late final ScrollController _scrollController;

  /// One key per suggestion row. Rows size to their text (one line, or two
  /// for a long address), so there is no fixed row height to compute a scroll
  /// offset from — arrow-key navigation scrolls the keyed row into view.
  List<GlobalKey> _rowKeys = const [];

  /// Direction of the last arrow-key move, so the highlighted row is kept
  /// visible at the edge it is moving towards.
  int _lastMoveDelta = 1;

  static String _display(AllAddressesModel a) {
    final n = a.name ?? '';
    final p = a.postcode ?? '';
    if (n.isEmpty) return p;
    if (p.isEmpty) return n;
    return '$n, $p';
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _focusNode.addListener(_onFocus);
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(covariant AddressModelAutocomplete oldWidget) {
    super.didUpdateWidget(oldWidget);
    // `items` is the controller's RxList, and getAddresses() refills it IN
    // PLACE (clear + addAll) — the reference never changes, so the old
    // `oldWidget.items != widget.items` guard was never true and backend
    // results that landed after the user stopped typing were never filtered
    // in. That is the whole failure for a search the debounce only fires once
    // for: the panel stayed on whatever the previous query had produced.
    // Re-filter on every parent rebuild while the panel is live instead; the
    // list is a page of search hits and the pass is O(n).
    if (!_userTyped || _refilterScheduled) return;
    _refilterScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refilterScheduled = false;
      if (!mounted || !_focusNode.hasFocus) return;
      // Late backend results arriving while the user navigates with the
      // arrow keys must NOT snap the highlight back to the top.
      _filter(widget.controller.text, preserveHighlight: true);
    });
  }

  @override
  void dispose() {
    _hide();
    _focusNode.removeListener(_onFocus);
    widget.controller.removeListener(_onText);
    // Only dispose a node we created — the parent owns the one it passed in.
    if (widget.focusNode == null) _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!_focusNode.hasFocus) _hide();
  }

  void _onText() {
    if (_picking || !_focusNode.hasFocus) return;
    final text = widget.controller.text.trim();
    if (text.isEmpty) {
      _userTyped = false;
      _hide();
      return;
    }
    _userTyped = true;
    _filter(widget.controller.text);
    _show();
  }

  void _filter(String q, {bool preserveHighlight = false}) {
    final query = q.trim().toLowerCase();
    // Remember the currently highlighted item so a list refresh can keep it.
    final AllAddressesModel? current = (preserveHighlight &&
            _highlighted >= 0 &&
            _highlighted < _filtered.length)
        ? _filtered[_highlighted]
        : null;

    if (query.isEmpty) {
      _filtered = const [];
    } else {
      // Token-wise, NOT a single substring: the backend answers "A H" with
      // rows like "ASDA, HIGH STREET", and `contains('a h')` dropped all of
      // them, so the panel said "No data" over a perfectly good response.
      _filtered = widget.items
          .where((a) => addressMatchesQuery(
                name: a.name,
                postcode: a.postcode,
                query: query,
              ))
          .toList();
    }

    if (_filtered.isEmpty) {
      _highlighted = -1;
    } else if (preserveHighlight) {
      final idx = current == null ? -1 : _filtered.indexOf(current);
      _highlighted =
          idx >= 0 ? idx : _highlighted.clamp(0, _filtered.length - 1);
    } else {
      _highlighted = 0;
    }
    _entry?.markNeedsBuild();
  }

  void _show() {
    if (_entry != null) return;
    _entry = OverlayEntry(builder: _buildPanel);
    Overlay.of(context).insert(_entry!);
  }

  void _hide() {
    _entry?.remove();
    _entry = null;
  }

  void _pick(AllAddressesModel a) {
    final text = _display(a);
    _userTyped = false;
    // onPickIndex (→ tapSelect) and onSelected both rewrite this controller,
    // so every write stays inside the guard.
    _picking = true;
    widget.controller.text = text;
    final idx = widget.items.indexOf(a);
    if (idx >= 0) widget.onPickIndex?.call(idx);
    widget.onSelected?.call(a);
    _picking = false;
    // Caret at the end of whatever text the callbacks settled on (tapSelect
    // writes its own "NAME POSTCODE" form, not _display's).
    widget.controller.selection =
        TextSelection.collapsed(offset: widget.controller.text.length);
    // Close the panel but KEEP keyboard focus on this field. Handing focus to
    // fallbackFocusNode (the form-root shortcut node, which is skipTraversal)
    // made the next Tab restart the traversal order from the first field.
    // F7/F8/F9 still work: this field is a descendant of CallbackShortcuts, so
    // key events bubble up from here just as they did from the root node.
    _hide();
    if (!_focusNode.hasFocus) _focusNode.requestFocus();
  }

  void _moveHighlight(int delta) {
    if (_filtered.isEmpty) return;
    final next = (_highlighted + delta).clamp(0, _filtered.length - 1);
    if (next == _highlighted) return;
    _lastMoveDelta = delta;
    _highlighted = next;
    _entry?.markNeedsBuild();
    _scrollHighlightedIntoView();
  }

  void _scrollHighlightedIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_highlighted < 0 || _highlighted >= _rowKeys.length) return;
      final rowContext = _rowKeys[_highlighted].currentContext;
      if (rowContext == null) return;
      // Scrolls only when the row is (partly) out of view, and just far
      // enough to show it at the edge it is moving towards. A short animation
      // instead of a jump so arrow-key navigation glides.
      Scrollable.ensureVisible(
        rowContext,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        alignmentPolicy: _lastMoveDelta > 0
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    // Only claim the arrows while the suggestion panel is actually open. With
    // it closed the event has to bubble up to the form root, which scrolls the
    // page — returning `handled` unconditionally swallowed it here and left
    // the PICKUP / DROP fields as the only ones that could not scroll.
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_entry == null) return KeyEventResult.ignored;
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_entry == null) return KeyEventResult.ignored;
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_entry != null &&
          _highlighted >= 0 &&
          _highlighted < _filtered.length) {
        _pick(_filtered[_highlighted]);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (_entry != null) {
        _hide();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Widget _buildPanel(BuildContext context) =>
      _withFormFont(context, _buildPanelContent(context));

  Widget _buildPanelContent(BuildContext context) {
    if (_rowKeys.length != _filtered.length) {
      _rowKeys = List.generate(_filtered.length, (_) => GlobalKey());
    }
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final width = box?.size.width ?? 280;
    final height = box?.size.height ?? 48;
    return Positioned(
      width: width,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: Offset(0, height + 4),
        child: TextFieldTapRegion(
          onTapOutside: (_) {
            if (widget.fallbackFocusNode != null) {
              widget.fallbackFocusNode!.requestFocus();
            } else {
              _focusNode.unfocus();
            }
          },
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: BoxConstraints(maxHeight: _sp(this.context, 260)),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('No data',
                          style: TextStyle(color: Colors.black, fontSize: 12)),
                    )
                  : Scrollbar(
                      controller: _scrollController,
                      // Only drawn when the list actually overflows the panel.
                      thumbVisibility: true,
                      // A plain Column rather than ListView.builder: rows size to
                      // their own text, and every row must be built so its key can
                      // be scrolled to. The list is one page of search hits, so
                      // building all of it is cheap.
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(_filtered.length, (i) {
                            final a = _filtered[i];
                            final active = _highlighted == i;
                            return MouseRegion(
                              key: _rowKeys[i],
                              cursor: SystemMouseCursors.click,
                              onEnter: (_) {
                                if (_highlighted == i) return;
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (!mounted) return;
                                  _highlighted = i;
                                  _entry?.markNeedsBuild();
                                });
                              },
                              child: InkWell(
                                canRequestFocus: false,
                                onTap: () => _pick(a),
                                child: Container(
                                  width: double.infinity,
                                  // No fixed height: a short address takes one line, a
                                  // long one wraps to a second, so short rows carry no
                                  // empty space.
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  color: active
                                      ? const Color(0xFFEEF2FF)
                                      : Colors.white,
                                  // Fixed font size for every row: long addresses wrap
                                  // onto a second line (ellipsis only past that) instead
                                  // of being scaled down.
                                  // The highlighted row is normal weight, the rest bold.
                                  child: Text(
                                    "${a.name} ${a.postcode}".toUpperCase(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: active
                                          ? FontWeight.w400
                                          : FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GlowFocus(
        child: Focus(
          // Key-handling only (arrows / Enter / Esc drive the suggestion
          // panel). The inner TextField owns the single Tab stop; a focusable
          // wrapper would add a phantom stop that swallows a Tab press and
          // where typing does nothing. Key events still bubble up to here.
          canRequestFocus: false,
          onKeyEvent: _handleKey,
          child: TextField(
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              UpperCaseTextFormatter(),
            ],
            key: _fieldKey,
            onChanged: widget.onChanged,
            controller: widget.controller,
            focusNode: _focusNode,
            // Single line with a smaller, tighter font so a full address fits
            // on one row; anything longer scrolls horizontally in the field.
            style: widget.textStyle ??
                _kValueTextStyle.copyWith(fontSize: 11, letterSpacing: 0.1),
            maxLines: 1,
            textInputAction: TextInputAction.done,
            keyboardType: TextInputType.text,
            // A single-line field unfocuses on Enter by default; keep focus here
            // as the old multiline field did (Enter still picks via _handleKey).
            onEditingComplete: () {},
            decoration: widget.decoration,
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// String-based autocomplete (kept for Mobile field)
// ════════════════════════════════════════════════════════════════════
class _StringAutocomplete extends StatefulWidget {
  const _StringAutocomplete({
    required this.controller,
    required this.suggestions,
    required this.decoration,
  }) : onChanged = null;
  final TextEditingController controller;
  final List<String> suggestions;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;

  @override
  State<_StringAutocomplete> createState() => _StringAutocompleteState();
}

class _StringAutocompleteState extends State<_StringAutocomplete> {
  final _layerLink = LayerLink();
  final _focusNode = FocusNode();
  final _fieldKey = GlobalKey();
  OverlayEntry? _entry;
  List<String> _filtered = const [];
  int _highlighted = -1;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _focusNode.addListener(_onFocus);
    widget.controller.addListener(_onText);
    _filtered = widget.suggestions;
  }

  @override
  void dispose() {
    _hide();
    _focusNode.removeListener(_onFocus);
    widget.controller.removeListener(_onText);
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focusNode.hasFocus) {
      _filter(widget.controller.text);
      _show();
    } else {
      _hide();
    }
  }

  void _onText() {
    _filter(widget.controller.text);
    if (_focusNode.hasFocus) _show();
  }

  void _filter(String q) {
    final query = q.trim().toLowerCase();
    _filtered = query.isEmpty
        ? widget.suggestions
        : widget.suggestions
            .where((s) => s.toLowerCase().contains(query))
            .toList();
    _highlighted = _filtered.isEmpty ? -1 : 0;
    _entry?.markNeedsBuild();
  }

  void _show() {
    if (_entry != null) return;
    _entry = OverlayEntry(builder: _buildPanel);
    Overlay.of(context).insert(_entry!);
  }

  void _hide() {
    _entry?.remove();
    _entry = null;
  }

  void _pick(String value) {
    widget.controller.text = value;
    widget.controller.selection = TextSelection.collapsed(offset: value.length);
    _focusNode.unfocus();
  }

  void _moveHighlight(int delta) {
    if (_filtered.isEmpty) return;
    final next = (_highlighted + delta).clamp(0, _filtered.length - 1);
    if (next == _highlighted) return;
    _highlighted = next;
    _entry?.markNeedsBuild();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_entry == null) _show();
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_entry == null) _show();
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_entry != null &&
          _highlighted >= 0 &&
          _highlighted < _filtered.length) {
        _pick(_filtered[_highlighted]);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (_entry != null) {
        _hide();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Widget _buildPanel(BuildContext context) =>
      _withFormFont(context, _buildPanelContent(context));

  Widget _buildPanelContent(BuildContext context) {
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final width = box?.size.width ?? 280;
    final height = box?.size.height ?? 48;
    return Positioned(
      width: width,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: Offset(0, height + 4),
        child: TapRegion(
          onTapOutside: (_) => _focusNode.unfocus(),
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: BoxConstraints(maxHeight: _sp(this.context, 220)),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('No matches',
                          style: TextStyle(color: Colors.black, fontSize: 12)),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final s = _filtered[i];
                        final active = _highlighted == i;
                        return MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) {
                            if (_highlighted == i) return;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) return;
                              _highlighted = i;
                              _entry?.markNeedsBuild();
                            });
                          },
                          child: InkWell(
                            canRequestFocus: false,
                            onTap: () => _pick(s),
                            child: Container(
                              width: double.infinity,
                              height: _sp(this.context, 34),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              color: active
                                  ? const Color(0xFFEEF2FF)
                                  : Colors.white,
                              alignment: Alignment.centerLeft,
                              child: Row(children: [
                                Icon(Icons.place_outlined,
                                    size: 14,
                                    color: active
                                        ? const Color(0xFF4F46E5)
                                        : Colors.grey),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(s,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: active
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        )),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GlowFocus(
        child: Focus(
          // Key-handling only (arrows / Enter / Esc drive the suggestion
          // panel). The inner TextField owns the single Tab stop; a focusable
          // wrapper would add a phantom stop that swallows a Tab press and
          // where typing does nothing. Key events still bubble up to here.
          canRequestFocus: false,
          onKeyEvent: _handleKey,
          child: TextField(
            key: _fieldKey,
            onChanged: widget.onChanged,
            controller: widget.controller,
            focusNode: _focusNode,
            style: _kValueTextStyle,
            maxLines: null,
            minLines: 1,
            textInputAction: TextInputAction.done,
            keyboardType: TextInputType.multiline,
            decoration: widget.decoration,
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Autocomplete: backed by CustomerObject (mobile + name + email)
// ════════════════════════════════════════════════════════════════════
class CustomerModelAutocomplete extends StatefulWidget {
  const CustomerModelAutocomplete({
    super.key,
    required this.controller,
    this.textStyle,
    required this.items,
    required this.decoration,
    this.onChanged,
    this.onSelected,
  });

  final TextEditingController controller;
  final List<CustomerObject> items;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;
  final ValueChanged<CustomerObject>? onSelected;

  /// Optional value text style; defaults to the dashboard form's own.
  final TextStyle? textStyle;

  @override
  State<CustomerModelAutocomplete> createState() =>
      _CustomerModelAutocompleteState();
}

class _CustomerModelAutocompleteState extends State<CustomerModelAutocomplete> {
  final _layerLink = LayerLink();
  final _focusNode = FocusNode();
  final _fieldKey = GlobalKey();
  OverlayEntry? _entry;
  List<CustomerObject> _filtered = const [];
  int _highlighted = -1;
  bool _userTyped = false;

  /// Set while [_pick] writes the chosen customer into the controllers, so the
  /// text listener does not mistake that write for fresh typing and re-open
  /// the panel over a field the user just finished with.
  bool _picking = false;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _focusNode.addListener(_onFocus);
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(covariant CustomerModelAutocomplete oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items && _userTyped) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_focusNode.hasFocus) return;
        // Late backend results arriving while the user navigates with the
        // arrow keys must NOT snap the highlight back to the top.
        _filter(widget.controller.text, preserveHighlight: true);
      });
    }
  }

  @override
  void dispose() {
    _hide();
    _focusNode.removeListener(_onFocus);
    widget.controller.removeListener(_onText);
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!_focusNode.hasFocus) _hide();
  }

  void _onText() {
    if (_picking || !_focusNode.hasFocus) return;
    final text = widget.controller.text.trim();
    if (text.isEmpty) {
      _userTyped = false;
      _hide();
      return;
    }
    _userTyped = true;
    _filter(widget.controller.text);
    _show();
  }

  void _filter(String q, {bool preserveHighlight = false}) {
    final query = q.trim().toLowerCase();
    // Remember the currently highlighted item so a list refresh can keep it.
    final CustomerObject? current = (preserveHighlight &&
            _highlighted >= 0 &&
            _highlighted < _filtered.length)
        ? _filtered[_highlighted]
        : null;

    if (query.isEmpty) {
      _filtered = const [];
    } else {
      _filtered = widget.items.where((c) {
        final n = (c.name ?? '').toLowerCase();
        final m = (c.mobile ?? '').toLowerCase();
        final e = (c.email ?? '').toLowerCase();
        return n.contains(query) || m.contains(query) || e.contains(query);
      }).toList();
    }

    if (_filtered.isEmpty) {
      _highlighted = -1;
    } else if (preserveHighlight) {
      final idx = current == null ? -1 : _filtered.indexOf(current);
      _highlighted =
          idx >= 0 ? idx : _highlighted.clamp(0, _filtered.length - 1);
    } else {
      _highlighted = 0;
    }
    _entry?.markNeedsBuild();
  }

  void _show() {
    if (_entry != null) return;
    _entry = OverlayEntry(builder: _buildPanel);
    Overlay.of(context).insert(_entry!);
  }

  void _hide() {
    _entry?.remove();
    _entry = null;
  }

  void _pick(CustomerObject c) {
    final text = c.mobile ?? '';
    _userTyped = false;
    // onSelected re-writes this same controller (plus name / email / tel), so
    // both writes stay inside the guard.
    _picking = true;
    widget.controller.text = text;
    widget.onSelected?.call(c);
    _picking = false;
    // Keep the caret at the end of the picked value.
    widget.controller.selection =
        TextSelection.collapsed(offset: widget.controller.text.length);
    // Close the panel but KEEP keyboard focus on this field. Unfocusing here
    // handed primary focus back to the enclosing scope, which made the next
    // Tab restart the form's traversal order from the first field instead of
    // continuing to the one after Mobile.
    _hide();
    if (!_focusNode.hasFocus) _focusNode.requestFocus();
  }

  void _moveHighlight(int delta) {
    if (_filtered.isEmpty) return;
    final next = (_highlighted + delta).clamp(0, _filtered.length - 1);
    if (next == _highlighted) return;
    _highlighted = next;
    _entry?.markNeedsBuild();
    _scrollHighlightedIntoView();
  }

  void _scrollHighlightedIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = _scrollController;
      if (!c.hasClients || _highlighted < 0) return;
      final itemHeight = _sp(context, 48.0);
      final panelHeight = _sp(context, 260.0);
      final itemTop = _highlighted * itemHeight;
      final itemBottom = itemTop + itemHeight;
      final viewTop = c.offset;
      final viewBottom = viewTop + panelHeight;
      final maxScroll = c.position.maxScrollExtent;
      if (itemTop < viewTop) {
        c.jumpTo(itemTop.clamp(0.0, maxScroll));
      } else if (itemBottom > viewBottom) {
        c.jumpTo((itemBottom - panelHeight).clamp(0.0, maxScroll));
      }
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    // Only claim the arrows while the suggestion panel is actually open, so a
    // closed Mobile field lets them bubble to the form root and scroll the
    // page like every other field.
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_entry == null) return KeyEventResult.ignored;
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_entry == null) return KeyEventResult.ignored;
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_entry != null &&
          _highlighted >= 0 &&
          _highlighted < _filtered.length) {
        _pick(_filtered[_highlighted]);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (_entry != null) {
        _hide();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Widget _buildPanel(BuildContext context) =>
      _withFormFont(context, _buildPanelContent(context));

  Widget _buildPanelContent(BuildContext context) {
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    // The panel is exactly as wide as the field it hangs off, like every other
    // suggestion panel on this form.
    final width = box?.size.width ?? 280;
    final height = box?.size.height ?? 48;
    return Positioned(
      width: width,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: Offset(0, height + 4),
        // TextFieldTapRegion (not a plain TapRegion): it joins the field's tap
        // group, so clicking a suggestion is NOT an "outside tap" for the
        // TextField. A plain TapRegion let EditableText's default
        // onTapOutside unfocus on pointer-down, which hid the panel before the
        // InkWell's onTap could fire — mouse picking silently did nothing
        // while the arrow keys (which never leave the field) worked.
        child: TextFieldTapRegion(
          onTapOutside: (_) => _focusNode.unfocus(),
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: BoxConstraints(maxHeight: _sp(this.context, 260)),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('No data',
                          style: TextStyle(color: Colors.black, fontSize: 12)),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final c = _filtered[i];
                        final active = _highlighted == i;
                        return MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) {
                            if (_highlighted == i) return;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) return;
                              _highlighted = i;
                              _entry?.markNeedsBuild();
                            });
                          },
                          child: InkWell(
                            canRequestFocus: false,
                            onTap: () => _pick(c),
                            child: Container(
                              width: double.infinity,
                              height: _sp(this.context, 48),
                              // 8/6 instead of 12/8: the panel is only as wide as
                              // the Mobile cell, so every pixel of chrome came
                              // straight out of the text.
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 6),
                              color: active
                                  ? const Color(0xFFEEF2FF)
                                  : Colors.white,
                              alignment: Alignment.centerLeft,
                              child: Row(children: [
                                Icon(Icons.person_outline,
                                    size: 14,
                                    color: active
                                        ? const Color(0xFF4F46E5)
                                        : Colors.grey),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // FittedBox, not ellipsis: the number and the
                                      // name are what the user picks by, so a row
                                      // too narrow for them shrinks the text to fit
                                      // instead of cutting it off. maxLines/softWrap
                                      // keep each on one line; nothing can overflow
                                      // once it is scaled, so no ellipsis is needed.
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          c.mobile ?? '',
                                          maxLines: 1,
                                          softWrap: false,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: active
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          c.name ?? '',
                                          maxLines: 1,
                                          softWrap: false,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GlowFocus(
        child: Focus(
          // Key-handling only (arrows / Enter / Esc drive the suggestion
          // panel). The inner TextField owns the single Tab stop; a focusable
          // wrapper would add a phantom stop that swallows a Tab press and
          // where typing does nothing. Key events still bubble up to here.
          canRequestFocus: false,
          onKeyEvent: _handleKey,
          child: TextField(
            key: _fieldKey,
            onChanged: widget.onChanged,
            controller: widget.controller,
            focusNode: _focusNode,
            style: widget.textStyle ?? _kValueTextStyle,
            keyboardType: TextInputType.phone,
            decoration: widget.decoration,
          ),
        ),
      ),
    );
  }
}
// ════════════════════════════════════════════════════════════════════
// The focus ring and the dropdown date field now live in the
// flutter_web_date_picker package (GlowFocus / WebDateField).
// ════════════════════════════════════════════════════════════════════
