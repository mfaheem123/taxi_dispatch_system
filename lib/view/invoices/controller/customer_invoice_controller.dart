import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'dart:html' as html;
import '../../../component/networks/api.dart';
import '../../../component/text_widget.dart';
import '../../administration/model/list_subsDiary.dart';
import '../../customer/model/search_customer_by_mobile.dart';
import '../../drivers_view/model/driver_commission_payment_model.dart';
import '../../setting/model/get_document_number_model.dart';
import '../model/customer_invoice_filter_model.dart';
import '../model/customer_pre_inv_filter_model.dart';
import '../model/list_of_customer_invoice_model.dart';
import '../model/update_customer_invoice_model.dart';

bool isPreCustomerInvoiceType(String? invoiceType) =>
    invoiceType?.trim().toLowerCase() == "pre";

String customerInvoiceTitle(String? invoiceType) =>
    isPreCustomerInvoiceType(invoiceType)
        ? AppText.customerPreInvoice
        : AppText.customerInvoice;

class CustomerInvoiceController extends GetxController {
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo CREATE CUSTOMER INVOICE functionality
  String? customerInvoiceDateController =
      "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
  String? customerInvoiceDueDateController =
      "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";

  final customerNameController = TextEditingController();
  final customerEmailController = TextEditingController();
  final customerMobileController = TextEditingController();
  final customerTelephoneController = TextEditingController();
  final updateNameController = TextEditingController();
  final updateEmailController = TextEditingController();
  final updateMobileController = TextEditingController();
  final updateTelephoneController = TextEditingController();

  DriverCommissionPaymentModel? paymentTypeModel;
  List<int> selectedPaymentTypeIds = [];
  bool isLoadingPayments = false;

  getPaymentTypes() async {
    isLoadingPayments = true;
    update();

    var response = await Api().get("enumerations/payment-types");
    if (response.statusCode == 200) {
      paymentTypeModel = DriverCommissionPaymentModel.fromJson(response.data);
      print("PAYMENT API DATA: ${response.data}");
    }
    isLoadingPayments = false;
    update();
  }

  /// todo mobile search api

  SearchCustomerByMobileModel? searchCustomerByMobileModel;
  bool isSearchingCustomer = false;

  getCustomer(String mobile) async {
    isSearchingCustomer = true;
    var response = await Api().get(
      "customers/search-data?mobile=$mobile",
      sendCompanyId: true,
    );
    if (response.statusCode == 200) {
      searchCustomerByMobileModel = SearchCustomerByMobileModel.fromJson(response.data);
      isSearchingCustomer = false;
      update();
    }
  }

  /// todo invoice number

  GetDocumentNumberModel? documentNumberModel;
  bool isDocumentNumber = false;

