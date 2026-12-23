import 'dart:convert';

import 'package:dashboard_new1/component/time_duration_method.dart';
import 'package:dashboard_new1/view/vehicles_view/create_vehicle_types.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:latlong2/latlong.dart';
import '../utils/new_window.dart';
import '../view/auth/edit_jobs.dart';
import '../view/auth/new_login_screen.dart';
import '../view/auth/receipt_details.dart';
import '../view/booking_routes_screen.dart';
import '../view/booking_view/complete_bookingview.dart';
import '../view/booking_view/create_new_booking_form.dart';
import '../view/customer/add_customerScreen.dart';
import '../view/customer/create_complaint.dart';
import '../view/customer/create_lost_propertyScreen.dart';
import '../view/dashboard_view/Controller/dashboard_controller.dart';
import '../view/dashboard_view/utils/booking_routes_window.dart';
import '../view/dashboard_view/widgets/view_drivers_map.dart';
import '../view/drivers_view/driver/bulk_drivers/bulk_driver_preview.dart';
import '../view/drivers_view/driver/driver_commission/driver_commission_preview_screen.dart';
import '../view/drivers_view/driver/driver_commission/driver_rent_preview_screen.dart';
import '../view/drivers_view/model/update_driver_commission_model.dart' show UpdateDriverCommissionByIdModel;
import '../view/drivers_view/model/update_driver_rent_model.dart' show DriverRentByIdModel;
import '../view/invoices/account_invoices/account_invoice_preview_screen.dart';
import '../view/invoices/customer_invoices/customer_invoice_view_screen.dart';
import '../view/invoices/model/update_account_invoice_model.dart'
    show UpdateInvoiceByIdModel;
import '../view/invoices/model/update_customer_invoice_model.dart'
    show CustomerInvoiceByIdModel;
import '../view/Audit_Report/booking_audit_report.dart';
import '../view/drivers_view/driver/create_driver_form/Aduit_report_screen.dart';
import '../view/main_appbar/components/callHistory_pdf.dart';
import '../view/main_appbar/main_appbar.dart';
import '../view/setting/model/call_logs_by_status_model.dart';
import '../view/reports/driver_booking_view/booking_view_screen.dart';
import '../view/reports/driver_booking_view/model/booking_list_model.dart';
import '../view/reports/driver_reports_view/driver_login_view_screen.dart';
import '../view/reports/driver_reports_view/driver_logs_view_screen.dart';
import '../view/reports/driver_reports_view/models/list_driver_logs_model.dart';
import '../view/reports/driver_reports_view/models/list_driver_report_login_model.dart';
import '../view/reports/employee_reports_view/activity_model.dart';
import '../view/reports/employee_reports_view/employee_activity_view_screen.dart';
import '../view/reports/income_report_view/company_income_view.dart';
import '../view/reports/income_report_view/income_view_screen.dart';
import '../view/reports/income_report_view/model/company_income_model.dart';
import '../view/reports/income_report_view/model/income_model.dart';
import '../view/reports/pco_view/pco_view_screen.dart';
import '../view/setting/wallboard_screen.dart';
part 'app_routes.dart';

class AppPages {
  AppPages._();
  static const initial = Routes.loginScreen;

  /// Where an unmatched route name lands.
  ///
  /// GetX force-unwraps the matched page (`PageRedirect.page()`), so a name
  /// that matches nothing in [routes] throws "Unexpected null value" instead
  /// of showing anything. Under `PathUrlStrategy` that is a real path: Flutter
  /// prefers the browser's current path over [GetMaterialApp.initialRoute]
  /// whenever it is not '/', so a hot restart, a manual refresh or a pasted
  /// link on a path this table doesn't list would crash the app at startup.
  /// Falling back to the same screen a cold start shows keeps that survivable.
  static final unknownRoute = GetPage(
    name: '/NotFound',
    page: () => NewLoginScreen(),
  );

