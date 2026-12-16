// create_new_booking_form.dart
//
// A responsive booking / dispatch form for Flutter.
// Works on phone, iPad and web from a SINGLE layout definition.
//
// Responsive strategy:
//   * LayoutBuilder measures the available width.
//   * A breakpoint chooses a "base column count" (phone=1, tablet=2, desktop=4).
//   * Each field declares how many base columns it spans.
//   * A Wrap reflows the fields, so the same field list restacks automatically.
//
// The individual field widgets (address lookup, mobile lookup, dropdowns,
// date/time pickers, checkboxes, icon actions, ...) and the shared layout
// primitives (Density, Breakpoints, FormLayout, ResponsiveGrid, SectionCard,
// ...) live under booking_view/widgets/ — this file wires them together into
// the actual screen.
//
// Behaviour mirrors the dashboard booking form (auth/dashboard_form_widget.dart)
// field for field: every input reads and writes the same DashboardController
// fields, and every action (address pick, clear, swap, via, journey type,
// vehicle, fares, CLEAR, SAVE) runs the same controller calls — but on a
// DashboardController of this screen's OWN (see [_formTag]), so nothing typed
// here shows up on the dashboard form or the other way round.

import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/view/page_scroller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_date_picker/flutter_web_date_picker.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../alert/child_seats_alert.dart';
import '../../alert/extra_info_alert.dart';
import '../../alert/search_booking.dart';
import '../../alert/setting_dialog.dart';
import '../dashboard_view/Controller/dashboard_controller.dart';
import '../dashboard_view/booking_form_scope.dart';
import '../dashboard_view/dashboard/F8_widget_alert.dart';
import '../dashboard_view/dashboard/F9_widget_alert.dart';
import '../dashboard_view/dashboard/map_view_widget.dart';
import '../dashboard_view/models/account_darshboard_model.dart';
import '../dashboard_view/models/dashboard_model.dart';
import '../dashboard_view/widgets/via_location.dart';
import '../locations_view/Model/location_types_zoneModel.dart' show ZoneObject;
import '../locations_view/controller/locations_controller.dart';
import '../payment/controller/payment_controller.dart';
import '../main_appbar/components/mobile_shell.dart';
import 'widgets/booking_form_layout.dart';
import 'widgets/booking_form_parts.dart';
import 'widgets/labeled_address_field.dart';
import 'widgets/labeled_checkbox.dart';
import 'widgets/labeled_toggle.dart';
import 'widgets/labeled_date_picker.dart';
import 'widgets/labeled_dropdown.dart';
import 'widgets/labeled_icon_actions.dart';
import 'widgets/labeled_input.dart';
import 'widgets/labeled_mobile_field.dart';
import 'widgets/labeled_time_picker.dart';
import '../accounts/model/list_escort_model.dart' show Escorts;
import 'widgets/update_booking_parts.dart' show LabeledActionButton, UpdateFormPalette;

// ---------------------------------------------------------------------------
// Field borders — the same width and colour as the dashboard booking form
// (auth/dashboard_form_widget.dart `_kFieldDecoration`): a 1.0 grey outline at
// rest and a 2.0 indigo one on focus, 6px corners. Kept local to this screen
// so the update / edit forms that share [denseInputTheme] are unaffected.
// ---------------------------------------------------------------------------
final OutlineInputBorder _createFormIdleBorder = OutlineInputBorder(
  borderRadius: BorderRadius.circular(6),
  borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.7)),
);

final InputDecorationTheme _createFormInputTheme = denseInputTheme.copyWith(
  border: _createFormIdleBorder,
  enabledBorder: _createFormIdleBorder,
  disabledBorder: _createFormIdleBorder,
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(6),
    borderSide: const BorderSide(color: fieldFocusColor, width: 2),
  ),
);

// ---------------------------------------------------------------------------
// The screen itself.
// ---------------------------------------------------------------------------
class CreateNewBookingForm extends StatefulWidget {
  const CreateNewBookingForm({super.key});

  @override
  State<CreateNewBookingForm> createState() => _CreateNewBookingFormState();
}

class _CreateNewBookingFormState extends State<CreateNewBookingForm> {
  /// Tag this screen's private DashboardController is registered under.
  late final String _formTag;

  /// This screen's OWN form — a second DashboardController under [_formTag],
  /// as the edit screen does. Sharing the dashboard's permanent instance meant
  /// both screens edited the very same TextEditingControllers, so text typed
  /// on one appeared on the other. Created in initState and deleted in
  /// dispose, so every visit starts empty and leaving clears it.
  late final DashboardController controller;

  /// Keeps an untouched TIME showing the current time when the pickup
  /// switches to or from an airport.
  late final Worker _airportTimeWorker;

  // Same zone/location-type controller the dashboard form reads
  // locationtypezoneModel.zonesList from for its zone dropdowns.
  final LocationController _locationController =
      Get.isRegistered<LocationController>()
          ? Get.find<LocationController>()
          : Get.put(LocationController());
  final PaymentController _paymentController =
      Get.isRegistered<PaymentController>()
          ? Get.find<PaymentController>()
          : Get.put(PaymentController());

