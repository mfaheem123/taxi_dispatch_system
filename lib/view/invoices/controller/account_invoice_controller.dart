import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_connect/http/src/multipart/form_data.dart' as dio;
import 'dart:html' as html;
import '../../../component/networks/api.dart';
import '../../../component/text_widget.dart';
import '../../administration/model/list_subsDiary.dart';
import '../../administration/model/user_model.dart';
import '../../dashboard_view/models/account_darshboard_model.dart';
import '../../setting/model/get_document_number_model.dart';
import '../model/account_invoice_booking_model.dart' hide Employee;
import '../model/account_pre_inv_filter_model.dart' hide Employee;
import '../model/list_of_account_invoice_model.dart';
import '../model/update_account_invoice_model.dart' hide Account, Subsidiary, Booking;

bool isPreAccountInvoiceType(String? invoiceType) =>
    invoiceType?.trim().toUpperCase() == "PRE";

String accountInvoiceTitle(String? invoiceType) =>
    isPreAccountInvoiceType(invoiceType)
        ? AppText.accountPreInvoice
        : AppText.accountInvoice;

class InvoiceController extends GetxController {
  /// ==============================================Create Account Invoice ====================================================

  String? invoiceDateController =
      "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
  String? invoiceDueDateController =
      "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";

  bool isFilterApplied = false;
  List selectedCreateBookingIds = [];
  bool isAllSelected = false;

  final orderNumber = TextEditingController();

  // Invoice Number
  GetDocumentNumberModel? documentNumberModel;
  bool isDocumentNumber = false;

  getAccInvoiceNumber({bool showLoading = true}) async {
    if (showLoading) {
      isDocumentNumber = true;
      update();
    }

    var response = await Api().get("document/document_numbers/get", sendCompanyId: true);
    if (response.statusCode == 200) {
      documentNumberModel = GetDocumentNumberModel.fromJson(response.data);
    }
    isDocumentNumber = false;
    update();
  }

  // ============ Subsidiary
  SubsDiaryModel? subsDiaryModel;
  Subsidiaries? subsidiaries;
  bool isSubsidiary = false;

  getSubsidiary() async {
    isSubsidiary = true;
    try {
      var response = await Api().get("subsidiaries/get", sendCompanyId: true);
      if (response != null && response.statusCode == 200) {
        subsDiaryModel = SubsDiaryModel.fromJson(response.data);
      }
    } catch (e) {
      print("Error in getSubsidiary: $e");
    } finally {
      isSubsidiary = false;
      update();
    }
  }

  // ======================= Account ===============
  DashboardAccountModel? dashboardAccountData;
  DashboardAccountObject? selectAccountValue;
  DepartmentObject? selectDepartmentData;
  String? selectOrderNumber;

  getAccountData({subsidiariesId}) async {
    if (subsidiariesId == null) {
      selectDepartmentData = null;
      selectAccountValue = null;
      dashboardAccountData = null;
      update();
      return;
    }
    try {
      var response = await Api().get("accounts/subsidiary/$subsidiariesId", sendCompanyId: true,);
      if (response != null && response.statusCode == 200) {
        selectDepartmentData = null;
        selectAccountValue = null;
        dashboardAccountData = DashboardAccountModel.fromJson(response.data);
        update();
      }
    } catch (e) {
      print("Error in getAccountData: $e");
    }
  }

  /// account invoice dates
  String fromDate = "";
  String toDate = "";

  void resolveDefaultDates({required bool isPreInvoice}) {
    final now = DateTime.now();

    if (fromDate.isEmpty) {
      final defaultFrom = isPreInvoice
          ? now.add(const Duration(days: 1))
          : now.subtract(const Duration(days: 7));
      fromDate = defaultFrom.toIso8601String().split("T").first;
    }

    if (toDate.isEmpty) {
      final defaultTo = isPreInvoice
          ? now.add(const Duration(days: 7))
          : now;
      toDate = defaultTo.toIso8601String().split("T").first;
    }
  }

  // ================ Pre Invoice Filter Button ====================

  AccPreInvFilterModel? accPreInvFilterModel;
  bool isLoadingPreInv = false;

  RxList<PreBooking> preInvoiceAll = <PreBooking>[].obs;
  RxList<PreBooking> filteredAccountPreInvoice = <PreBooking>[].obs;

  RxString searchRef = ''.obs;
  RxString searchDateTime = ''.obs;
  RxString searchPickup = ''.obs;
  RxString searchDropOff = ''.obs;
  RxString searchCustomer = ''.obs;
  RxString searchVehicle = ''.obs;
  RxString searchJourType = ''.obs;
  RxString searchPaymentType = ''.obs;
  RxString searchFare = ''.obs;
  RxString searchPc = ''.obs;
  RxString searchWc = ''.obs;
  RxString searchEdc = ''.obs;
  RxString searchMg = ''.obs;
  RxString searchCc = ''.obs;
  RxString searchTotal = ''.obs;
  int _preInvoiceSearchSeq = 0;

  getPreInvoiceFilter({bool showToastOnEmpty = true}) async {
    if (subsidiaries == null) {
      BotToast.showText(text: 'PLEASE FILL ALL REQUIRED FIELDS!');
      return;
    }

    resolveDefaultDates(isPreInvoice: true);

    final seq = ++_preInvoiceSearchSeq;
    isLoadingPreInv = true;

    var response = await Api().get("account_invoice/pre-bookings",
      queryParameters: {
        "subsidiary_id": subsidiaries?.id,
        "account_id": selectAccountValue?.id,
        "department": selectDepartmentData?.id,
        "from_date": fromDate,
        "to_date": toDate,
        "order_number": orderNumber.text,
        "ref_number": searchRef.value.toLowerCase(),
        "datetime": searchDateTime.value.toLowerCase(),
        "pickup": searchPickup.value.toLowerCase(),
        "dropoff": searchDropOff.value.toLowerCase(),
        "customer": searchCustomer.value.toLowerCase(),
        "vehicle": searchVehicle.value.toLowerCase(),
        "journey_type": searchJourType.value.toLowerCase(),
        "payment_type": searchPaymentType.value.toLowerCase(),
        "fare": searchFare.value.toLowerCase(),
        "parking_charges": searchPc.value.toLowerCase(),
        "waiting_charges": searchWc.value.toLowerCase(),
        "extra_drop_charges": searchEdc.value.toLowerCase(),
        "meet_and_greet": searchMg.value.toLowerCase(),
        "congestion_charges": searchCc.value.toLowerCase(),
        "total_charges": searchTotal.value.toLowerCase(),
      },
    );
    if (seq != _preInvoiceSearchSeq) return;

    if (response.statusCode == 200) {
      accPreInvFilterModel = AccPreInvFilterModel.fromJson(response.data);
      preInvoiceAll.value = accPreInvFilterModel?.bookings ?? [];
      filteredAccountPreInvoice = preInvoiceAll;
      recalculateCreateInvoiceTotal(null, isPreInvoice: true);
      if (showToastOnEmpty &&
          (accPreInvFilterModel?.bookings == null ||
              accPreInvFilterModel!.bookings!.isEmpty)) {
        BotToast.showText(text: "No Booking Found!");
      }
    }
    isLoadingPreInv = false;
    update();
  }