  static final routes = [
    GetPage(
      name: _Paths.myHomePage,
      page: () => MyHomePage(),
    ),
    GetPage(
      name: _Paths.loginScreen,
      page: () => NewLoginScreen(),
    ),
    GetPage(
      name: _Paths.completeBookingsScreen,
      page: () => CompleteBookingsScreen(),
      // binding: DashBoardBindings(),
    ),
    GetPage(
      name: _Paths.editJobs,
      // The booking id rides in the route ("/EditJobs?id=1667") rather than in
      // a constructor argument, so the screen can be rebuilt from its name 
      // alone. That is what lets a hot restart or a browser reload come back
      // to the booking that was open instead of dropping to the login screen —
      // a `Get.to(EditJobsWidget(...))` page has no name to come back to.
      page: () => EditJobsWidget(
        booking: EditJobDetails(id: 1684/*int.tryParse(Get.parameters['id'] ?? '')*/),
        // booking: EditJobDetails(id: int.tryParse(Get.parameters['id'] ?? '')),
      ),
      binding: DashBoardBindings(),
    ),
    // Opened in a new browser tab from BOOKINGS > CREATE BOOKINGS. The form
    // creates its own DashboardController and loads the dashboard data itself
    // when the tab has no dashboard, so it needs no binding.
    GetPage(
      name: _Paths.createBooking,
      page: () => const CreateNewBookingForm(),
    ),
    GetPage(
      name: _Paths.CustomerFormScreen,
      page: () => CustomerFormScreen(),
    ),
    GetPage(
      name: _Paths.bookingRoutes,
      page: () {
        final fragQuery =
            Uri.tryParse(Uri.base.fragment)?.queryParameters ?? const {};
        final q = <String, String>{
          ...Uri.base.queryParameters,
          ...fragQuery,
          for (final entry in Get.parameters.entries)
            if (entry.value != null) entry.key: entry.value!,
        };
        double? d(String k) => double.tryParse(q[k] ?? '');
        int? n(String k) => int.tryParse(q[k] ?? '');
        String? s(String k) {
          final v = q[k];
          return (v != null && v.trim().isNotEmpty) ? v : null;
        }
        final plat = d('plat'), plng = d('plng'), dlat = d('dlat'), dlng = d('dlng');
        final pickupAddress = q['pickup'];
        final dropoffAddress = q['drop'];
        return BookingRoutesScreen(
          pickupLatLng: plat != null && plng != null ? LatLng(plat, plng) : null,
          dropoffLatLng: dlat != null && dlng != null ? LatLng(dlat, dlng) : null,
          pickupAddress: pickupAddress,
          dropoffAddress: dropoffAddress,
          fareCalculator: (miles, minutes) async {
            final now = DateTime.now();
            final raw = await getFares(
              silent: true,
              journeyTypeId: n('jtid'),
              pickup: pickupAddress,
              dropOff: dropoffAddress,
              miles: miles.toStringAsFixed(2),
              pickUpPlotId: n('pplot'),
              dropoffPlotId: n('dplot'),
              pickupDate: s('pdate') ?? '${now.year}-${now.month}-${now.day}',
              pickupTime: s('ptime') ?? '',
              vehicleTypeId: n('vtid'),
              congestionCharges: s('cong'),
              partingCharges: s('park'),
              meetGreet: s('meet'),
              waitingCharges: s('wait'),
              extraDropCharges: s('edrop'),
              creditCardCharges: s('cc'),
              companyPrice: s('cprice'),
              isOneWay: true,
            );
            try {
              final decoded = jsonDecode(raw);
              if (decoded is Map) {
                final total =
                    double.tryParse(decoded['total_fare']?.toString() ?? '') ??
                        0.0;
                final base =
                    double.tryParse(decoded['fare']?.toString() ?? '') ?? total;
                return (totalFare: total, baseFare: base);
              }
            } catch (_) {}
            return (totalFare: 0.0, baseFare: 0.0);
          },
          onRouteSelected: postSelectedRoute,
        );
      },
    ),
    GetPage(
      name: _Paths.viewDriversMap,
      page: () => ViewDriversMap(),
    ),
    GetPage(
      name: _Paths.createVehicle,
      page: () => CreateVehicleTypes(),
    ),
    GetPage(
      name: _Paths.createComplaint,
      page: () => CreateComplaint(),
    ),
    GetPage(
      name: _Paths.lostProperty,
      page: () => LostPropertyScreen(),
    ),
    GetPage(
      name: _Paths.receiptDetails,
      page: () => BookingReceiptScreen(),
    ),
    GetPage(
        name: _Paths.wallboardScreen,
        page: () => WallboardScreen()),
    // Opened in its own window with openScreenInNewWindow(), which hands the
    // invoice over through storage — the new window has no controller.
    GetPage(
      name: _Paths.customerInvoiceView,
      page: () => NewWindowScreen<CustomerInvoiceByIdModel>(
        fromJson: CustomerInvoiceByIdModel.fromJson,
        builder: (context, data) =>
            CustomerInvoiceViewScreen(invoice: data.customerInvoice),
      ),
    ),
    GetPage(
      name: _Paths.accountInvoiceView,
      page: () => NewWindowScreen<UpdateInvoiceByIdModel>(
        fromJson: UpdateInvoiceByIdModel.fromJson,
        builder: (context, data) => AccountInvoiceViewScreen(
            invoice: data.accountInvoice?.accountInvoice),
      ),
    ),
    GetPage(
      name: _Paths.driverCommissionView,
      page: () => NewWindowScreen<UpdateDriverCommissionByIdModel>(
        fromJson: UpdateDriverCommissionByIdModel.fromJson,
        builder: (context, data) =>
            DriverCommissionViewScreen(commission: data.driverCommission),
      ),
    ),
    GetPage(
      name: _Paths.driverRentView,
      page: () => NewWindowScreen<DriverRentByIdModel>(
        fromJson: DriverRentByIdModel.fromJson,
        builder: (context, data) =>
            DriverRentViewScreen(rent: data.driverRent),
      ),
    ),
    GetPage(
      name: _Paths.bookingAuditReport,
      page: () {
        final id = int.tryParse(Get.parameters['booking_id'] ?? '') ?? 0;
        return BookingAuditReportScreen(bookingId: id);
      },
    ),
    GetPage(
      name: _Paths.driverAuditReport,
      page: () {
        final id =
            Get.parameters['id'] ?? Get.parameters['driver_id'] ?? '';
        return AuditReportScreen(driverId: id);
      },
    ),

    GetPage(
      name: _Paths.pcoView,
      page: () => NewWindowScreen<PcoViewData>(
        fromJson: PcoViewData.fromJson,
        builder: (context, data) =>
            PcoViewScreen(pcoData: data),
      ),
    ),
    GetPage(
      name: _Paths.driverLoginView,
      page: () => NewWindowScreen<DriverLoginReportListModel>(
        fromJson: DriverLoginReportListModel.fromJson,
        builder: (context, data) => DriverLoginReportContent(
          shiftHistories: data.driverShiftHistories,
        ),
      ),
    ),
    GetPage(
      name: _Paths.driverLogsView,
      page: () => NewWindowScreen<DriverLogsReportListModel>(
        fromJson: DriverLogsReportListModel.fromJson,
        builder: (context, data) => DriverLogsReportContent(
          logsBooking: data.bookings,
        ),
      ),
    ),
    GetPage(
      name: _Paths.bookingReportView,
      page: () => NewWindowScreen<BookingStatisticsModel>(
        fromJson: BookingStatisticsModel.fromJson,
        builder: (context, data) => AllBookingReportContent(
          bookingData: data.data,
        ),
      ),
    ),
    GetPage(
      name: _Paths.employeeView,
      page: () => NewWindowScreen<EmployeeReportModel>(
        fromJson: EmployeeReportModel.fromJson,
        builder: (context, data) => EmployeeActivityReportContent(
          shiftHistories: data.employeeShiftHistory,
        ),
      ),
    ),
    GetPage(
      name: _Paths.incomeView,
      page: () => NewWindowScreen<IncomeModel>(
        fromJson: IncomeModel.fromJson,
        builder: (context, data) => IncomeReportContent(
          bookings: data.bookings,
        ),
      ),
    ),
    GetPage(
      name: _Paths.companyIncomeView,
      page: () => NewWindowScreen<CompanyIncomeModel>(
        fromJson: CompanyIncomeModel.fromJson,
        builder: (context, data) => CompanyIncomeContent(
          companyDataList: data.data,
        ),
      ),
    ),
    GetPage(
      name: _Paths.bulkDriverView,
      page: () => NewWindowScreen<Map<String, dynamic>>(
        fromJson: (json) => json,
        builder: (context, data) => BulkDriverPreviewScreen(data: data),
      ),
    ),
    GetPage(
      name: _Paths.callLogsView,
      page: () => NewWindowScreen<CallLogsByStatusModel>(
        fromJson: CallLogsByStatusModel.fromJson,
        builder: (context, data) => CallHistoryViewScreen(
          callLogs: data.callLogs,
          totalCount: data.count,
        ),
      ),
    ),
  ];
}





class AuthMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final token = GetStorage().read('token');

    if (token == null) {
      return const RouteSettings(name: Routes.loginScreen);
    }
    return null;
  }

}
