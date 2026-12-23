part of 'app_pages.dart';

abstract class Routes {
  Routes._();
  static const myHomePage = _Paths.myHomePage;
  static const loginScreen = _Paths.loginScreen;
  static const createBooking = _Paths.createBooking;
  static const viewDriversMap = _Paths.viewDriversMap;
  static const bookingRoutes = _Paths.bookingRoutes;
  static const createVehicle = _Paths.createVehicle;
  static const ResponsivePassengerScreen = _Paths.ResponsivePassengerScreen;
  static const completeBookingsScreen = _Paths.completeBookingsScreen;
  static const CustomerFormScreen = _Paths.CustomerFormScreen;
  static const updateBooking = _Paths.updateBooking;
  static const editJobs = _Paths.editJobs;
  static const createComplaint = _Paths.createComplaint;
  static const lostProperty = _Paths.lostProperty;
  static const receiptDetails = _Paths.receiptDetails;
  static const wallboardScreen = _Paths.wallboardScreen;
  static const customerInvoiceView = _Paths.customerInvoiceView;
  static const accountInvoiceView = _Paths.accountInvoiceView;
  static const driverCommissionView = _Paths.driverCommissionView;
  static const driverRentView = _Paths.driverRentView;
  static const bookingAuditReport = _Paths.bookingAuditReport;
  static const driverAuditReport = _Paths.driverAuditReport;
  static const pcoView = _Paths.pcoView;
  static const driverLoginView = _Paths.driverLoginView;
  static const driverLogsView = _Paths.driverLogsView;
  static const bookingReportView = _Paths.bookingReportView;
  static const employeeView = _Paths.employeeView;
  static const incomeView = _Paths.incomeView;
  static const companyIncomeView = _Paths.companyIncomeView;
  static const bulkDriverView = _Paths.bulkDriverView;
  static const callLogsView = _Paths.callLogsView;
}

abstract class _Paths {
  static const myHomePage = '/MyHomePage';
  static const loginScreen = '/LoginScreen';
  static const createBooking = '/CreateBooking';
  static const updateBooking = '/UpdateBooking';
  static const editJobs = '/EditJobs';
  static const viewDriversMap = '/ViewDriversMap';
  static const bookingRoutes = '/BookingRoutes';
  static const createVehicle = '/ViewDriversMap';
  static const ResponsivePassengerScreen = '/ResponsivePassengerScreen';
  static const completeBookingsScreen = '/CompleteBookingsScreen';
  static const CustomerFormScreen = '/CustomerFormScreen';
  static const createComplaint = '/CreateComplaint';
  static const lostProperty = '/LostProperty';
  static const receiptDetails = '/view/receipt';
  static const wallboardScreen = '/Wallboard';
  static const customerInvoiceView = '/view/customerInvoice';
  static const accountInvoiceView = '/view/accountInvoice';
  static const driverCommissionView = '/view/driverCommission';
  static const driverRentView = '/view/driverRent';
  static const bookingAuditReport = '/view/bookingAudit';
  static const driverAuditReport = '/view/driver_audit_report';
  static const pcoView = '/view/pco';
  static const driverLoginView = '/view/driverLoginReport';
  static const driverLogsView = '/view/driverLogReport';
  static const bookingReportView = '/view/bookingReport';
  static const employeeView = '/view/employeeReport';
  static const incomeView = '/view/incomeReport';
  static const companyIncomeView = '/view/companyIncomeReport';
  static const bulkDriverView = '/view/bulkDriver';
  static const callLogsView = '/view/callLogs';
}