  void onSearchPreInvoice() {
    getPreInvoiceFilter(showToastOnEmpty: false);
  }

  // ================ Filter Button ====================
  AccountInvoiceBookingModel? accountInvoiceBookingModel;
  bool isLoadingInvoice = false;


  RxList<Booking> invoiceAll = <Booking>[].obs;
  RxList<Booking> filteredInvoice = <Booking>[].obs;

  RxString searchInvRef = ''.obs;
  RxString searchInvDateTime = ''.obs;
  RxString searchInvPickup = ''.obs;
  RxString searchInvDropOff = ''.obs;
  RxString searchInvCustomer = ''.obs;
  RxString searchInvVehicle = ''.obs;
  RxString searchInvJourType = ''.obs;
  RxString searchInvPaymentType = ''.obs;
  RxString searchInvFare = ''.obs;
  RxString searchInvPc = ''.obs;
  RxString searchInvWc = ''.obs;
  RxString searchInvEdc = ''.obs;
  RxString searchInvMg = ''.obs;
  RxString searchInvCc = ''.obs;
  RxString searchInvTotal = ''.obs;
  int _invoiceSearchSeq = 0;

  getAccountInvoiceByFilter({bool showToastOnEmpty = true}) async {
    if (subsidiaries == null || selectAccountValue == null|| fromDate == null || toDate == null) {
      BotToast.showText(text: 'PLEASE FILL ALL REQUIRED FIELDS!');
      return;
    }

    resolveDefaultDates(isPreInvoice: false);
    final seq = ++_invoiceSearchSeq;
    isLoadingInvoice = true;

    var response = await Api().get(
      "account_invoice/bookings",
      queryParameters: {
        "subsidiary_id": subsidiaries!.id,
        "account_id": selectAccountValue!.id,
        "department": selectDepartmentData?.id,
        "from_date": fromDate,
        "to_date": toDate,
        "order_number": orderNumber.text,
        "ref_number": searchInvRef.value.toLowerCase(),
        "datetime": searchInvDateTime.value.toLowerCase(),
        "pickup": searchInvPickup.value.toLowerCase(),
        "dropoff": searchInvDropOff.value.toLowerCase(),
        "customer": searchInvCustomer.value.toLowerCase(),
        "vehicle": searchInvVehicle.value.toLowerCase(),
        "journey_type": searchInvJourType.value.toLowerCase(),
        "payment_type": searchInvPaymentType.value.toLowerCase(),
        "fare": searchInvFare.value.toLowerCase(),
        "parking_charges": searchInvPc.value.toLowerCase(),
        "waiting_charges": searchInvWc.value.toLowerCase(),
        "extra_drop_charges": searchInvEdc.value.toLowerCase(),
        "meet_and_greet": searchInvMg.value.toLowerCase(),
        "congestion_charges": searchInvCc.value.toLowerCase(),
        "total_charges": searchInvTotal.value.toLowerCase(),
      },
    );
    if (seq != _invoiceSearchSeq) return;

    if (response.statusCode == 200) {
      accountInvoiceBookingModel = AccountInvoiceBookingModel.fromJson(response.data);
      invoiceAll.value = accountInvoiceBookingModel?.bookings ?? [];
      filteredInvoice = invoiceAll;
      recalculateCreateInvoiceTotal(null);
      if (showToastOnEmpty &&
          (accountInvoiceBookingModel?.bookings == null ||
              accountInvoiceBookingModel!.bookings!.isEmpty)) {
        BotToast.showText(text: "No Booking Found!");
      }
      print(' Filter Data');
    }
    isLoadingInvoice = false;
    update();
  }
  void onSearchInvoice() {
    getAccountInvoiceByFilter(showToastOnEmpty: false);
  }

// ============================ Invoice Add

  RxBool addAccountInvoiceLoad = false.obs;

  addAccountInvoice({required String documentTableType}) async {
    if (selectedCreateBookingIds.isEmpty) {
      // BotToast.showText(text: 'Please select at least one booking to create an invoice');
      return;
    }

    resolveDefaultDates(isPreInvoice: documentTableType == 'account_pre_invoice');
    addAccountInvoiceLoad(true);

    List bookingsList = [];
    String totalAmount = "0";

    if (documentTableType == 'account_pre_invoice') {
      // Account-Pre-Invoice Model
      bookingsList = accPreInvFilterModel?.bookings ?? [];
      totalAmount = accPreInvFilterModel?.total?[0].total ?? "0";
    } else {
      // Account-Pre-Invoice Model
      bookingsList = accountInvoiceBookingModel?.bookings ?? [];
      totalAmount = accountInvoiceBookingModel?.total?[0].total ?? "0";
    }

    // line items
    List lineItems = bookingsList
        .where((booking) => selectedCreateBookingIds.contains(booking.id))
        .map((booking) {
      return {
        "booking_id": booking.id,
        "total_charges": booking.totalCharges ?? "0",
      };
    }).toList();

    // Invoice number
    final targetDoc = documentNumberModel?.documentNumbers?.firstWhere(
          (doc) => doc.documentTable == documentTableType,
      orElse: () => DocumentNumber(),
    );

    String invoiceNo = "${targetDoc?.prefix ?? ''}${targetDoc?.endNumber ?? ''}";
    String invoiceType = documentTableType == 'account_pre_invoice' ? 'pre' : 'post';

      var formData = {
        'account_id': selectAccountValue?.id,
        'subsidiary_id': subsidiaries?.id,
        'account_invoice_lineitems': lineItems,
        'amount': totalAmount,
        'department_id': selectDepartmentData?.id,
        'from_date': fromDate,
        'to_date': toDate,
        'invoice_number': invoiceNo,
        'invoice_date': invoiceDateController,
        'invoice_due_date': invoiceDueDateController,
        'invoice_type': invoiceType,
        'order_number': orderNumber.text.isEmpty ? "" : orderNumber.text,
      };
      print("Payload: $formData");
      var response = await Api().post(
        formData,
        "account_invoice/add", sendCompanyId: true,
        auth: true,
      );
      if (response.statusCode == 200) {
        orderNumber.text = updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.orderNumber ?? "";

        BotToast.showText(text: 'ACCOUNT INVOICE CREATED');
        clearInvoiceData();
        print(' Account Invoice Created');
        update();
      }
    addAccountInvoiceLoad(false);
  }

  var datePickerKey = 0;