  getInvoiceNumber({bool showLoading = true}) async {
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

  /// todo customer invoice dates
  String filterFromDate = "";
  String filterToDate = "";

  void resolveDefaultDates({required bool isPreInvoice}) {
    final now = DateTime.now();

    if (filterFromDate.isEmpty) {
      final defaultFrom = isPreInvoice
          ? now.add(const Duration(days: 1))
          : now.subtract(const Duration(days: 7));
      filterFromDate = defaultFrom.toIso8601String().split("T").first;
    }

    if (filterToDate.isEmpty) {
      final defaultTo = isPreInvoice
          ? now.add(const Duration(days: 7))
          : now;
      filterToDate = defaultTo.toIso8601String().split("T").first;
    }
  }

  /// todo Customer Pre Invoice filter Api

  RxList<PreBooking> preInvoiceAll = <PreBooking>[].obs;
  RxList<PreBooking> filteredPreInvoice = <PreBooking>[].obs;

  RxString searchRef = ''.obs;
  RxString searchDateTime = ''.obs;
  RxString searchPickup = ''.obs;
  RxString searchDropOff = ''.obs;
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

  CustomerPreInvFilterModel? customerPreInvFilterModel;
  bool isLoadingPreInv = false;

  getCustomersPreInvoiceFilter({bool showToastOnEmpty = true}) async {
    if (selectedCustomerId == null) {
      BotToast.showText(text: "PLEASE SELECT A CUSTOMER FIRST");
      return;
    }

    resolveDefaultDates(isPreInvoice: true);

    final seq = ++_preInvoiceSearchSeq;
    isLoadingPreInv = true;
    // update();

    String pTIds = selectedPaymentTypeIds.isNotEmpty
        ? "[${selectedPaymentTypeIds.join(",")}]"
        : "";

    var response = await Api().get("bookings/customer-pre-invoice-bookings",
      queryParameters: {
        "customer_id": selectedCustomerId.toString(),
        "from_date": filterFromDate,
        "to_date": filterToDate,
        "payment_type_ids": pTIds,
        "ref_number": searchRef.value.toLowerCase(),
        "datetime": searchDateTime.value.toLowerCase(),
        "pickup": searchPickup.value.toLowerCase(),
        "dropoff": searchDropOff.value.toLowerCase(),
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
      customerPreInvFilterModel = CustomerPreInvFilterModel.fromJson(response.data);
      preInvoiceAll.value = customerPreInvFilterModel?.bookings ?? [];
      filteredPreInvoice = preInvoiceAll;

      // recalculateTotalRow(null);

      if (showToastOnEmpty &&
          (customerPreInvFilterModel?.bookings == null || customerPreInvFilterModel!.bookings!.isEmpty)) {
        BotToast.showText(text: "NO BOOKING FOUND!");
      }
      print("API Response: ${response.data}");
    }
    isLoadingPreInv = false;
    update();
  }

  void onSearchPreInvoice() {
    getCustomersPreInvoiceFilter(showToastOnEmpty: false);
  }

  /// todo filter Api
  int? selectedCustomerId;
  Set<String> selectedIds = {};

  // void setDefaultDates() {
  //   DateTime now = DateTime.now();
  //   filterFromDate = DateTime(now.year, now.month, 1).toIso8601String().split("T").first;
  //   filterToDate = now.toIso8601String().split("T").first;
  // }

  RxList<InvBooking> invoiceAll = <InvBooking>[].obs;
  RxList<InvBooking> filteredInvoice = <InvBooking>[].obs;

  RxString searchInvRef = ''.obs;
  RxString searchInvDateTime = ''.obs;
  RxString searchInvPickup = ''.obs;
  RxString searchInvDropOff = ''.obs;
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

  bool isFilteredLoading = false;
  CustomerInvoiceFilterModel? customerInvoiceFilterModel;
  getCustomerInvoiceByFilter({bool showToastOnEmpty = true}) async {
    if (selectedCustomerId == null) {
      BotToast.showText(text: "PLEASE SELECT A CUSTOMER FIRST");
      return;
    }

    resolveDefaultDates(isPreInvoice: false);
    final seq = ++_invoiceSearchSeq;
    isFilteredLoading = true;
    // update();

    String pTIds = selectedPaymentTypeIds.isNotEmpty
        ? "[${selectedPaymentTypeIds.join(",")}]"
        : "";

    var response = await Api().get("bookings/customer-invoice-bookings",
      queryParameters: {
        "customer_id": selectedCustomerId.toString(),
        "from_date": filterFromDate,
        "to_date": filterToDate,
        "payment_type_ids": pTIds,
        "ref_number": searchInvRef.value.toLowerCase(),
        "datetime": searchInvDateTime.value.toLowerCase(),
        "pickup": searchInvPickup.value.toLowerCase(),
        "dropoff": searchInvDropOff.value.toLowerCase(),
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
      customerInvoiceFilterModel = CustomerInvoiceFilterModel.fromJson(response.data);
      invoiceAll.value = customerInvoiceFilterModel?.bookings ?? [];
      filteredInvoice = invoiceAll;

      if (showToastOnEmpty &&
          (customerInvoiceFilterModel?.bookings == null ||
              customerInvoiceFilterModel!.bookings!.isEmpty)) {
        BotToast.showText(text: "NO BOOKING FOUND!");
      }

      print("API Response: ${response.data}");
    }
    isFilteredLoading = false;
    update();
  }

  void onSearchInvoice() {
    getCustomerInvoiceByFilter(showToastOnEmpty: false);
  }

  String calculateTotalCharges(dynamic booking) {
    double parse(dynamic value) =>
        double.tryParse(value?.toString() ?? "0") ?? 0.0;

    double f = parse(booking.fares);
    double pc = parse(booking.parkingCharges);
    double wc = parse(booking.waitingCharges);
    double edc = parse(booking.extraDropCharges);
    double mg = parse(booking.meetAndGreet);
    double cc = parse(booking.congestionCharges);

    double total = f + pc + wc + edc + mg + cc;
    return total.toStringAsFixed(2);
  }

  /// editable cell
  void recalculateTotalRow(dynamic booking) {
    double parse(dynamic value) =>
        double.tryParse(value?.toString() ?? "0") ?? 0.0;

    double f = parse(booking.fares);
    double pc = parse(booking.parkingCharges);
    double wc = parse(booking.waitingCharges);
    double edc = parse(booking.extraDropCharges);
    double mg = parse(booking.meetAndGreet);
    double cc = parse(booking.congestionCharges);

    double total = f + pc + wc + edc + mg + cc;

    booking.totalCharges = double.tryParse(calculateTotalCharges(booking)) ?? 0.0;
    update();
  }

  /// total row

  double parseDouble(dynamic value) => double.tryParse(value?.toString() ?? "0") ?? 0.0;

  double getInvoiceTableColumnTotal(String field) {
    if (selectedIds.isEmpty) return 0.0;

    final List<dynamic> activeSource = customerPreInvFilterModel?.bookings ??
        customerInvoiceFilterModel?.bookings ??
        [];

    final list = activeSource
        .where((b) => selectedIds.contains(b.id?.toString()))
        .toList();

    return _calculateInvoiceListTotal(list, field);
  }

  double getUpdateColumnTotal(String field) {
    final updateItems = customerInvoiceByIdModel?.customerInvoice?.customerInvoiceLineitems;

    if (updateItems == null || updateItems.isEmpty) return 0.0;
    final list =
        updateItems.map((e) => e.booking).where((b) => b != null).toList();

    return _calculateInvoiceListTotal(list, field);
  }

  double _calculateInvoiceListTotal(List<dynamic> list, String field) {
    return list.fold(0.0, (sum, item) {
      return sum +
          parseDouble({
            'fare': item.fares,
            'pc': item.parkingCharges,
            'wc': item.waitingCharges,
            'edc': item.extraDropCharges,
            'mg': item.meetAndGreet,
            'cc': item.congestionCharges,
            'total': calculateTotalCharges(item),
          }[field]);
    });
  }

  updateBookingCharges(dynamic booking) async {
    var formData = {
      "fares": (booking.fares ?? "0").toString(),
      "parking_charges": (booking.parkingCharges ?? "0").toString(),
      "waiting_charges": (booking.waitingCharges ?? "0").toString(),
      "extra_drop_charges": (booking.extraDropCharges ?? "0").toString(),
      "congestion_charges": (booking.congestionCharges ?? "0").toString(),
      "total_charges": (booking.totalCharges ?? "0").toString(),
      "meet_and_greet": (booking.meetAndGreet ?? "0").toString(),
    };
    print("Sending Data: $formData");
    var response = await Api()
        .post(formData, "bookings/fare-charges/${booking.id}", auth: true);
    if (response.statusCode == 200) {
      update();
      BotToast.showText(text: "CHARGES UPDATED SUCCESSFULLY");
    }
  }

  /// todo save Api
  bool isCustomerInvoiceLoad = false;

  saveCustomerInvoice({required String documentTableType}) async {
    isCustomerInvoiceLoad = true;
    update();

    String currentDate = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}".trim();
    String finalInvoiceDate = (customerInvoiceDateController == null || customerInvoiceDateController!.isEmpty)
        ? currentDate
        : customerInvoiceDateController!;

    String finalDueDate = (customerInvoiceDueDateController == null || customerInvoiceDueDateController!.isEmpty)
        ? currentDate
        : customerInvoiceDueDateController!;

    final targetDoc = documentNumberModel?.documentNumbers?.firstWhere(
          (doc) => doc.documentTable == documentTableType,
      orElse: () => DocumentNumber(),
    );

    String invoiceNo = "${targetDoc?.prefix ?? ''}${targetDoc?.endNumber ?? ''}";
    String invoiceType = documentTableType == 'customer_pre_invoice' ? 'pre' : 'post';


    double totalAmount = getInvoiceTableColumnTotal('total');

    var formData = {
      "customer_id": selectedCustomerId,
      "invoice_number": invoiceNo,
      "invoice_date": finalInvoiceDate,
      "invoice_due_date": finalDueDate,
      "from_date": filterFromDate,
      "to_date": filterToDate,
      "invoice_type": invoiceType,
      "amount": totalAmount.toStringAsFixed(2),
      "customer_invoice_lineitems": selectedIds
          .map((id) => {"booking_id": int.tryParse(id) ?? id})
          .toList(),
    };
    print("Submitting Payload: $formData");


    var response = await Api().post(formData, "customer-invoice/add",sendCompanyId: true, auth: true);

    print("SERVER STATUS CODE: ${response.statusCode}");
    print("SERVER RESPONSE DATA: ${response.data}");

    if (response.statusCode == 200) {
      print("Response Data: ${response.data}");
      BotToast.showText(text: "CUSTOMER INVOICE ADDED SUCCESSFULLY!");
      clearCustomerInvoice();

      // selectedIds.clear();
      // customerInvoiceFilterModel?.bookings?.clear();
      getInvoiceNumber();
    }
    isCustomerInvoiceLoad = false;
    update();
  }

  var datePickerKey = 0;

  void _clearCreateSearchQueries() {
    searchRef.value = '';
    searchDateTime.value = '';
    searchPickup.value = '';
    searchDropOff.value = '';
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

  void clearCustomerInvoice() {
    _clearCreateSearchQueries();
    selectedIds.clear();
    selectedPaymentTypeIds.clear();
    customerNameController.clear();
    customerEmailController.clear();
    customerMobileController.clear();
    customerTelephoneController.clear();
    filteredPreInvoice.clear();
    preInvoiceAll.clear();
    isLoadingPreInv = false;
    selectedCustomerId = null;
    customerInvoiceFilterModel = null;
    customerPreInvFilterModel = null;
    datePickerKey++;
    customerInvoiceDateController = "";
    customerInvoiceDueDateController = "";
    filterFromDate = "";
    filterToDate = "";
    update();
  }
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo CREATE CUSTOMER INVOICE functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo LIST OF CUSTOMER INVOICE functionality

  RxBool paid = false.obs;
  final FocusNode paidNode = FocusNode();

  ListOfCustomerInvoiceModel? listOfCustomerInvoiceModel;
  RxBool isLoadingList = false.obs;

  RxList<CustomerInvoice> customerInvoiceListAll = <CustomerInvoice>[].obs;
  RxList<CustomerInvoice> filteredCustomerInvoice = <CustomerInvoice>[].obs;

  RxString searchInvoiceNumber = ''.obs;
  RxString searchCustomer = ''.obs;
  RxString searchDate = ''.obs;
  RxString searchDueDate = ''.obs;
  RxString searchStatus = ''.obs;
  RxString searchAmount = ''.obs;

  getCustomerInvoice({String? invoiceType}) async {
    isLoadingList(true);
    // update();

    final typed = searchStatus.value.trim().toLowerCase();
    final statusParam = paid.value ? "paid" : "unpaid";
    // String statusParam = paid.value == true ? "paid" : "unpaid";
    var response = await Api().get("customer-invoice/get",
        queryParameters: {
          "status": statusParam,
          "invoice_type": invoiceType,
          "invoice_number": searchInvoiceNumber.value.toLowerCase(),
          "invoice_date": searchDate.value.toLowerCase(),
          "invoice_due_date": searchDueDate.value.toLowerCase(),
          "customer": searchCustomer.value.toLowerCase(),
          "amount": searchAmount.value.toLowerCase(),
        }, sendCompanyId: true);

    if (response.statusCode == 200) {
      listOfCustomerInvoiceModel = ListOfCustomerInvoiceModel.fromJson(response.data);
      final invoices = listOfCustomerInvoiceModel?.customerInvoices ?? [];
      customerInvoiceListAll.assignAll(invoices);

      filteredCustomerInvoice.assignAll(
        typed.isEmpty
            ? invoices
            : invoices.where((e) => (e.status ?? "").toLowerCase().contains(typed)),
      );
    }
    isLoadingList(false);
    update();
  }

  void onSearchCustomerInvoice({String? invoiceType}) {
    getCustomerInvoice(invoiceType: invoiceType);
  }

  void clearInvoiceData() {
    searchInvoiceNumber.value = "";
    searchCustomer.value = "";
    searchDate.value = "";
    searchDueDate.value = "";
    searchStatus.value = "";
    searchAmount.value = "";
    paid.value = false;

    listOfCustomerInvoiceModel = null;
    customerInvoiceListAll.clear();
    filteredCustomerInvoice.clear();
    update();
  }
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo LIST OF CUSTOMER INVOICE functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo UPDATE CUSTOMER INVOICE functionality

  var isPaid = false.obs;

  void togglePaidStatus() {
    isPaid.value = !isPaid.value;
  }

  Rxn<UpdateCustomerInvoice> updateInvoice = Rxn<UpdateCustomerInvoice>();
  int? selectedUpdateInvoiceId;

  RxString searchUpdateRef = ''.obs;
  RxString searchUpdateDateTime = ''.obs;
  RxString searchUpdatePickup = ''.obs;
  RxString searchUpdateDropOff = ''.obs;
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

  CustomerInvoiceByIdModel? customerInvoiceByIdModel;
  bool isLoadingUpdate = false;
  SubsDiaryModel? subsDiaryModel;
  Subsidiaries? selectedSubsidiary;
  bool isSubsidiaryLoading = false;

  Future<void> getSubsidiary() async {
    isSubsidiaryLoading = true;
    update();
    try {
      var response = await Api().get("subsidiaries/get", sendCompanyId: true);
      if (response.statusCode == 200) {
        subsDiaryModel = SubsDiaryModel.fromJson(response.data);
        if (subsDiaryModel?.subsidiaries != null &&
            subsDiaryModel!.subsidiaries!.isNotEmpty) {
          selectedSubsidiary = subsDiaryModel!.subsidiaries!.first;
        }
      }
    } catch (e) {
      print("Error fetching subsidiary in CustomerInvoiceController: $e");
    }
    isSubsidiaryLoading = false;
    update();
  }

  void _clearUpdateSearchQueries() {
    searchUpdateRef.value = '';
    searchUpdateDateTime.value = '';
    searchUpdatePickup.value = '';
    searchUpdateDropOff.value = '';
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

  getUpdateCustomerInvoice({selectedId, bool showLoading = true}) async {
    if (selectedId != null) {
      selectedUpdateInvoiceId = selectedId;
      _clearUpdateSearchQueries();
    }

    final invoiceId =
        selectedId ?? selectedUpdateInvoiceId ?? customerInvoiceByIdModel?.customerInvoice?.id;
    if (invoiceId == null) return;

    if (showLoading) {
      isLoadingUpdate = true;
      update();
    }

    try {
      if (subsDiaryModel?.subsidiaries == null ||
          subsDiaryModel!.subsidiaries!.isEmpty) {
        await getSubsidiary();
      }

      var response = await Api().get(
        "customer-invoice/getbyid/$invoiceId",
        queryParameters: {
          "ref_number": searchUpdateRef.value.toLowerCase(),
          "datetime": searchUpdateDateTime.value.toLowerCase(),
          "pickup": searchUpdatePickup.value.toLowerCase(),
          "dropoff": searchUpdateDropOff.value.toLowerCase(),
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
        },
      );

      if (response != null && response.statusCode == 200) {
        customerInvoiceByIdModel = CustomerInvoiceByIdModel.fromJson(response.data);
        updateInvoice.value = customerInvoiceByIdModel?.customerInvoice;

        var data = customerInvoiceByIdModel?.customerInvoice;

        if (subsDiaryModel?.subsidiaries != null &&
            subsDiaryModel!.subsidiaries!.isNotEmpty) {
          selectedSubsidiary = subsDiaryModel!.subsidiaries!.first;
        }

        isPaid.value = (data?.status?.toLowerCase() == "paid");
        if (data?.invoiceDate != null) {
          customerInvoiceDateController =
              "${data!.invoiceDate!.year}-${data.invoiceDate!.month.toString().padLeft(2, '0')}-${data.invoiceDate!.day.toString().padLeft(2, '0')}";
        } else {
          customerInvoiceDateController =
              "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
        }

        if (data?.invoiceDueDate != null) {
          customerInvoiceDueDateController =
              "${data!.invoiceDueDate!.year}-${data.invoiceDueDate!.month.toString().padLeft(2, '0')}-${data.invoiceDueDate!.day.toString().padLeft(2, '0')}";
        } else {
          customerInvoiceDueDateController =
              "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
        }
        updateNameController.text = data?.customer?.name ?? "";
        updateEmailController.text = data?.customer?.email ?? "";
        updateMobileController.text = data?.customer?.mobile ?? "";
        updateTelephoneController.text = data?.customer?.telephone ?? "";
      }
    } finally {
      isLoadingUpdate = false;
      update();
    }
  }

  void onSearchUpdateInvoice() {
    getUpdateCustomerInvoice(showLoading: false);
  }

  /// Save Update customer Invoice

  updateBooking(UpdateCustomerInvoice invoice) async {
    final updateItems =
        customerInvoiceByIdModel?.customerInvoice?.customerInvoiceLineitems;

    List<Map<String, dynamic>> lineItems = [];
    if (updateItems != null && updateItems.isNotEmpty) {
      lineItems = updateItems
          .where((item) => item.booking?.id != null)
          .map((item) => {"booking_id": item.booking!.id})
          .toList();
    }
    double updatedTotalAmount = getUpdateColumnTotal('total');

    var formData = {
      if (invoice.customerId != null) "customer_id": invoice.customerId,
      "invoice_number":
      customerInvoiceByIdModel?.customerInvoice?.invoiceNumber ?? "",
      if (customerInvoiceDateController != null)
        "invoice_date": customerInvoiceDateController,
      if (customerInvoiceDueDateController != null)
        "invoice_due_date": customerInvoiceDueDateController,
      if (invoice.invoiceType != null) "invoice_type": invoice.invoiceType,
      "status": isPaid.value ? "paid" : "unpaid",
      "amount": updatedTotalAmount.toStringAsFixed(2),
      if (invoice.fromDate != null)
        "from_date":
        "${invoice.fromDate!.year}-${invoice.fromDate!.month}-${invoice.fromDate!.day}",
      if (invoice.toDate != null)
        "to_date":
        "${invoice.toDate!.year}-${invoice.toDate!.month}-${invoice.toDate!.day}",
      "customer_invoice_lineitems": lineItems,
    };
    print("Submitting Update Payload: $formData");

    var response = await Api()
        .post(formData, "customer-invoice/update/${invoice.id}", auth: true);

    if (response.statusCode == 200) {
      BotToast.showText(text: "CUSTOMER INVOICE UPDATED SUCCESSFULLY!");

      clearUpdateData();

      getCustomerInvoice();
    }
  }

  void clearUpdateData() {
    customerInvoiceByIdModel = null;
    updateInvoice.value = null;
    selectedUpdateInvoiceId = null;
    _clearUpdateSearchQueries();
    selectedSubsidiary = null;
    customerInvoiceDateController = "";
    customerInvoiceDueDateController =
    "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
    updateNameController.clear();
    updateEmailController.clear();
    updateMobileController.clear();
    updateTelephoneController.clear();
    update();
  }



  ///pdf work

  String _buildInvoiceHtml({
    required UpdateCustomerInvoice mainData,
    Subsidiaries? subsidiaryData,
  }) {
    final accountData = mainData.customer;
    final List lineItems = mainData.customerInvoiceLineitems ?? [];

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

      double fare = double.tryParse(b.fares?.toString() ?? "0") ?? 0.0;
      double pc = double.tryParse(b.parkingCharges?.toString() ?? "0") ?? 0.0;
      double wc = double.tryParse(b.waitingCharges?.toString() ?? "0") ?? 0.0;
      double edc =
          double.tryParse(b.extraDropCharges?.toString() ?? "0") ?? 0.0;
      double mg = double.tryParse(b.meetAndGreet?.toString() ?? "0") ?? 0.0;
      double cc =
          double.tryParse(b.congestionCharges?.toString() ?? "0") ?? 0.0;
      double total = double.tryParse(b.totalCharges?.toString() ?? "0") ?? 0.0;

      totalFare += fare;
      totalPC += pc;
      totalWC += wc;
      totalEDC += edc;
      totalMG += mg;
      totalCC += cc;
      grandTotal += total;

      String formattedDate = "-";
      if (b.pickupDate != null && b.pickupDate.toString().isNotEmpty) {
        try {
          DateTime parsedDate =
              DateFormat("yyyy-M-d").parse(b.pickupDate.toString());
          formattedDate = DateFormat("yyyy-MM-dd").format(parsedDate);
        } catch (_) {
          formattedDate = b.pickupDate.toString();
        }
      }

      String formattedTime = "-";
      if (b.pickupTime != null && b.pickupTime.toString().isNotEmpty) {
        final rawTime = b.pickupTime.toString().split('.')[0];
        formattedTime =
            rawTime.length >= 5 ? rawTime.substring(0, 5) : rawTime;
      }

      tableRows += """
      <tr>
        <td>${b.referenceNumber ?? ""}</td>
        <td>$formattedDate<br>$formattedTime</td>
        <td>${b.vehicleType?.name ?? ""}</td>
        <td>${b.pickup ?? ""}</td>
        <td>${b.dropoff ?? ""}</td>
        <td>${b.journeyType?.journeyType ?? ""}</td>
        <td>${b.paymentType?.name ?? ""}</td>
        <td>£${fare.toStringAsFixed(2)}</td>
        <td>£${pc.toStringAsFixed(2)}</td>
        <td>£${wc.toStringAsFixed(2)}</td>
        <td>£${edc.toStringAsFixed(2)}</td>
        <td>£${mg.toStringAsFixed(2)}</td>
        <td>£${cc.toStringAsFixed(2)}</td>
        <td>£${calculateTotalCharges(b)}</td>
      </tr>
    """;
    }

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

<h2>${customerInvoiceTitle(mainData.invoiceType)}</h2>

<table class="no-border" width="100%" cellpadding="0" cellspacing="0" style="width: 100%; border-collapse: collapse; margin-top: 0; margin-bottom: 20px;">
  <tr>
    <td valign="top" align="left" style="border: none; padding: 0 20px 0 0; text-align: left; vertical-align: top; text-transform: uppercase;">
      <b>EMAIL:</b> ${(subsidiaryData?.email ?? "").toUpperCase()}<br>
      <b>MOBILE:</b> ${subsidiaryData?.emergencyContactNumber ?? ""}<br>
      <b>TELEPHONE:</b> ${subsidiaryData?.telephoneNumber ?? ""}
    </td>
    <td valign="top" align="right" style="border: none; padding: 0 0 0 20px; text-align: right; vertical-align: top; text-transform: uppercase;">
      <table class="no-border" cellpadding="0" cellspacing="0" align="right" style="width: auto; margin: 0 0 0 auto; border-collapse: collapse;">
        <tr>
          <td style="border: none; padding: 0; text-align: left; text-transform: uppercase;">
            <b>CUSTOMER</b> ${accountData?.name ?? ""}<br>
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
  <th>PICKUP</th>
  <th>DROPOFF</th>
  <th>J/T</th>
  <th>P/T</th>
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
  <td colspan="7" class="right">TOTAL</td>
  <td>£${totalFare.toStringAsFixed(2)}</td>
  <td>£${totalPC.toStringAsFixed(2)}</td>
  <td>£${totalWC.toStringAsFixed(2)}</td>
  <td>£${totalEDC.toStringAsFixed(2)}</td>
  <td>£${totalMG.toStringAsFixed(2)}</td>
  <td>£${totalCC.toStringAsFixed(2)}</td>
  <td>£${grandTotal.toStringAsFixed(2)}</td>
</tr>

</tbody>
</table>

<table class="no-border">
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

  Future<UpdateCustomerInvoice?> _resolveCustomerInvoiceData(
    int? invoiceId, {
    bool cacheResult = false,
  }) async {
    var mainData = customerInvoiceByIdModel?.customerInvoice;

    if (invoiceId != null && mainData?.id != invoiceId) {
      var response = await Api().get("customer-invoice/getbyid/$invoiceId");
      if (response.statusCode == 200) {
        final parsed = CustomerInvoiceByIdModel.fromJson(response.data);
        mainData = parsed.customerInvoice;
        if (cacheResult) {
          customerInvoiceByIdModel = parsed;
        }
      } else {
        mainData = null;
      }
    }

    return mainData;
  }

  Future<String> getInvoiceEmailById(int invoiceId) async {
    final mainData = await _resolveCustomerInvoiceData(invoiceId, cacheResult: true);
    return mainData?.customer?.email?.trim() ?? "";
  }

  /// Download PDF
  // Future<void> downloadPdfFile() async {
  //   if (customerInvoiceByIdModel?.customerInvoice == null) {
  //     Get.snackbar("ERROR", "NO INVOICE DATA FOUND TO EXPORT.");
  //     return;
  //   }
  //
  //   final mainData = customerInvoiceByIdModel!.customerInvoice!;
  Future<void> downloadPdfFile({int? invoiceId}) async {
    final mainData = await _resolveCustomerInvoiceData(invoiceId);

    if (mainData == null) {
      Get.snackbar("ERROR", "NO INVOICE DATA FOUND TO EXPORT.");
      return;
    }

    if (selectedSubsidiary == null) {
      await getSubsidiary();
    }
    final subsidiaryData = selectedSubsidiary ??
        (subsDiaryModel?.subsidiaries?.isNotEmpty ?? false
            ? subsDiaryModel!.subsidiaries!.first
            : null);

    final String finalHtml = _buildInvoiceHtml(
      mainData: mainData,
      subsidiaryData: subsidiaryData,
    );

    try {
      final bytes = utf8.encode(finalHtml);
      final blob = html.Blob([bytes], 'text/html');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final filePrefix = isPreCustomerInvoiceType(mainData.invoiceType)
          ? "Customer_Pre_Invoice"
          : "Customer_Invoice";
      html.AnchorElement(href: url)
        ..setAttribute("download", "${filePrefix}_${mainData.invoiceNumber}.html")
        ..click();
      html.Url.revokeObjectUrl(url);
    } catch (e) {
      print("Download Error: $e");
    }
  }

  /// Download Excel
  Future<void> downloadExel() async {
    if (customerInvoiceByIdModel?.customerInvoice == null) {
      BotToast.showText(text: "NO INVOICE DATA FOUND TO EXPORT");
      return;
    }

    final mainData = customerInvoiceByIdModel?.customerInvoice;
    final lineItems = mainData?.customerInvoiceLineitems ?? [];

    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Invoice'];
    excel.delete('Sheet1');

    List<String> headers = [
      "REF #",
      "DATETIME",
      "VEHICLE",
      "PICKUP",
      "DROPOFF",
      "",
      "J/T",
      "P/T",
      "FARE",
      "PC",
      "WC",
      "EDC",
      "M&G",
      "CC",
      "TOTAL",
    ];
    sheetObject
        .appendRow(headers.map((e) => TextCellValue(e.toUpperCase())).toList());

    double grandTotal = 0;

    for (var item in lineItems) {
      final b = item.booking;
      if (b == null) continue;
      double fare = double.tryParse(b.fares?.toString() ?? "0") ?? 0.0;
      double pc = double.tryParse(b.parkingCharges?.toString() ?? "0") ?? 0.0;
      double wc = double.tryParse(b.waitingCharges?.toString() ?? "0") ?? 0.0;
      double edc =
          double.tryParse(b.extraDropCharges?.toString() ?? "0") ?? 0.0;
      double mg = double.tryParse(b.meetAndGreet?.toString() ?? "0") ?? 0.0;
      double cc =
          double.tryParse(b.congestionCharges?.toString() ?? "0") ?? 0.0;
      double total = double.tryParse(b.totalCharges?.toString() ?? "0") ?? 0.0;
      grandTotal += total;

      sheetObject.appendRow([
        TextCellValue(b.referenceNumber ?? ""),
        TextCellValue(b.pickupDate ?? ""),
        TextCellValue(b.pickupTime ?? ""),
        TextCellValue((b.vehicleType?.name ?? "").toUpperCase()),
        TextCellValue((b.pickup ?? "").toUpperCase()),
        TextCellValue((b.dropoff ?? "").toUpperCase()),
        TextCellValue((b.journeyType?.journeyType ?? "").toUpperCase()),
        TextCellValue((b.paymentType?.name ?? "").toUpperCase()),
        DoubleCellValue(fare),
        DoubleCellValue(pc),
        DoubleCellValue(wc),
        DoubleCellValue(edc),
        DoubleCellValue(mg),
        DoubleCellValue(cc),
        DoubleCellValue(double.tryParse(calculateTotalCharges(b).toString()) ?? 0.0)
      ]);
    }

    try {
      var fileBytes = excel.encode();
      final reportName = isPreCustomerInvoiceType(mainData?.invoiceType)
          ? "Customer_Pre_Invoice_Report.xlsx"
          : "Customer_Invoice_Report.xlsx";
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

  /// Delete
  customerInvoiceDelete(int? id, {String? invoiceType}) async {
    var response = await Api().delete("customer-invoice/delete/$id");
    if (response.statusCode == 200) {
      getCustomerInvoice(invoiceType: invoiceType);
      BotToast.showText(text: "CUSTOMER INVOICE DELETED SUCCESSFULLY!");
    }
  }

///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo CUSTOMER INVOICE EMAIL functionality

  bool isLoadingEmail = false;
  Future<bool> sendCustomerInvoiceEmail({required String recipientEmail, int? invoiceId}) async {
    final cleanEmail = recipientEmail.trim();
    if (cleanEmail.isEmpty) {
      BotToast.showText(text: "PLEASE ENTER RECIPIENT EMAIL");
      return false;
    }

    isLoadingEmail = true;
    update();

    try {
      final mainData = await _resolveCustomerInvoiceData(invoiceId);

      if (mainData == null) {
        BotToast.showText(text: "NO INVOICE DATA FOUND TO SEND");
        return false;
      }

      if (selectedSubsidiary == null) {
        await getSubsidiary();
      }

      final subsidiaryData = selectedSubsidiary ??
          (subsDiaryModel?.subsidiaries?.isNotEmpty ?? false
              ? subsDiaryModel!.subsidiaries!.first
              : null);

      final String invoiceHtml = _buildInvoiceHtml(
        mainData: mainData,
        subsidiaryData: subsidiaryData,
      );

      final formData = {
        "subsidiary_id": selectedSubsidiary?.id ?? subsidiaryData?.id,
        "to": cleanEmail,
        "subject": "${customerInvoiceTitle(mainData.invoiceType)} #${(mainData.invoiceNumber ?? '').toUpperCase()}",
        "html": invoiceHtml,
      };

      var response = await Api().post(
          formData,
          "emails/send",
          sendCompanyId: true, auth: true);

      if (response.statusCode == 200) {
        BotToast.showText(text: "INVOICE EMAIL SENT SUCCESSFULLY!");
        return true;
      } else {
        BotToast.showText(text: "FAILED TO SEND EMAIL");
        return false;
      }
    } catch (e) {
      print("Send Email Error: $e");
      BotToast.showText(text: "SOMETHING WENT WRONG WHILE SENDING EMAIL");
      return false;
    } finally {
      isLoadingEmail = false;
      update();
    }
  }
}