  @override
  void initState() {
    super.initState();
    _formTag = DashboardController.newEditFormTag(null);
    controller = Get.put(
      DashboardController(formTag: _formTag),
      tag: _formTag,
    );
    if (_locationController.locationtypezoneModel == null) {
      _locationController.getLocationTypeZone();
    }
    // TIME always shows the current time by default — an airport pickup
    // included (it used to be cleared there). A time the operator picked is
    // left alone.
    _airportTimeWorker = ever<bool>(controller.isAirportResponse, (_) {
      if (controller.pickUpTimePicked) return;
      if (controller.pickUpTimeController.text.isEmpty) {
        controller.pickUpTimeController.text =
            DateFormat('HH:mm').format(DateTime.now());
      }
    });
    // After the first frame: seeding ends in update(), which cannot run while
    // the route that pushed this screen is still building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _seedFromDashboard();
    });
  }

  /// Borrows the read-only lookups (dropdown lists, accounts, zone overlay)
  /// off the dashboard's instance instead of refetching them; everything the
  /// operator can change stays this screen's own.
  Future<void> _seedFromDashboard() async {
    final dashboard = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : null;
    if (dashboard != null) {
      if (dashboard.dashboardAllData == null) {
        await dashboard.dashboardData();
      }
      if (!mounted) return;
      controller.seedReferenceDataFrom(dashboard);
    } else if (controller.dashboardAllData == null) {
      await controller.dashboardData();
      if (!mounted) return;
    }

    // Ensure the default subsidiary is set if not already selected.
    if (controller.selectSubsidiariesValue == null &&
        (controller.dashboardAllData?.subsidiaries?.isNotEmpty ?? false)) {
      controller.selectSubsidiariesValue =
          controller.dashboardAllData!.subsidiaries!.first;
    }

    // Always ensure account data is loaded for this form's selected subsidiary.
    // If the account data is missing (e.g. cold start / new tab) or belongs
    // to a different subsidiary, fetch it directly for this controller.
    if (controller.selectSubsidiariesValue != null) {
      final subId = controller.selectSubsidiariesValue!.id;
      final existingAccounts = controller.dashboardAccountData?.accounts;
      final hasAccountsForSub = existingAccounts != null &&
          existingAccounts.isNotEmpty &&
          existingAccounts.every((a) => a.subsidiaryId == subId);

      if (!hasAccountsForSub) {
        await controller.getAccountData(subsidiariesId: subId);
        if (!mounted) return;
      }
    }

    if (controller.seeZoneOnMapModel == null) controller.seeZoneOnMapp();
    // The dashboard's list may still be loading (or have failed); fetch our own.
    if (controller.escortList.isEmpty) controller.fetchEscortList();
    
    // Check for mobile query parameter from URL (e.g. from call history pick)
    final fragmentUri = Uri.tryParse(Uri.base.fragment);
    final mobileParam = Uri.base.queryParameters['mobile'] ?? fragmentUri?.queryParameters['mobile'];
    if (mobileParam != null && mobileParam.isNotEmpty) {
      controller.mobileController.text = mobileParam;
      _onMobileSearch(mobileParam);
    }

    if (mounted) setState(() {});
    controller.update();
  }

  @override
  void dispose() {
    // Runs the instance's onClose, which disposes its text controllers — so
    // whatever was typed here is gone, and the dashboard form is untouched.
    _airportTimeWorker.dispose();
    Get.delete<DashboardController>(tag: _formTag);
    super.dispose();
  }

  // The zone list feeding all four zone dropdowns — empty until the fetch
  // above resolves, or while a fresh update-mode fetch is in flight, exactly
  // like the dashboard form's own guard around this same field.
  List<ZoneObject> get _zones =>
      _locationController.updateLocationValue.value == true ||
              _locationController.locationtypezoneModel == null
          ? []
          : (_locationController.locationtypezoneModel!.zonesList ?? []);

  // ---- Address search ------------------------------------------------------

  // Backed by controller.allAddressesData — the same list the dashboard form
  // feeds its PICK/DROP rows from, refreshed every time a search resolves.
  List<AddressSuggestion> get _addresses => controller.allAddressesData
      .map((a) =>
          AddressSuggestion(name: a.name ?? '', postcode: a.postcode ?? ''))
      .toList();

  /// Hands a picked suggestion to the controller by its index in
  /// allAddressesData — tapSelect() writes the address into whichever field
  /// the last search was for and places the marker / route / fare, exactly as
  /// the dashboard form's address rows do.
  void _onAddressPicked(AddressSuggestion a) {
    final i = controller.allAddressesData.indexWhere(
        (m) => m.name == a.name && (m.postcode ?? '') == a.postcode);
    if (i >= 0) controller.tapSelect(i);
  }

  /// Same as the dashboard rows: search as the user types, and run the row's
  /// clear handler when the field is emptied by hand.
  ValueChanged<String> _search(String fieldName, VoidCallback onEmptied) =>
      (value) {
        if (value.isEmpty) {
          onEmptied();
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          controller.dropDownShow.value = value.trim().isNotEmpty;
          controller.onChangeHandler(
              fieldName: fieldName, searchingText: value);
        });
      };

  /// Shared tail of the outbound PICK / DROP clear handlers.
  void _resetOutboundFares() {
    controller.dropDownShow.value = false;
    controller.suggestions.clear();
    controller.totalDistance.value = "0.00";
    controller.totalTimeDuration.value = "0 min";
    controller.fixedFare.value = "0";
    controller.returnFareValue = "0";
    controller.tempStoreViaMils = "0";
    controller.slugController.clear();
    controller.slugControllerReturn.clear();
    controller.tempStoreMils = null;
    controller.fetchRouteFromOSRM();
    controller.update();
  }

  void _clearPickup() {
    controller.polyLineMarkerInfo
        .removeWhere((e) => e.markerType == "PICKUP LOCATION");
    controller.markers.removeWhere((e) => e.type == "pickup");
    controller.pickupController.clear();
    controller.clearViaIfNoPickupAndDrop();
    _resetOutboundFares();
  }

  void _clearDrop() {
    controller.polyLineMarkerInfo
        .removeWhere((e) => e.markerType == "DROP LOCATION");
    controller.markers.removeWhere((e) => e.type == "dropOff");
    controller.dropOffController.clear();
    controller.clearViaIfNoPickupAndDrop();
    _resetOutboundFares();
  }

  void _clearReturnPickup() {
    controller.polyLineMarkerInfo
        .removeWhere((e) => e.markerType == "PICKUP TWO WAY LOCATION");
    controller.markers.removeWhere((e) => e.type == "pickup two way");
    controller.pickupTwoWayController.clear();
    controller.clearReturnViaIfNoPickupAndDrop();
    controller.selectAirportControllerReturn.clear();
    controller.arrivalReturnTimeController.clear();
    controller.isAirportResponseReturn.value = false;
    controller.dropDownShow.value = false;
    controller.fetchRouteFromOSRM();
    controller.update();
  }

  void _clearReturnDrop() {
    controller.polyLineMarkerInfo
        .removeWhere((e) => e.markerType == "DROP TWO WAY LOCATION");
    controller.markers.removeWhere(
        (e) => e.type == "dropOff two way" || e.type == "via with return");
    controller.dropOffTwoWayController.clear();
    controller.clearReturnViaIfNoPickupAndDrop();
    controller.dropDownShow.value = false;
    controller.fetchRouteFromOSRM();
    controller.update();
  }

  /// True when both PICK and DROP are filled in. Otherwise says so and returns
  /// false — the gate in front of MULTI RESERVATION, VEHICLES and VIA.
  /// trim(): a field holding only spaces is still empty.
  bool _requirePickupAndDrop() {
    if (controller.pickupController.text.trim().isEmpty ||
        controller.dropOffController.text.trim().isEmpty) {
      BotToast.showText(text: "Please Enter The Pickup And Drop Off Location.");
      return false;
    }
    return true;
  }

  /// The VIA tab and DROP's route button: the via-points dialog, outbound side.
  void _openVia() {
    if (!_requirePickupAndDrop()) return;
    showDialog(
        context: context,
        builder: (_) => ViaLocation(formController: controller));
  }

  /// R/DROP's route button: the same dialog, opened on the return side.
  void _openReturnVia() {
    if (controller.pickupTwoWayController.text.isEmpty) {
      BotToast.showText(
          text: "Please Enter The Pickup And Drop Off Location.");
      return;
    }
    controller.viaSelectionOneWay.value = false;
    showDialog(
        context: context,
        builder: (_) => ViaLocation(formController: controller));
  }

  // ---- Customer lookup -----------------------------------------------------

  // Backed by controller.customerPhoneNumber — the same lookup the dashboard
  // form's MOBILE field feeds its autocomplete from.
  List<CustomerSuggestion> get _customers =>
      (controller.customerPhoneNumber?.customerInfo ?? const [])
          .map((c) => CustomerSuggestion(
                mobile: c.mobile ?? '',
                name: c.name ?? '',
                email: c.email ?? '',
                telephone: c.telephone ?? '',
              ))
          .toList();

  void _onMobileSearch(String value) {
    if (value.trim().isEmpty) return;
    controller.onPhoneNoChangeHandler(
        fieldName: 'Phone Number', searchingText: value);
  }

  void _onCustomerPicked(CustomerSuggestion c) {
    setState(() {
      controller.mobileController.text = c.mobile;
      controller.nameController.text = c.name;
      controller.emailController.text = c.email;
      controller.telController.text = c.telephone;
    });
  }

  void _showPickBooking() {
    showDialog(
      context: context,
      builder: (_) => SearchBookingAlert(
        pickMobileNumber: controller.mobileController.text,
        pickName: controller.nameController.text,
        pickTeleNumber: controller.telController.text,
        formController: controller,
      ),
    );
  }

  // ---- Journey type --------------------------------------------------------

  /// True while the selected journey type has a return leg — the same test
  /// as the dashboard form's _isReturnJourney. Every R/ field is shown only
  /// then, so Tab never walks over inputs that cannot apply.
  bool get _hasReturn {
    if (controller.isEditingReturnBooking) return false;
    final j =
        controller.selectJourneyTypeValue?.journeyType?.toUpperCase().trim();
    return j == 'R/N' || j == 'RETURN';
  }

  void _onJourneyChanged(JourneyTypeObject? v) {
    // trim(): a field holding only spaces is still empty.
    if (controller.pickupController.text.trim().isEmpty ||
        controller.dropOffController.text.trim().isEmpty) {
      BotToast.showText(text: "Please select pickup and drop location first");
      // selectJourneyTypeValue is left untouched, so LabeledObjectDropdown
      // sees the pick was refused and puts the old journey type back.
      return;
    }
    setState(() {
      controller.dropDownShow.value = false;
      controller.selectJourneyTypeValue = v;
      switch ((v?.journeyType ?? '').trim().toLowerCase()) {
        case 'o/w':
          controller.jourValue = 'O/W';
          controller.changeJourneyFtn();
          break;
        case 'r/n':
          controller.jourValue = 'R/N';
          break;
        case 'w/r':
          controller.jourValue = 'W/R';
          controller.changeJourneyFtn();
          break;
        default:
          controller.jourValue = null;
      }
    });
    controller.getFaresCalculation();
  }

  /// [field] when the booking has a return leg, nothing when it does not.
  /// Returning a list lets it be spread straight into a grid's children.
  List<SpanField> _ifReturn(SpanField field) => _hasReturn ? [field] : const [];

  // ---- Vehicles ------------------------------------------------------------

  void _onVehicleChanged(DashboardVehicleTypeObject? v) {
    setState(() {
      controller.selectVehicleValue = v;
      // Same as the dashboard: take the vehicle's seat count, re-check it.
      if (v?.passengers != null) {
        controller.passController.text = v!.passengers.toString();
      }
      controller.validatePassengerLimit(controller.passController.text);
    });
    controller.getFaresCalculation();
  }

  void _onReturnVehicleChanged(DashboardVehicleTypeObject? v) {
    if (v == null) return;
    setState(() {
      controller.selectVehicleValueReturn = v;
      controller.dropDownShow.value = false;
    });
    controller.getFaresCalculation();
    controller.update();
  }

  // ESCORT / ORDER / BY are shown only for accounts that use them.
  bool get _showEscort => controller.selectAccountValue?.hasEscort == true;

  bool get _showOrder {
    final acc = controller.selectAccountValue;
    if (acc == null) return false;
    return acc.hasOrderNumber == true ||
        (acc.orderNumbers != null && acc.orderNumbers!.isNotEmpty);
  }

  bool get _showBookedBy => controller.selectAccountValue?.hasBookedBy == true;

  // ---- Actions -------------------------------------------------------------

  void _onSave() {
    if (!controller.isEditingReturnBooking &&
        controller.jourValue == 'R/N' &&
        controller.pickupTwoWayController.text.isEmpty &&
        controller.dropOffTwoWayController.text.isEmpty) {
      BotToast.showText(text: "Please chose waiting return");
      return;
    }
    controller.dashBoardApiValidation(
      id: (controller.jobDetails == null ||
              controller.cliJobHit == true ||
              controller.isPickBooking == true)
          ? null
          : int.parse(controller.jobDetails!.id!),
    );
  }

  String _fareText() {
    final f = double.tryParse(controller.fixedFare.value) ?? 0;
    return '£ ${f.toStringAsFixed(1)}';
  }

  /// FL / ARP pair shown under an address once its search came back as an
  /// airport (outbound or return).
  List<SpanField> _airportFields(bool visible,
          TextEditingController flight, TextEditingController arrival) =>
      visible
          ? [
              SpanField(LabeledInput('FL', controller: flight, uppercase: true),
                  span: 2),
              SpanField(LabeledInput('ARP', controller: arrival)),
            ]
          : const [];

  @override
  Widget build(BuildContext context) {
    // Everything below — the map above all — resolves the form from this
    // scope instead of a bare Get.find, so it follows THIS screen's instance.
    return BookingFormScope(
      controller: controller,
      // Same font family and sizes as the dashboard booking form.
      child: withBookingFormFont(context, _buildPage(context)),
    );
  }

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Theme(
          // Applied here so the compact field heights survive even if this
          // screen is embedded under someone else's MaterialApp.
          data: Theme.of(context)
              .copyWith(inputDecorationTheme: _createFormInputTheme),
          child: LayoutBuilder(
            builder: (context, constraints) => FormLayout(
              // Decided once, from the real screen width, for the whole form.
              inlineLabels: constraints.maxWidth >= Breakpoints.inlineLabel,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(10),
                child: Center(
                  // Cap the width on very large screens so the form doesn't
                  // stretch into an unusable full-bleed layout on big monitors.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: FocusTraversalGroup(
                      // Explicit order rather than geometry: a Wrap can place
                      // a short field (a checkbox) above a tall one, which is
                      // enough to confuse reading-order traversal.
                      policy: OrderedTraversalPolicy(
                        requestFocusCallback: smoothTraversalFocus,
                      ),
                      // Outer GetBuilder: zones (LocationController.update()).
                      // Inner: everything on DashboardController — address and
                      // customer search results, the dashboard lookup lists,
                      // and every update() the shared actions fire.
                      child: PageScrollWrapper(
                        child: GetBuilder<LocationController>(
                          builder: (_) => GetBuilder<DashboardController>(
                            // This screen's instance, not the dashboard's.
                            tag: _formTag,
                            builder: (controller) =>
                                controller.dashboardAllData == null
                                    ? const Padding(
                                        padding: EdgeInsets.all(40),
                                        child: Center(
                                            child:
                                                CircularProgressIndicator()),
                                      )
                                    : _form(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final data = controller.dashboardAllData!;
    final vehicles = data.vehicleTypes ?? const <DashboardVehicleTypeObject>[];
    final drivers = data.drivers ?? const <DashboardDriverObject>[];
    String driverLabel(DashboardDriverObject d) => d.name ?? '';
    String vehicleLabel(DashboardVehicleTypeObject v) => v.name ?? '';
    final isMobile = isMobileShell(context);
    final pickBookingButton = LabeledActionButton(
      text: 'PICK BOOKING',
      icon: Icons.search,
      onPressed: _showPickBooking,
      background: UpdateFormPalette.green,
      foreground: UpdateFormPalette.chip,
    );

    return Column(
      children: [
        isMobile ?SizedBox.shrink():TopTabs(tabs: [
          const TopTab('F2', 'BOOKING', active: true),
          TopTab('F8', '+ MULTI RESERVATION', onTap: () {
            if (_requirePickupAndDrop()) DashboardF8Alert.show(tag: _formTag);
          }),
          TopTab('F9', '+ VEHICLES', onTap: () {
            if (_requirePickupAndDrop()) DashboardF9Alert.show();
          }),
          TopTab('VIA', 'VIA (${controller.viaPoints.length})',
              onTap: _openVia),
        ]),
        const SizedBox(height: Density.cardGap),

        // ---- Booking header: source + sub ----
        SectionCard(
          child: ResponsiveGrid(
            orderBase: 100,
            children: [
              SpanField(HeaderTitle('BOOKING'), span: 2),
              SpanField(LabeledObjectDropdown<DashboardSubsidiaryObject>(
                'SUB',
                items: data.subsidiaries ?? const [],
                value: controller.selectSubsidiariesValue,
                itemLabel: (s) => s.name ?? '',
                allowUnselect: false,
                onChanged: (v) async {
                  if (v == null) return;
                  setState(() {
                    controller.selectSubsidiariesValue = v;
                    controller.selectAccountValue = null;
                    controller.selectDepartmentData = null;
                    controller.selectOrderValue = null;
                  });
                  await controller.getAccountData(subsidiariesId: v.id);
                  if (mounted) setState(() {});
                },
              )),
            ],
          ),
        ),

        // ---- Pick / Drop + contact ----
        SectionCard(
          child: ResponsiveGrid(
            orderBase: 200,
            children: [
              SpanField(
                  LabeledAddressField(
                    'PICK',
                    controller: controller.pickupController,
                    addresses: _addresses,
                    dotColor: Colors.green,
                    onSwap: controller.swapeToChangeLocation,
                    onSearch: _search('PICKUP LOCATION', _clearPickup),
                    isSearching: () => controller.addressSearchField.value == 'PICKUP LOCATION',
                    onPicked: _onAddressPicked,
                    onCleared: _clearPickup,
                  ),
                  span: 2),
              SpanField(LabeledZoneDropdown(
                'PICK ZONE',
                items: _zones,
                value: controller.dashboardZoneValue,
                onChanged: (v) {
                  setState(() => controller.dashboardZoneValue = v);
                  controller.getFaresCalculation();
                },
              )),
              SpanField(LabeledInput('PICKUP NOTES',
                  controller: controller.pickUpNoteController,
                  uppercase: true)),
              ..._airportFields(
                  controller.isAirportResponse.value,
                  controller.selectAirportController,
                  controller.arrivalTimeController),
              SpanField(
                  LabeledAddressField(
                    'DROP',
                    controller: controller.dropOffController,
                    addresses: _addresses,
                    dotColor: Colors.red,
                    onSwap: controller.swapeToChangeLocation,
                    onSearch: _search('DROP LOCATION', _clearDrop),
                    isSearching: () => controller.addressSearchField.value == 'DROP LOCATION',
                    onPicked: _onAddressPicked,
                    onCleared: _clearDrop,
                    extraAction: IconAction(
                        icon: Icons.route,
                        tooltip: 'Via locations',
                        onTap: _openVia),
                  ),
                  span: 2),
              SpanField(LabeledZoneDropdown(
                'DROP ZONE',
                items: _zones,
                value: controller.dashboardDZoneValue,
                onChanged: (v) {
                  setState(() => controller.dashboardDZoneValue = v);
                  controller.getFaresCalculation();
                },
              )),
              SpanField(LabeledInput('DROPOFF NOTES',
                  controller: controller.dropUpNoteController,
                  uppercase: true)),
              // Contact: one row of five on laptop / PC, stacked on phone.
              SpanField(
                  LabeledInput('NAME', controller: controller.nameController),
                  desktopPerRow: 5),
              SpanField(
                  LabeledInput('EMAIL',
                      controller: controller.emailController,
                      keyboardType: TextInputType.emailAddress),
                  desktopPerRow: 5),
              SpanField(
                  LabeledMobileField(
                    'MOBILE',
                    controller: controller.mobileController,
                    customers: _customers,
                    onSearch: _onMobileSearch,
                    onPicked: _onCustomerPicked,
                  ),
                  desktopPerRow: 5),
              SpanField(
                  LabeledInput('TEL',
                      controller: controller.telController,
                      keyboardType: TextInputType.phone),
                  desktopPerRow: 5),
              // Mobile: a 150px button at the start of its line, as before.
              // Web: the cell takes the row's last fifth like the four fields
              // beside it, and the same 150px button sits at its right edge —
              // the end of the row — instead of leaving a gap after it.
              SpanField(
                  widths: isMobile ? 150 : null,
                  isMobile
                      ? pickBookingButton
                      : Align(
                          alignment: Alignment.centerRight,
                          child:
                              SizedBox(width: 150, child: pickBookingButton),
                        ),
                  id: 'PICK BOOKING',
                  desktopPerRow: 5),
            ],
          ),
        ),

        // ---- Dates & times + return leg ----
        SectionCard(
          child: ResponsiveGrid(
            orderBase: 300,
            children: [
              SpanField(LabeledDatePicker(
                'DATE',
                value: controller.pickUpDate,
                onChanged: (d) => setState(() {
                  controller.pickUpDate = d;
                  controller.pickUpDatePicked = true;
                }),
              )),
              SpanField(LabeledTimePicker(
                'TIME',
                controller: controller.pickUpTimeController,
                onChanged: (_) => controller.pickUpTimePicked = true,
              )),
              // Everything below describes the return leg, so a journey type
              // without one drops the lot.
              ..._ifReturn(SpanField(LabeledDatePicker(
                'R/DATE',
                value: controller.pickUpDateReturn,
                onChanged: (d) => setState(() {
                  controller.pickUpDateReturn = d;
                  controller.pickUpDateReturnPicked = true;
                }),
              ))),
              ..._ifReturn(SpanField(LabeledTimePicker(
                'R/TIME',
                controller: controller.pickUpTimeControllerReturn,
                onChanged: (_) => controller.pickUpTimeReturnPicked = true,
              ))),
              ..._ifReturn(SpanField(
                  LabeledAddressField(
                    'R/PICK',
                    controller: controller.pickupTwoWayController,
                    addresses: _addresses,
                    dotColor: Colors.green,
                    onSwap: controller.swapeToChangeReturnLocation,
                    onSearch:
                        _search('PICKUP TWO WAY LOCATION', _clearReturnPickup),
                    isSearching: () => controller.addressSearchField.value == 'PICKUP TWO WAY LOCATION',
                    onPicked: _onAddressPicked,
                    onCleared: _clearReturnPickup,
                  ),
                  span: 2)),
              ..._ifReturn(SpanField(LabeledZoneDropdown(
                'R/PICK ZONE',
                items: _zones,
                value: _locationController.RNzoneValue,
                onChanged: (v) => setState(() {
                  controller.dashboardRNZoneValue = v;
                  _locationController.RNzoneValue = v;
                  controller.getFaresCalculation();
                }),
              ))),
              ..._ifReturn(SpanField(LabeledInput('R/PICK NOTES',
                  controller: controller.returnPickUpNoteController,
                  uppercase: true))),
              if (_hasReturn)
                ..._airportFields(
                    controller.isAirportResponseReturn.value,
                    controller.selectAirportControllerReturn,
                    controller.arrivalReturnTimeController),
              ..._ifReturn(SpanField(
                  LabeledAddressField(
                    'R/DROP',
                    controller: controller.dropOffTwoWayController,
                    addresses: _addresses,
                    dotColor: Colors.red,
                    onSwap: controller.swapeToChangeReturnLocation,
                    onSearch:
                        _search('DROP TWO WAY LOCATION', _clearReturnDrop),
                    isSearching: () => controller.addressSearchField.value == 'DROP TWO WAY LOCATION',
                    onPicked: _onAddressPicked,
                    onCleared: _clearReturnDrop,
                    extraAction: IconAction(
                        icon: Icons.route,
                        tooltip: 'Via locations',
                        onTap: _openReturnVia),
                  ),
                  span: 2)),
              ..._ifReturn(SpanField(LabeledZoneDropdown(
                'R/DROP ZONE',
                items: _zones,
                value: _locationController.RN1zoneValue,
                onChanged: (v) => setState(() {
                  controller.dashboardRN1ZoneValue = v;
                  _locationController.RN1zoneValue = v;
                  controller.getFaresCalculation();
                }),
              ))),
              ..._ifReturn(SpanField(LabeledInput('R/DROP NOTES',
                  controller: controller.returnDropUpNoteController,
                  uppercase: true))),
            ],
          ),
        ),

        // ---- Journey details ----
        SectionCard(
          child: ResponsiveGrid(
            orderBase: 400,
            children: [
              SpanField(LabeledInput('LEAD (MINS)',
                  controller: controller.minController,
                  keyboardType: TextInputType.number)),
              SpanField(LabeledObjectDropdown<JourneyTypeObject>(
                'JOUR',
                items: data.journeyTypes ?? const [],
                value: controller.selectJourneyTypeValue,
                // Shown in capitals (the API sends e.g. 'o/w'); display only —
                // the selected JourneyTypeObject itself is unchanged.
                itemLabel: (j) => (j.journeyType ?? '').toUpperCase(),
                onChanged: _onJourneyChanged,
                allowUnselect: false,
              )),
              SpanField(LabeledObjectDropdown<DashboardVehicleTypeObject>(
                'VEH',
                items: vehicles,
                value: controller.selectVehicleValue,
                itemLabel: vehicleLabel,
                onChanged: _onVehicleChanged,
                allowUnselect: false,
              )),
              ..._ifReturn(
                  SpanField(LabeledObjectDropdown<DashboardVehicleTypeObject>(
                'R/VEH',
                items: vehicles,
                value: controller.selectVehicleValueReturn,
                itemLabel: vehicleLabel,
                onChanged: _onReturnVehicleChanged,
                allowUnselect: false,
              ))),
              SpanField(LabeledObjectDropdown<DashboardAccountObject>(
                'ACC',
                key: ValueKey(
                    'acc_${controller.selectSubsidiariesValue?.id}_${controller.dashboardAccountData?.accounts?.length ?? 0}'),
                items: controller.dashboardAccountData?.accounts ?? const [],
                value: controller.selectAccountValue,
                itemLabel: (a) => a.name ?? '',
                hint: 'SELECT ACCOUNT',
                onChanged: (v) => setState(() {
                  controller.selectAccountValue = v;
                  controller.selectDepartmentData = null;
                  // Order numbers belong to the account, so a new account
                  // can't keep the old one's order.
                  controller.selectOrderValue = null;
                }),
              )),
              SpanField(LabeledObjectDropdown<DepartmentObject>(
                'DEPT',
                key: ValueKey(
                    'dept_${controller.selectAccountValue?.id}_${controller.selectAccountValue?.departments?.length ?? 0}'),
                items: controller.selectAccountValue?.departments ?? const [],
                value: controller.selectDepartmentData,
                itemLabel: (d) => d.name ?? '',
                hint: 'SELECT DEPARTMENT',
                onChanged: (v) => setState(() {
                  controller.selectDepartmentData = v;
                  controller.update();
                }),
              )),

              // ESCORT / ORDER / BY follow the selected account, as on the
              // dashboard form; all three are posted by postDashboardApi.
              ///todo
              if (_showEscort)
                SpanField(LabeledObjectDropdown<Escorts>(
                  'ESCORT',
                  items: controller.escortList,
                  value: controller.selectEscortValue,
                  itemLabel: (e) => (e.name ?? '').toUpperCase(),
                  hint: 'SELECT ESCORT',
                  onChanged: (v) =>
                      setState(() => controller.selectEscortValue = v),
                )),
              if (_showOrder)
                SpanField(LabeledObjectDropdown<dynamic>(
                  'ORDER',
                  items: controller.selectAccountValue?.orderNumbers ??
                      const [],
                  value: controller.selectOrderValue,
                  itemLabel: (p) => p is Map
                      ? (p['order_number']?.toString() ?? '')
                      : p.toString(),
                  hint: 'ORDER',
                  onChanged: (v) =>
                      setState(() => controller.selectOrderValue = v),
                )),
              if (_showBookedBy)
                SpanField(LabeledInput('BY',
                    controller: controller.bookedByController)),
              SpanField(Obx(() => LabeledInput(
                    'PASS',
                    controller: controller.passController,
                    keyboardType: TextInputType.number,
                    isError: controller.isPassengerError.value,
                    onChanged: controller.validatePassengerLimit,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                  )),
                  // Obx hides the LabelledField label the grid keys cells by.
                  id: 'PASS'),
              ///todo
              SpanField(LabeledInput('LUGG',
                  controller: controller.luggController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ])),
              SpanField(LabeledInput('SLGG',
                  controller: controller.sluggController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ])),
              // Fares and drivers, right after the luggage fields.
              SpanField(LabeledInput('FARE (£)',
                  controller: controller.slugController,
                  keyboardType: TextInputType.number)),
              ..._ifReturn(SpanField(LabeledInput('R/FARE (£)',
                  controller: controller.slugControllerReturn,
                  keyboardType: TextInputType.number))),
              SpanField(LabeledObjectDropdown<DashboardDriverObject>(
                'DRV',
                items: drivers,
                value: controller.selectDriverValue,
                itemLabel: driverLabel,
                hint: 'SELECT DRIVER',
                onChanged: (v) =>
                    setState(() => controller.selectDriverValue = v),
              )),
              ..._ifReturn(
                  SpanField(LabeledObjectDropdown<DashboardDriverObject>(
                'R/DRV',
                items: drivers,
                value: controller.selectDriverValueReturn,
                itemLabel: driverLabel,
                hint: 'SELECT DRIVER',
                onChanged: (v) =>
                    setState(() => controller.selectDriverValueReturn = v),
              ))),
            ],
          ),
        ),

        // ---- Payment + options ----
        SectionCard(
          child: ResponsiveGrid(
            orderBase: 500,
            children: [
              SpanField(LabeledObjectDropdown<PaymentTypeObject>(
                'PAY',
                items: data.paymentTypes ?? const [],
                value: controller.selectPaymentTypeValue,
                itemLabel: (p) => p.name ?? '',
                onChanged: (v) =>
                    setState(() => controller.selectPaymentTypeValue = v),
                allowUnselect: false,
              )),
              ..._ifReturn(SpanField(LabeledInput('R/LEAD (MINS)',
                  controller: controller.minControllerReturn,
                  keyboardType: TextInputType.number))),
              // Dashboard-style quotation switch bound to quotationSwitch.
              SpanField(
                  Obx(() => LabeledToggle('QUOTATION',
                      value: controller.quotationSwitch.value,
                      onChanged: (v) => controller.quotationSwitch.value = v)),
                  widths: 145,
                  id: 'QUOTATION'),
              SpanField(
                  Obx(() => LabeledCheckbox('SMS',
                      value: controller.smsCheckbox.value,
                      onChanged: (v) => controller.smsCheckbox.value = v)),
                  widths: 80,
                  id: 'SMS'),
              SpanField(
                  Obx(() => LabeledCheckbox('EMAIL',
                      value: controller.emailCheckbox.value,
                      onChanged: (v) => controller.emailCheckbox.value = v)),
                  widths: 80,
                  id: 'EMAIL'),
              // Same action icons as the dashboard booking form: show the
              // credit card payment link button when CREDIT is selected.
              () {
                final iconActions = <IconAction>[
                  if (controller.selectPaymentTypeValue?.name
                          ?.toUpperCase()
                          .contains('CREDIT') ==
                      true)
                    IconAction(
                      icon: Icons.credit_card,
                      tooltip: 'PAYMENT LINK',
                      onTap: () => _paymentController.openPaymentLinkAlert(
                        context,
                        controller,
                      ),
                    ),
                  IconAction(
                    icon: Icons.settings_suggest,
                    tooltip: 'SETTINGS',
                    onTap: () => showDialog(
                        context: context,
                        builder: (_) =>
                            SettingsDialog(formController: controller)),
                  ),
                  IconAction(
                    icon: Icons.attach_money,
                    tooltip: 'CHILD SEATS',
                    onTap: () => showDialog(
                        context: context,
                        builder: (_) =>
                            ChildSeatsAlert(formController: controller)),
                  ),
                  IconAction(
                    icon: Icons.sticky_note_2,
                    tooltip: 'EXTRA INFO',
                    onTap: () => showDialog(
                        context: context,
                        builder: (_) =>
                            ExtraInfoAlert(formController: controller)),
                  ),
                ];
                return SpanField(
                  LabeledIconActions(iconActions),
                  widths: LabeledIconActions.width(iconActions.length),
                  id: 'ICON_ACTIONS',
                );
              }(),
              ..._ifReturn(SpanField(
                  Obx(() => LabeledCheckbox('ADD RETURN FARE',
                      value: controller.addReturnFare.value,
                      onChanged: (v) => controller.addReturnFare.value = v)),
                  widths: 150,
                  id: 'ADD RETURN FARE')),
            ],
          ),
        ),

        // ---- Fares row + action buttons ----
        // Laptop / PC: ETA, JOURNEY, DISTANCE, T/FARES and CLEAR / SAVE share
        // one row. Below the desktop breakpoint the buttons keep their own
        // full-width row under the card, as before.
        LayoutBuilder(builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= Breakpoints.desktop;
          final stats = Obx(() => StatStrip(stats: [
                BookingStat(Icons.info_outline, 'ETA:',
                    '${controller.totalTimeDuration}'),
                // Hard-coded on the dashboard form as well.
                const BookingStat(
                    Icons.timer_outlined, 'JOURNEY:', '0.0 mins'),
                BookingStat(Icons.route, 'DISTANCE:',
                    '${controller.totalDistance}'),
                BookingStat(
                    Icons.payments_outlined, 'T/FARES:', _fareText()),
              ]));
          final buttons = ActionButtons(
            onClear: () {
              controller.refreshPostAllFields();
              if (controller.selectSubsidiariesValue != null) {
                controller.getAccountData(
                    subsidiariesId: controller.selectSubsidiariesValue!.id);
              }
              setState(() {});
            },
            onSave: _onSave,
          );
          return Column(children: [
        SectionCard(
          child: Column(
            children: [
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: stats),
                    const SizedBox(width: Density.gridSpacing),
                    // Half the bar, matching the two grid columns below.
                    SizedBox(width: constraints.maxWidth / 2, child: buttons),
                  ],
                )
              else
                stats,
            ],
          ),
        ),

        if (!isDesktop) buttons,
          ]);
        }),

        // ---- Map (same widget as the dashboard) ----
        // Fixed height because the form scrolls, same as craate_booking.dart.
        SizedBox(
          // Three quarters of the screen (was ~48%, Get.height / 2.1).
          height: Get.height * 0.75,
          child: MapViewWidget(createBooking: true),
        ),
      ],
    );
  }
}