  void _clearCreateSearchQueries() {
    searchRef.value = '';
    searchDateTime.value = '';
    searchPickup.value = '';
    searchDropOff.value = '';
    searchCustomer.value = '';
    searchVehicle.value = '';
    searchJourType.value = '';
    searchPaymentType.value = '';
    searchFare.value = '';
    searchPc.value = '';
    searchWc.value = '';
    searchEdc.value = '';
    searchMg.value = '';
    searchCc.value = '';
    searchTotal.value = '';

    searchInvRef.value = '';
    searchInvDateTime.value = '';
    searchInvPickup.value = '';
    searchInvDropOff.value = '';
    searchInvCustomer.value = '';
    searchInvVehicle.value = '';
    searchInvJourType.value = '';
    searchInvPaymentType.value = '';
    searchInvFare.value = '';
    searchInvPc.value = '';
    searchInvWc.value = '';
    searchInvEdc.value = '';
    searchInvMg.value = '';
    searchInvCc.value = '';
    searchInvTotal.value = '';
  }

  void clearInvoiceData() {
    _clearCreateSearchQueries();
    subsidiaries = null;
    selectAccountValue = null;
    selectDepartmentData = null;
    dashboardAccountData = null;
    orderNumber.clear();
    accountInvoiceBookingModel = null;
    accPreInvFilterModel = null;
    selectedCreateBookingIds.clear();
    isAllSelected = false;
    isLoadingPreInv = false;
    filteredAccountPreInvoice.clear();
    preInvoiceAll.clear();
    fromDate = "";
    toDate = "";
    final now = DateTime.now();
    final dueDate = now.add(const Duration(days: 7));
    invoiceDateController = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    invoiceDueDateController = "${dueDate.year}-${dueDate.month.toString().padLeft(2, '0')}-${dueDate.day.toString().padLeft(2, '0')}";
    datePickerKey++;
    getAccInvoiceNumber();
  }
  void recalculateCreateInvoiceTotal(dynamic booking, {bool isPreInvoice = false}) {
    if (booking != null) {
      double pV(dynamic v) => double.tryParse(v?.toString().trim() ?? '') ?? 0.0;

      // 1. Row Total Calculation (Current Booking)
      booking.totalCharges = (pV(booking.fares) +
          pV(booking.parkingCharges) +
          pV(booking.waitingCharges) +
          pV(booking.extraDropCharges) +
          pV(booking.meetAndGreet) +
          pV(booking.congestionCharges))
          .toStringAsFixed(2);
    }

    final dynamic model = isPreInvoice ? accPreInvFilterModel : accountInvoiceBookingModel;

    if (model?.bookings != null && model!.bookings!.isNotEmpty) {
      // Initialize totals
      double fT = 0, pT = 0, wT = 0, eT = 0, mT = 0, cT = 0, grandT = 0;
      double pV(dynamic v) => double.tryParse(v?.toString().trim() ?? '') ?? 0.0;

      for (var b in model.bookings!) {
        if (selectedCreateBookingIds.contains(b.id)) {
          double f = pV(b.fares),
              p = pV(b.parkingCharges),
              w = pV(b.waitingCharges),
              e = pV(b.extraDropCharges),
              m = pV(b.meetAndGreet),
              c = pV(b.congestionCharges);

          fT += f;
          pT += p;
          wT += w;
          eT += e;
          mT += m;
          cT += c;
          grandT += (f + p + w + e + m + c);
        }
      }

      if (model.total != null && model.total!.isNotEmpty) {
        var footer = model.total![0];
        footer.fareTotal = fT.toStringAsFixed(2);
        footer.parkingChargesTotal = pT.toStringAsFixed(2);
        footer.waitingChargesTotal = wT.toStringAsFixed(2);
        footer.extraDropChargesTotal = eT.toStringAsFixed(2);
        footer.meetAndGreetTotal = mT.toStringAsFixed(2);
        footer.congestionChargesTotal = cT.toStringAsFixed(2);
        footer.total = grandT.toStringAsFixed(2);
        footer.grandTotal = grandT.toStringAsFixed(2);
      }
    }
    update();
  }

  ///================================================ list of Account Invoice
  Set<String> selectedIds = {};
  // String? listInvoiceFromDate = "2000-01-01";
  // String? listInvoiceToDate = "2000-01-01";
  DateTime? invoiceListFromDate = DateTime.now();
  DateTime? invoiceListToDate = DateTime.now();
  bool isListDateFilterApplied = false;
  int listDatePickerKey = 0;
  String? activeListInvoiceType;

  RxList<AccountInvoice> accountInvoiceListAll = <AccountInvoice>[].obs;
  RxList<AccountInvoice> filteredAccountInvoice = <AccountInvoice>[].obs;
  String? status = "ALL";

  var currentPage = 1.obs;
  var totalPages = 1.obs;
  final int limit = 20;
  RxString invoiceNumber = ''.obs;
  RxString searchAccount = ''.obs;
  RxString searchDepartment = ''.obs;
  RxString searchOrder = ''.obs;
  RxString searchStatus = ''.obs;
  RxString searchAmount = ''.obs;
  RxString searchSubsidiary = ''.obs;
  RxString searchDate = ''.obs;
  RxString searchDueDate = ''.obs;

  ListOfAccountInvoiceModel? listOfAccountInvoice;
  RxBool isLoadingListOfAccountInvoice = false.obs;
  AccountInvoice? accountInvoiceData;

  DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

  String? _formatDateYmd(DateTime? date) {
    if (date == null) return null;
    return "${date.year.toString().padLeft(4, '0')}-"
        "${date.month.toString().padLeft(2, '0')}-"
        "${date.day.toString().padLeft(2, '0')}";
  }

  /// Filters invoices by `invoiceDate` (inclusive) when date range filter is active.
  List<AccountInvoice> _filterByInvoiceDateRange(List<AccountInvoice> invoices) {
    if (!isListDateFilterApplied ||
        invoiceListFromDate == null ||
        invoiceListToDate == null) {
      return invoices;
    }
    final from = _dateOnly(invoiceListFromDate!);
    final to = _dateOnly(invoiceListToDate!);
    return invoices.where((item) {
      if (item.invoiceDate == null) return false;
      final invDate = _dateOnly(item.invoiceDate!);
      return !invDate.isBefore(from) && !invDate.isAfter(to);
    }).toList();
  }

  Future<void> searchAccountInvoiceByDateRange({required String invoiceType}) async {
    if (invoiceListFromDate != null && invoiceListToDate != null) {
      final from = _dateOnly(invoiceListFromDate!);
      final to = _dateOnly(invoiceListToDate!);
      if (from.isAfter(to)) {
        BotToast.showText(text: "FROM DATE CANNOT BE AFTER TO DATE!");
        return;
      }
    }
    isListDateFilterApplied = true;
    currentPage.value = 1;
    await listAccountInvoice(isFirstTime: false, invoiceType: invoiceType);
  }

  listAccountInvoice({bool isFirstTime = false, String? activeFilter, String? invoiceType}) async {
    isLoadingListOfAccountInvoice.value = true;
    if (invoiceType != null) {
      activeListInvoiceType = invoiceType;
    }
    if (isFirstTime) {
      isListDateFilterApplied = false;
    }

    String? fromDateStr = isFirstTime ? null : _formatDateYmd(invoiceListFromDate);
    String? toDateStr = isFirstTime ? null : _formatDateYmd(invoiceListToDate);

    // Status payload value process logic
    String? statusParam;
    if (status != null && status != "ALL" && status!.isNotEmpty) {
      statusParam = status!.toUpperCase();
    }

    var response = await Api().get("account_invoice/get", queryParameters: {
      "page": currentPage.value,
      "limit": limit,
      "invoice_type": invoiceType ?? activeListInvoiceType,
      "invoice_number": invoiceNumber.value.toLowerCase(),
      "account_name": searchAccount.value.toLowerCase(),
      "department_name": searchDepartment.value.toLowerCase(),
      "order_number": searchOrder.value.toLowerCase(),
      "amount": searchAmount.value.toLowerCase(),
      "subsidiary_name": searchSubsidiary.value.toLowerCase(),
      "invoice_date": searchDate.value,
      "invoice_due_date": searchDueDate.value,
      "status": statusParam,
      "from_date": fromDateStr,
      "to_date": toDateStr,
    }, sendCompanyId: true);

    if (response.statusCode == 200) {
      print("RAW API RESPONSE: ${response.data}");
      listOfAccountInvoice = ListOfAccountInvoiceModel.fromJson(response.data);
      totalPages.value = listOfAccountInvoice?.totalPages ?? 1;
      final rawInvoices = listOfAccountInvoice?.accountInvoices ?? [];
      final filtered = _filterByInvoiceDateRange(rawInvoices);
      if (isListDateFilterApplied &&
          filtered.length != rawInvoices.length &&
          totalPages.value <= 1) {
        listOfAccountInvoice?.count = filtered.length;
      }
      accountInvoiceListAll.assignAll(filtered);

      final typedStatus = searchStatus.value.trim().toLowerCase();
      if (typedStatus.isEmpty) {
        filteredAccountInvoice.assignAll(filtered);
      } else {
        filteredAccountInvoice.assignAll(
          filtered.where(
                (item) => (item.status ?? "").toLowerCase().contains(typedStatus),
          ),
        );
      }
    }
    isLoadingListOfAccountInvoice.value = false;
    update();
  }

  // -----------Search changes function
  void onSearchAccountInvoice({String? invoiceType}) {
    currentPage.value = 1;
    listAccountInvoice(
      isFirstTime: !isListDateFilterApplied,
      invoiceType: invoiceType ?? activeListInvoiceType,
    );
  }

  /// ------- pagination function
  void onPageAccountInvoice(int page) {
    currentPage.value = page;
    listAccountInvoice(
      isFirstTime: !isListDateFilterApplied,
      invoiceType: activeListInvoiceType,
    );
  }

  // Delete
  accountInvoiceDelete(int? id, {String? invoiceType}) async {
    var response = await Api().delete("account_invoice/delete/$id");
    if (response.statusCode == 200) {
      listAccountInvoice(
        isFirstTime: !isListDateFilterApplied,
        invoiceType: invoiceType ?? activeListInvoiceType,
      );
      BotToast.showText(text: "ACCOUNT INVOICE DELETED SUCCESSFULLY!");
    }
  }

  void clearData() {
    invoiceNumber.value = "";
    searchAccount.value = "";
    searchDepartment.value = "";
    searchOrder.value = "";
    searchStatus.value = "";
    searchAmount.value = "";
    searchSubsidiary.value = "";
    searchDate.value = "";
    searchDueDate.value = "";
    status = "ALL";
    currentPage.value = 1;
    totalPages.value = 1;
    isListDateFilterApplied = false;
    invoiceListFromDate = DateTime.now();
    invoiceListToDate = DateTime.now();
    listDatePickerKey++;
    listOfAccountInvoice = null;
    accountInvoiceListAll.clear();
    filteredAccountInvoice.clear();
    update();
  }

  ///================================================ list of Account Invoice END

  ///================================================ Update Invoice Screen
  var isLoading = false.obs;

  var isPaid = false.obs;

  void togglePaidStatus(AccountInvoiceAccountInvoice invoice) {
    isPaid.value = !isPaid.value;
    invoice.status = isPaid.value ? "PAID" : "UNPAID";
    // updateBookingAmount(invoice);
  }

  bool isFilterUpdateApplied = false;
  List<int> selectedBookingIds = [];
  bool isAllUpdateSelected = false;
  String updateInvoiceDateController = "2000-01-01";
  String updateInvoiceDueDateController = "2000-01-01";

  Rxn<AccountInvoiceAccountInvoice> updateAccountInvoice = Rxn<AccountInvoiceAccountInvoice>();
  int? selectedUpdateInvoiceId;

  RxString searchUpdateRef = ''.obs;
  RxString searchUpdateDateTime = ''.obs;
  RxString searchUpdatePickup = ''.obs;
  RxString searchUpdateDropOff = ''.obs;
  RxString searchUpdateCustomer = ''.obs;
  RxString searchUpdateVehicle = ''.obs;
  RxString searchUpdateJourType = ''.obs;
  RxString searchUpdatePaymentType = ''.obs;
  RxString searchUpdateFare = ''.obs;
  RxString searchUpdatePc = ''.obs;
  RxString searchUpdateWc = ''.obs;
  RxString searchUpdateEdc = ''.obs;
  RxString searchUpdateMg = ''.obs;
  RxString searchUpdateCc = ''.obs;
  RxString searchUpdateTotal = ''.obs;

  UpdateInvoiceByIdModel? updateInvoiceByIdModel;
  AccountInvoiceAccountInvoice? accountInvoiceAccountInvoice;

  ///  UPDATE SCREEN VARIABLES
  SubsDiaryModel? updateSubsidiaryModel;
  Subsidiaries? selectedUpdateSubsidiary;
  DashboardAccountModel? updateAccountModel;
  DashboardAccountObject? selectedUpdateAccount;
  // UpdateInvoiceByIdModel? invoiceData;
  Subsidiary? selectedSubsidiary;
  Account? account;
  bool isLoadingUpdate = false;

  void _clearUpdateSearchQueries() {
    searchUpdateRef.value = '';
    searchUpdateDateTime.value = '';
    searchUpdatePickup.value = '';
    searchUpdateDropOff.value = '';
    searchUpdateCustomer.value = '';
    searchUpdateVehicle.value = '';
    searchUpdateJourType.value = '';
    searchUpdatePaymentType.value = '';
    searchUpdateFare.value = '';
    searchUpdatePc.value = '';
    searchUpdateWc.value = '';
    searchUpdateEdc.value = '';
    searchUpdateMg.value = '';
    searchUpdateCc.value = '';
    searchUpdateTotal.value = '';
  }

  getAccountInvoice({selectedInvoiceId, bool showLoading = true}) async {
    if (selectedInvoiceId != null) {
      selectedUpdateInvoiceId = selectedInvoiceId;
      _clearUpdateSearchQueries();
    }

    final invoiceId =
        selectedInvoiceId ?? selectedUpdateInvoiceId ?? updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.id;
    if (invoiceId == null) return;

    if (showLoading) {
      isLoadingUpdate = true;
      update();
    }

    try {
      await getSubsidiary();

      var response = await Api().get("account_invoice/getid/$invoiceId", sendCompanyId: true,
      queryParameters: {
        "ref_number": searchUpdateRef.value.toLowerCase(),
        "datetime": searchUpdateDateTime.value.toLowerCase(),
        "pickup": searchUpdatePickup.value.toLowerCase(),
        "dropoff": searchUpdateDropOff.value.toLowerCase(),
        "customer": searchUpdateCustomer.value.toLowerCase(),
        "vehicle": searchUpdateVehicle.value.toLowerCase(),
        "journey_type": searchUpdateJourType.value.toLowerCase(),
        "payment_type": searchUpdatePaymentType.value.toLowerCase(),
        "fare": searchUpdateFare.value.toLowerCase(),
        "parking_charges": searchUpdatePc.value.toLowerCase(),
        "waiting_charges": searchUpdateWc.value.toLowerCase(),
        "extra_drop_charges": searchUpdateEdc.value.toLowerCase(),
        "meet_and_greet": searchUpdateMg.value.toLowerCase(),
        "congestion_charges": searchUpdateCc.value.toLowerCase(),
        "total_charges": searchUpdateTotal.value.toLowerCase(),
      });

      if (response != null && response.statusCode == 200) {
        updateInvoiceByIdModel = UpdateInvoiceByIdModel.fromJson(response.data);
        updateAccountInvoice.value = updateInvoiceByIdModel?.accountInvoice?.accountInvoice;

        var data = updateInvoiceByIdModel?.accountInvoice?.accountInvoice;
        totalFare = 0;
        totalPC = 0;
        totalWC = 0;
        totalEDC = 0;
        totalMG = 0;
        totalCC = 0;
        subTotal = 0;
        adminFees = 0.0;
        if (data?.accountInvoiceLineitems != null) {
          for (var item in data!.accountInvoiceLineitems!) {
            recalculateRowTotal(item);
          }
        }
        orderNumber.text = data?.orderNumber ?? "";
        invoiceDateController = _formatDateYmd(data?.invoiceDate);
        invoiceDueDateController = _formatDateYmd(data?.invoiceDueDate);
        if (data != null) {
          subsidiaries = subsDiaryModel?.subsidiaries?.firstWhereOrNull(
                  (s) => "${s.id}" == "${data.subsidiaryId}") ?? (data.account?.subsidiary != null
                  ? Subsidiaries(id: data.account?.subsidiary?.id, name: data.account?.subsidiary?.name,
          ) : null);
          if (data.subsidiaryId != null) {
            await getAccountData(subsidiariesId: data.subsidiaryId);
          }
          selectAccountValue = dashboardAccountData?.accounts
                  ?.firstWhereOrNull((a) => "${a.id}" == "${data.accountId}") ??
              (data.account != null ? DashboardAccountObject(
                id: data.account?.id,
                name: data.account?.name,
              ) : null);
          selectDepartmentData = selectAccountValue?.departments
                  ?.firstWhereOrNull((d) => "${d.id}" == "${data.departmentId}") ??
              (data.accountDepartment != null ? DepartmentObject(
                id: data.accountDepartment?.id,
                name: data.accountDepartment?.name,
              ) : null);
        }
      }

    } catch (e, st) {
      print("Error in getAccountInvoice: $e\n$st");
    } finally {
      isLoadingUpdate = false;
      update();
    }
  }

  void onSearchUpdateInvoice() {
    getAccountInvoice(showLoading: false);
  }

  String _buildAccountInvoiceHtml({
    required AccountInvoiceAccountInvoice mainData,
  }) {
    final accountData = mainData.account;
    final subsidiaryData = accountData?.subsidiary;
    final List lineItems = mainData.accountInvoiceLineitems ?? [];

    double totalFare = 0;
    double totalPC = 0;
    double totalWC = 0;
    double totalEDC = 0;
    double totalMG = 0;
    double totalCC = 0;
    double grandTotal = 0;

    String tableRows = "";

    for (var item in lineItems) {
      final b = item.booking;
      if (b == null) continue;

      double fare = (b.fares ?? 0).toDouble();
      double pc = (b.parkingCharges ?? 0).toDouble();
      double wc = (b.waitingCharges ?? 0).toDouble();
      double edc = (b.extraDropCharges ?? 0).toDouble();
      double mg = (b.meetAndGreet ?? 0).toDouble();
      double cc = (b.congestionCharges ?? 0).toDouble();
      double total = (b.totalCharges ?? 0).toDouble();

      totalFare += fare;
      totalPC += pc;
      totalWC += wc;
      totalEDC += edc;
      totalMG += mg;
      totalCC += cc;
      grandTotal += total;

      tableRows += """
      <tr>
        <td>${b.referenceNumber ?? ""}</td>
        <td>${b.pickupDate ?? ""}<br>${b.pickupTime ?? ""}</td>
        <td>${b.vehicleType?.name ?? ""}</td>
        <td>${b.name ?? ""}</td>
        <td>${b.pickup ?? ""}</td>
        <td>${b.dropoff ?? ""}</td>
        <td>£${fare.toStringAsFixed(2)}</td>
        <td>£${pc.toStringAsFixed(2)}</td>
        <td>£${wc.toStringAsFixed(2)}</td>
        <td>£${edc.toStringAsFixed(2)}</td>
        <td>£${mg.toStringAsFixed(2)}</td>
        <td>£${cc.toStringAsFixed(2)}</td>
        <td>£${total.toStringAsFixed(2)}</td>
      </tr>
    """;
    }

    double adminFees = 0;
    final adminType = accountData?.adminFeesType?.toString().trim().toUpperCase();
    if (adminType == "AMOUNT") {
      adminFees = (accountData?.adminFees ?? 0).toDouble();
    } else if (adminType == "PERCENTAGE") {
      adminFees = (grandTotal * (accountData?.adminFees ?? 0) / 100);
    }

    final double finalTotal = grandTotal + adminFees;
    final double parsedAmount =
        double.tryParse(mainData.amount?.toString() ?? "") ?? finalTotal;
    final String grandTotalDisplay = parsedAmount.toStringAsFixed(2);

    return """
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<style>
body { font-family: Arial; padding: 30px; font-size: 12px; }
h2 { text-align: center; margin-bottom: 20px; }
table { width: 100%; border-collapse: collapse; margin-top: 15px; }
th, td { border: 1px solid #ccc; padding: 6px; text-transform: uppercase; }
th { background-color: #f2f2f2; }
.right { text-align: right; }
.no-border td { border: none; }
.footer-note { font-size: 11px; text-align: right; margin-top: 30px; }
p b { 
  text-transform: uppercase; 
}
</style>
</head>
<body>

<h2>${accountInvoiceTitle(mainData.invoiceType)}</h2>

<table class="no-border" width="100%" cellpadding="0" cellspacing="0" style="width: 100%; border-collapse: collapse; margin-top: 0; margin-bottom: 20px;">
  <tr>
    <td valign="top" align="left" style="border: none; padding: 0 20px 0 0; text-align: left; vertical-align: top; text-transform: uppercase;">
      <b>EMAIL:</b> ${subsidiaryData?.email ?? subsidiaries?.email ?? ""}<br>
      <b>MOBILE:</b> ${accountData?.mobile ?? ""}<br>
      <b>TELEPHONE:</b> ${subsidiaryData?.telephoneNumber ?? subsidiaries?.telephoneNumber ?? ""}
    </td>
    <td valign="top" align="right" style="border: none; padding: 0 0 0 20px; text-align: right; vertical-align: top; text-transform: uppercase;">
      <table class="no-border" cellpadding="0" cellspacing="0" align="right" style="width: auto; margin: 0 0 0 auto; border-collapse: collapse;">
        <tr>
          <td style="border: none; padding: 0; text-align: left; text-transform: uppercase;">
            <b>ACCOUNT:</b> ${accountData?.name ?? ""}<br>
            <b>ORDER #:</b> ${mainData.orderNumber ?? "-"}<br>
            <b>DATE:</b> ${mainData.invoiceDate.toString().split(' ').first}<br>
            <b>DUE DATE:</b> ${mainData.invoiceDueDate.toString().split(' ').first}
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>

<p><b>PERIOD:</b> (${mainData.fromDate.toString().split(' ').first} TO ${mainData.toDate.toString().split(' ').first})</p>

<table>
<thead>
<tr>
  <th>REF #</th>
  <th>DATETIME</th>
  <th>VEHICLE</th>
  <th>CUSTOMER</th>
  <th>PICKUP</th>
  <th>DROPOFF</th>
  <th>FARE</th>
  <th>PC</th>
  <th>WC</th>
  <th>EDC</th>
  <th>M&G</th>
  <th>CC</th>
  <th>TOTAL</th>
</tr>
</thead>
<tbody>

$tableRows

<tr style="font-weight:bold;">
  <td colspan="6" class="right">TOTAL</td>
  <td>£${totalFare.toStringAsFixed(2)}</td>
  <td>£${totalPC.toStringAsFixed(2)}</td>
  <td>£${totalWC.toStringAsFixed(2)}</td>
  <td>£${totalEDC.toStringAsFixed(2)}</td>
  <td>£${totalMG.toStringAsFixed(2)}</td>
  <td>£${totalCC.toStringAsFixed(2)}</td>
  <td>£${grandTotal.toStringAsFixed(2)}</td>
</tr>
<tr style="font-weight:bold;">
  <td colspan="12" class="right" style="text-align: right;">ADMIN FEES</td>
  <td>£${adminFees.toStringAsFixed(2)}</td>
</tr>
<tr style="font-weight:bold;">
  <td colspan="12" class="right" style="text-align: right;">GRAND TOTAL</td>
  <td>£$grandTotalDisplay</td>
</tr>

</tbody>
</table>

<div class="footer-note">
PC: PARKING CHARGES<br>
WC: WAITING CHARGES<br>
EDC: EXTRA DROP CHARGES<br>
M&G: MEET AND GREET<br>
CC: CONGESTION CHARGES
</div>

</body>
</html>
""";
  }

  /// Download PDF
  Future<void> downloadApiContentAsFile({int? invoiceId}) async {
    var mainData = updateInvoiceByIdModel?.accountInvoice?.accountInvoice;

    if (mainData == null && invoiceId != null) {
      var response = await Api().get("account_invoice/getid/$invoiceId", sendCompanyId: true);
      if (response != null && response.statusCode == 200) {
        mainData = UpdateInvoiceByIdModel.fromJson(response.data).accountInvoice?.accountInvoice;
      }
    }

    if (mainData == null) {
      Get.snackbar("ERROR", "NO INVOICE DATA FOUND TO EXPORT.");
      return;
    }

    final String finalHtml = _buildAccountInvoiceHtml(mainData: mainData);

    try {
      final bytes = utf8.encode(finalHtml);
      final blob = html.Blob([bytes], 'text/html');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final filePrefix = isPreAccountInvoiceType(mainData.invoiceType)
          ? "Account_Pre_Invoice"
          : "Account_Invoice";
      html.AnchorElement(href: url)
        ..setAttribute("download", "${filePrefix}_${mainData.invoiceNumber}.html")
        ..click();
      html.Url.revokeObjectUrl(url);
    } catch (e) {
      print("Download Error: $e");
    }
  }

  ///  Download Excel
  Future<void> downloadApiContentAsExcel() async {
    if (updateInvoiceByIdModel?.accountInvoice?.accountInvoice == null) {
      Get.snackbar("Error", "No invoice data found to export.");
      return;
    }

    final mainData = updateInvoiceByIdModel!.accountInvoice!.accountInvoice!;
    final lineItems = mainData.accountInvoiceLineitems ?? [];

    // 1. Create Excel Object
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Invoice'];
    excel.delete('Sheet1'); // Default sheet delete karein

    // 2. Add Header Row
    List<String> headers = [
      "REF #",
      "DATE",
      "TIME",
      "VEHICLE",
      "CUSTOMER",
      "PICKUP",
      "DROPOFF",
      "FARE",
      "PC",
      "WC",
      "EDC",
      "M&G",
      "CC",
      "TOTAL"
    ];
    sheetObject.appendRow(headers.map((e) => TextCellValue(e.toUpperCase())).toList());

    double grandTotal = 0;

    // 3. Add Data Rows
    for (var item in lineItems) {
      final b = item.booking;
      if (b == null) continue;

      double fare = (b.fares ?? 0).toDouble();
      double pc = (b.parkingCharges ?? 0).toDouble();
      double wc = (b.waitingCharges ?? 0).toDouble();
      double edc = (b.extraDropCharges ?? 0).toDouble();
      double mg = (b.meetAndGreet ?? 0).toDouble();
      double cc = (b.congestionCharges ?? 0).toDouble();
      double total = (b.totalCharges ?? 0).toDouble();
      grandTotal += total;

      sheetObject.appendRow([
        TextCellValue(b.referenceNumber ?? ""),
        TextCellValue(b.pickupDate ?? ""),
        TextCellValue(b.pickupTime ?? ""),
        TextCellValue((b.vehicleType?.name ?? "").toUpperCase()),
        TextCellValue((b.name ?? "").toUpperCase()),
        TextCellValue((b.pickup ?? "").toUpperCase()),
        TextCellValue((b.dropoff ?? "").toUpperCase()),
        DoubleCellValue(fare),
        DoubleCellValue(pc),
        DoubleCellValue(wc),
        DoubleCellValue(edc),
        DoubleCellValue(mg),
        DoubleCellValue(cc),
        DoubleCellValue(total),
      ]);
    }

    // 4. Add Summary Row (Grand Total)
    sheetObject.appendRow([TextCellValue("")]); // Khali row gap ke liye
    sheetObject.appendRow([
      TextCellValue("GRAND TOTAL"),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      TextCellValue(""),
      DoubleCellValue(grandTotal),
    ]);

    // 5. Download for Web
    try {
      var fileBytes = excel.encode();
      final reportName = isPreAccountInvoiceType(mainData.invoiceType)
          ? "Account_Pre_Invoice_Report.xlsx"
          : "Account_Invoice_Report.xlsx";
      if (fileBytes != null) {
        final content = base64Encode(fileBytes);
        final anchor = html.AnchorElement(
            href:
            "data:application/octet-stream;charset=utf-16le;base64,$content")
          ..setAttribute("download", reportName)
          ..click();
      }
    } catch (e) {
      print("Excel Error: $e");
    }
  }


  /// Edit Charges Function
  double totalFare = 0,
      totalPC = 0,
      totalWC = 0,
      totalEDC = 0,
      totalMG = 0,
      totalCC = 0,
      subTotal = 0;
  double adminFees = 0.0;

  void recalculateRowTotal(dynamic input) {
    // Avoid runtimeType.toString() checks, which break in minified release web builds.
    final dynamic booking = input is AccountInvoiceLineitem ? input.booking : input;

    if (booking != null) {
      double pV(dynamic v) => double.tryParse(v?.toString().trim() ?? '') ?? 0.0;

      double f = pV(booking.fares);
      double p = pV(booking.parkingCharges);
      double w = pV(booking.waitingCharges);
      double e = pV(booking.extraDropCharges);
      double m = pV(booking.meetAndGreet);
      double c = pV(booking.congestionCharges);

      booking.totalCharges = f + p + w + e + m + c;

      // 2. Reset Totals before loop
      totalFare = 0;
      totalPC = 0;
      totalWC = 0;
      totalEDC = 0;
      totalMG = 0;
      totalCC = 0;
      subTotal = 0;

      var lineItems = updateInvoiceByIdModel
          ?.accountInvoice?.accountInvoice?.accountInvoiceLineitems ??
          [];

      for (var item in lineItems) {
        var b = item.booking;
        if (b != null) {
          totalFare += pV(b.fares);
          totalPC += pV(b.parkingCharges);
          totalWC += pV(b.waitingCharges);
          totalEDC += pV(b.extraDropCharges);
          totalMG += pV(b.meetAndGreet);
          totalCC += pV(b.congestionCharges);
          subTotal += pV(b.totalCharges);
        }
      }

      var accountData = updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.account;

      double rawAdminFees = pV(accountData?.adminFees);
      if (accountData?.adminFeesType == "AMOUNT") {
        adminFees = rawAdminFees;
      } else if (accountData?.adminFeesType == "PERCENTAGE") {
        adminFees = double.parse(((subTotal * rawAdminFees) / 100).toStringAsFixed(2));
      } else {
        adminFees = 0.0;
      }

      double finalGrandTotal = subTotal + adminFees;
      updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.amount =
          finalGrandTotal.toStringAsFixed(2);

      update();
    }
  }

  updateBookingCharges(dynamic booking) async {
    var formData = {
      "fares": booking.fares.toString(),
      "parking_charges": booking.parkingCharges.toString(),
      "waiting_charges": booking.waitingCharges.toString(),
      "extra_drop_charges": booking.extraDropCharges.toString(),
      "meet_and_greet": booking.meetAndGreet.toString(),
      "congestion_charges": booking.congestionCharges.toString(),
      "total_charges": booking.totalCharges.toString(),
    };
    var response = await Api()
        .post(formData, "bookings/fare-charges/${booking.id}", auth: true);
    if (response.statusCode == 200) {
      update();
      BotToast.showText(text: "CHARGES UPDATED!");
    }
  }

// 2. API Function (Jo aapka already likha hua hai)
  updateBookingAmount(AccountInvoiceAccountInvoice invoice) async {
    var formData = {
      if (invoice.amount != null) "amount": invoice.amount,
      if (invoice.accountId != null) "account_id": invoice.accountId,
      if (invoice.subsidiaryId != null) "subsidiary_id": invoice.subsidiaryId,
      if (invoice.departmentId != null) "department_id": invoice.departmentId,
      if (invoice.fromDate != null)
        "from_date": "${invoice.fromDate!.year}-${invoice.fromDate!.month}-${invoice.fromDate!.day}",
      if (invoice.toDate != null)
        "to_date": "${invoice.toDate!.year}-${invoice.toDate!.month}-${invoice.toDate!.day}",
      if (invoiceDateController != null) "invoice_date": invoiceDateController,
      if (invoiceDueDateController != null) "invoice_due_date": invoiceDueDateController,
      if (invoice.invoiceType != null) "invoice_type": invoice.invoiceType,
      if (invoice.status != null) "status": invoice.status,
    };

    var response = await Api()
        .post(formData, "account_invoice/update/${invoice.id}", auth: true);

    if (response.statusCode == 200) {
      BotToast.showText(text: "INVOICE UPDATED SUCCESSFULLY!");
      clearUpdateInvoiceData();
    }
  }

  void clearUpdateInvoiceData() {
    updateInvoiceByIdModel = null;
    subsidiaries = null;
    selectDepartmentData = null;
    selectAccountValue = null;
    invoiceDateController = null;
    invoiceDueDateController = null;
    orderNumber.clear();

    totalFare = 0.0;
    totalPC = 0.0;
    totalWC = 0.0;
    totalEDC = 0.0;
    totalMG = 0.0;
    totalCC = 0.0;
    subTotal = 0.0;
    adminFees = 0.0;

    isPaid.value = false;

    update();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> ACCOUNT INVOICE EMAIL functionality

  bool isLoadingEmail = false;
  Future<bool> sendAccountInvoiceEmail({
    required String recipientEmail,
    int? invoiceId,
  }) async {
    final cleanEmail = recipientEmail.trim();
    if (cleanEmail.isEmpty) {
      BotToast.showText(text: "PLEASE ENTER RECIPIENT EMAIL");
      return false;
    }

    isLoadingEmail = true;
    update();

    try {
      var mainData = updateInvoiceByIdModel?.accountInvoice?.accountInvoice;

      if (mainData == null && invoiceId != null) {
        var response = await Api().get("account_invoice/getid/$invoiceId", sendCompanyId: true);
        if (response != null && response.statusCode == 200) {
          mainData = UpdateInvoiceByIdModel.fromJson(response.data).accountInvoice?.accountInvoice;
        }
      }

      if (mainData == null) {
        BotToast.showText(text: "NO INVOICE DATA FOUND TO SEND");
        return false;
      }

      if (subsidiaries == null && (subsDiaryModel?.subsidiaries?.isEmpty ?? true)) {
        await getSubsidiary();
      }

      final subsidiaryId = mainData.subsidiaryId ??
          mainData.account?.subsidiary?.id ??
          mainData.account?.subsidiaryId ??
          subsidiaries?.id ??
          (subsDiaryModel?.subsidiaries?.isNotEmpty ?? false
              ? subsDiaryModel!.subsidiaries!.first.id
              : null);

      final String invoiceHtml = _buildAccountInvoiceHtml(mainData: mainData);

      final formData = {
        "subsidiary_id": subsidiaryId,
        "to": cleanEmail,
        "subject": "${accountInvoiceTitle(mainData.invoiceType)} #${(mainData.invoiceNumber ?? '').toUpperCase()}",
        "html": invoiceHtml,
      };

      var response = await Api().post(
        formData,
        "emails/send",
        sendCompanyId: true,
        auth: true,
      );

      if (response != null && response.statusCode == 200) {
        BotToast.showText(text: "INVOICE EMAIL SENT SUCCESSFULLY!");
        return true;
      } else {
        BotToast.showText(text: "FAILED TO SEND EMAIL");
        return false;
      }
    } catch (e) {
      print("Send Account Email Error: $e");
      BotToast.showText(text: "SOMETHING WENT WRONG WHILE SENDING EMAIL");
      return false;
    } finally {
      isLoadingEmail = false;
      update();
    }
  }
///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> ACCOUNT INVOICE EMAIL functionality
///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> ACCOUNT INVOICE STRIPE PAY functionality

  bool isStripeLoading = false;
  String? stripePaymentLink;

  sendAccountInvoiceStripe() async {
    isStripeLoading = true;
    stripePaymentLink = null;
    update();

    try {
      var formData = {
        "invoice_type": "account",
        "invoice_id": updateInvoiceByIdModel?.accountInvoice?.accountInvoice?.id,
        "currency": "gbp",
      };

      var response = await Api().post(
        formData,
        "invoice-payments/pay",
        sendCompanyId: true,
        auth: true,
      );
      if (response.statusCode == 200) {
        final body = response.data is Map ? response.data : <String, dynamic>{};
        final link = (body["payment_url"] ??
            body["url"] ??
            body["checkout_url"] ??
            body["data"]?["url"] ??
            body["data"]?["payment_url"] ??
            "")
            .toString()
            .trim();

        if (link.isNotEmpty) {
          stripePaymentLink = link;
          BotToast.showText(text: "PAYMENT LINK GENERATED!");
          return link;
        }

        BotToast.showText(text: "LINK NOT FOUND IN RESPONSE!");
        return null;
      } else {
        BotToast.showText(text: "FAILED (${response.statusCode})");
        return null;
      }
    } on DioException catch (e) {
      debugPrint("STATUS: ${e.response?.statusCode}");
      debugPrint("BODY: ${e.response?.data}");
      BotToast.showText(text: e.response?.data?['message']?.toString() ?? "Bad Request (400)");
      return null;
    } finally {
      isStripeLoading = false;
      update();
    }
  }

  bool isSendingStripeLink = false;

  Map<String, dynamic>? _asJsonMap(dynamic data) {
    final dynamic decoded = data is String ? jsonDecode(data) : data;
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return null;
  }

  sendInvoicePaymentSms({
    required String mobile,
    required String paymentLink,
  }) async {
    final String cleanMobile = mobile.trim();
    final String cleanLink = paymentLink.trim();

    if (cleanMobile.isEmpty) {
      BotToast.showText(text: 'Please write mobile');
      return false;
    }
    if (cleanLink.isEmpty) {
      BotToast.showText(text: 'Please generate a payment link first');
      return false;
    }

    isSendingStripeLink = true;
    update();

    var formData = {
      'mobile': cleanMobile,
      'custom_message': 'THIS IS YOUR PAYMENT LINK: $cleanLink',
    };
    try {
      // final smsFormData = dio.FormData.fromMap({
      //   'mobile': jsonEncode([cleanMobile]),
      //   'custom_message': 'THIS IS YOUR PAYMENT LINK: $cleanLink',
      // });

      var response = await Api().post(
        formData,
        'sms/send-sms',
        sendCompanyId: true, auth: true,
      );

      if (response != null && response.statusCode == 200) {
        final Map<String, dynamic>? raw = _asJsonMap(response.data);
        final bool ok = raw == null ||
            raw['status'] == true ||
            raw['status']?.toString() == 'true';
        final String msg = raw?['message']?.toString() ??
            (ok ? 'SMS SENT SUCCESSFULLY' : 'FAILED TO SEND SMS');
        BotToast.showText(text: msg);
        return ok;
      }

      BotToast.showText(text: 'Failed to send SMS');
      return false;
    } catch (e) {
      debugPrint('Error sending invoice SMS: $e');
      BotToast.showText(text: 'Failed to send SMS');
      return false;
    } finally {
      isSendingStripeLink = false;
      update();
    }
  }

  sendInvoicePaymentEmail({
    required String email,
    required String paymentLink,
  }) async {
    final String cleanEmail = email.trim();
    final String cleanLink = paymentLink.trim();

    if (cleanEmail.isEmpty) {
      BotToast.showText(text: 'Please write email');
      return false;
    }
    if (cleanLink.isEmpty) {
      BotToast.showText(text: 'Pehle GENERATE LINK par click karein');
      return false;
    }

    isSendingStripeLink = true;
    update();

    try {
      final invoice = updateInvoiceByIdModel?.accountInvoice?.accountInvoice;
      final dynamic rawSubsidiaryId = invoice?.subsidiaryId ??
          Employee.selectedEmployee?.subsidiaryId ??
          Api().sp.read('userData')?['subsidiary_id'] ??
          3;

      final int subsidiaryId = rawSubsidiaryId is int
          ? rawSubsidiaryId
          : int.tryParse(rawSubsidiaryId.toString()) ?? 3;

      var formData = {
        'subsidiary_id': subsidiaryId,
        'to': [cleanEmail],
        'subject': 'Payment Link',
        'text': 'THIS IS YOUR PAYMENT LINK: $cleanLink',
      };

      var response = await Api().post(
        formData,
        'emails/send',
        sendCompanyId: true,
        auth: true,
      );

      if (response != null && response.statusCode == 200) {
        final Map<String, dynamic>? raw = _asJsonMap(response.data);
        final String rawMsg = raw?['message']?.toString().trim() ?? '';
        final bool looksLikeProcessMsg =
            rawMsg.toLowerCase().contains('process') &&
                rawMsg.toLowerCase().contains('sent');

        final bool ok = raw == null ||
            raw['status'] == true ||
            raw['status']?.toString() == 'true' ||
            looksLikeProcessMsg;

        final String msg = ok
            ? 'EMAIL SENT SUCCESSFULLY!'
            : (rawMsg.isNotEmpty ? rawMsg : 'FAILED TO SEND EMAIL');

        BotToast.showText(text: msg);
        return ok;
      }


      BotToast.showText(text: 'Failed to send email');
      return false;
    } catch (e) {
      debugPrint('Error sending invoice email: $e');
      BotToast.showText(text: 'Failed to send email');
      return false;
    } finally {
      isSendingStripeLink = false;
      update();
    }
  }
}
