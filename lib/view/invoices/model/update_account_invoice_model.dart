// To parse this JSON data, do
//
//     final updateInvoiceByIdModel = updateInvoiceByIdModelFromJson(jsonString);

import 'dart:convert';

import 'package:intl/intl.dart';

UpdateInvoiceByIdModel updateInvoiceByIdModelFromJson(String str) => UpdateInvoiceByIdModel.fromJson(json.decode(str));

String updateInvoiceByIdModelToJson(UpdateInvoiceByIdModel data) => json.encode(data.toJson());

String? _ymd(DateTime? d) => d == null ? null : DateFormat('yyyy-MM-dd').format(d);

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty) return null;
  final iso = DateTime.tryParse(raw);
  if (iso != null) return iso;
  try {
    return DateFormat("yyyy-M-d").parse(raw);
  } catch (_) {
    return null;
  }
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

num? _toNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  return num.tryParse(value.toString().trim());
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

class UpdateInvoiceByIdModel {
  UpdateInvoiceByIdModelAccountInvoice? accountInvoice;

  UpdateInvoiceByIdModel({
    this.accountInvoice,
  });

  factory UpdateInvoiceByIdModel.fromJson(Map<String, dynamic> json) => UpdateInvoiceByIdModel(
    accountInvoice: json["account_invoice"] == null ? null : UpdateInvoiceByIdModelAccountInvoice.fromJson(json["account_invoice"]),
  );

  Map<String, dynamic> toJson() => {
    "account_invoice": accountInvoice?.toJson(),
  };
}

class UpdateInvoiceByIdModelAccountInvoice {
  bool? status;
  AccountInvoiceAccountInvoice? accountInvoice;

  UpdateInvoiceByIdModelAccountInvoice({
    this.status,
    this.accountInvoice,
  });

  factory UpdateInvoiceByIdModelAccountInvoice.fromJson(Map<String, dynamic> json) => UpdateInvoiceByIdModelAccountInvoice(
    status: json["status"],
    accountInvoice: json["account_invoice"] == null ? null : AccountInvoiceAccountInvoice.fromJson(json["account_invoice"]),
  );

  Map<String, dynamic> toJson() => {
    "status": status,
    "account_invoice": accountInvoice?.toJson(),
  };
}

class AccountInvoiceAccountInvoice {
  int? id;
  int? subsidiaryId;
  int? accountId;
  String? invoiceNumber;
  DateTime? invoiceDate;
  DateTime? invoiceDueDate;
  DateTime? fromDate;
  DateTime? toDate;
  String? invoiceType;
  int? departmentId;
  String? orderNumber;
  String? amount;
  String? status;
  String? createdAt;
  String? updatedAt;
  dynamic stripeCustomerId;
  dynamic stripePaymentId;
  Account? account;
  AccountDepartment? accountDepartment;
  List<AccountInvoiceLineitem>? accountInvoiceLineitems;

  AccountInvoiceAccountInvoice({
    this.id,
    this.subsidiaryId,
    this.accountId,
    this.invoiceNumber,
    this.invoiceDate,
    this.invoiceDueDate,
    this.fromDate,
    this.toDate,
    this.invoiceType,
    this.departmentId,
    this.orderNumber,
    this.amount,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.stripeCustomerId,
    this.stripePaymentId,
    this.account,
    this.accountDepartment,
    this.accountInvoiceLineitems,
  });

  factory AccountInvoiceAccountInvoice.fromJson(Map<String, dynamic> json) => AccountInvoiceAccountInvoice(
    id: _toInt(json["id"]),
    subsidiaryId: _toInt(json["subsidiary_id"]),
    accountId: _toInt(json["account_id"]),
    invoiceNumber: json["invoice_number"]?.toString(),
    invoiceDate: _parseDate(json["invoice_date"]),
    invoiceDueDate: _parseDate(json["invoice_due_date"]),
    fromDate: _parseDate(json["from_date"]),
    toDate: _parseDate(json["to_date"]),
    invoiceType: json["invoice_type"]?.toString(),
    departmentId: _toInt(json["department_id"]),
    orderNumber: json["order_number"]?.toString(),
    amount: json["amount"]?.toString(),
    status: json["status"]?.toString(),
    createdAt: json["created_at"]?.toString(),
    updatedAt: json["updated_at"]?.toString(),
    stripeCustomerId: json["stripe_customer_id"],
    stripePaymentId: json["stripe_payment_id"],
    account: json["account"] == null ? null : Account.fromJson(json["account"]),
    accountDepartment: json["account_department"] == null ? null : AccountDepartment.fromJson(json["account_department"]),
    accountInvoiceLineitems: json["account_invoice_lineitems"] == null ? [] : List<AccountInvoiceLineitem>.from(json["account_invoice_lineitems"]!.map((x) => AccountInvoiceLineitem.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "subsidiary_id": subsidiaryId,
    "account_id": accountId,
    "invoice_number": invoiceNumber,
    // "yyyy-MM-dd", the format fromJson reads back — and null-safe, since a
    // missing date made toJson throw and left the invoice window
    // (utils/new_window.dart) empty.
    "invoice_date": _ymd(invoiceDate),
    "invoice_due_date": _ymd(invoiceDueDate),
    "from_date": _ymd(fromDate),
    "to_date": _ymd(toDate),
    "invoice_type": invoiceType,
    "department_id": departmentId,
    "order_number": orderNumber,
    "amount": amount,
    "status": status,
    "created_at": createdAt,
    "updated_at": updatedAt,
    "stripe_customer_id": stripeCustomerId,
    "stripe_payment_id": stripePaymentId,
    "account": account?.toJson(),
    "account_department": accountDepartment?.toJson(),
    "account_invoice_lineitems": accountInvoiceLineitems == null ? [] : List<dynamic>.from(accountInvoiceLineitems!.map((x) => x.toJson())),
  };
}

class Account {
  int? id;
  int? subsidiaryId;
  dynamic subsidiaryBankAccountId;
  String? accountType;
  bool? closed;
  String? name;
  String? code;
  String? email;
  String? password;
  String? mobile;
  String? telephone;
  String? fax;
  String? website;
  String? accountNumber;
  String? creditCard;
  String? address;
  String? paymentTypes;
  String? information;
  String? contactName;
  String? backgroundColor;
  String? foregroundColor;
  String? agentCommissionType;
  num? agentCommission;
  String? adminFeesType;
  num? adminFees;
  String? accountFeesType;
  num? accountFees;
  bool? hasBookedBy;
  bool? fareController;
  bool? hasEscort;
  bool? hasVat;
  bool? adminFeesVat;
  bool? accountFeesVat;
  bool? hasOrderNumber;
  bool? dispatchCustomerText;
  bool? confirmationText;
  bool? arrivalText;
  bool? clearJobText;
  bool? bankInformation;
  Subsidiary? subsidiary;

  Account({
    this.id,
    this.subsidiaryId,
    this.subsidiaryBankAccountId,
    this.accountType,
    this.closed,
    this.name,
    this.code,
    this.email,
    this.password,
    this.mobile,
    this.telephone,
    this.fax,
    this.website,
    this.accountNumber,
    this.creditCard,
    this.address,
    this.paymentTypes,
    this.information,
    this.contactName,
    this.backgroundColor,
    this.foregroundColor,
    this.agentCommissionType,
    this.agentCommission,
    this.adminFeesType,
    this.adminFees,
    this.accountFeesType,
    this.accountFees,
    this.hasBookedBy,
    this.fareController,
    this.hasEscort,
    this.hasVat,
    this.adminFeesVat,
    this.accountFeesVat,
    this.hasOrderNumber,
    this.dispatchCustomerText,
    this.confirmationText,
    this.arrivalText,
    this.clearJobText,
    this.bankInformation,
    this.subsidiary,
  });

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: _toInt(json["id"]),
    subsidiaryId: _toInt(json["subsidiary_id"]),
    subsidiaryBankAccountId: json["subsidiary_bank_account_id"],
    accountType: json["account_type"]?.toString(),
    closed: json["closed"],
    name: json["name"]?.toString(),
    code: json["code"]?.toString(),
    email: json["email"]?.toString(),
    password: json["password"]?.toString(),
    mobile: json["mobile"]?.toString(),
    telephone: json["telephone"]?.toString(),
    fax: json["fax"]?.toString(),
    website: json["website"]?.toString(),
    accountNumber: json["account_number"]?.toString(),
    creditCard: json["credit_card"]?.toString(),
    address: json["address"]?.toString(),
    paymentTypes: json["payment_types"]?.toString(),
    information: json["information"]?.toString(),
    contactName: json["contact_name"]?.toString(),
    backgroundColor: json["background_color"]?.toString(),
    foregroundColor: json["foreground_color"]?.toString(),
    agentCommissionType: json["agent_commission_type"]?.toString(),
    agentCommission: _toNum(json["agent_commission"]),
    adminFeesType: json["admin_fees_type"]?.toString(),
    adminFees: _toNum(json["admin_fees"]),
    accountFeesType: json["account_fees_type"]?.toString(),
    accountFees: _toNum(json["account_fees"]),
    hasBookedBy: json["has_booked_by"],
    fareController: json["fare_controller"],
    hasEscort: json["has_escort"],
    hasVat: json["has_vat"],
    adminFeesVat: json["admin_fees_vat"],
    accountFeesVat: json["account_fees_vat"],
    hasOrderNumber: json["has_order_number"],
    dispatchCustomerText: json["dispatch_customer_text"],
    confirmationText: json["confirmation_text"],
    arrivalText: json["arrival_text"],
    clearJobText: json["clear_job_text"],
    bankInformation: json["bank_information"],
    subsidiary: json["subsidiary"] == null ? null : Subsidiary.fromJson(json["subsidiary"]),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "subsidiary_id": subsidiaryId,
    "subsidiary_bank_account_id": subsidiaryBankAccountId,
    "account_type": accountType,
    "closed": closed,
    "name": name,
    "code": code,
    "email": email,
    "password": password,
    "mobile": mobile,
    "telephone": telephone,
    "fax": fax,
    "website": website,
    "account_number": accountNumber,
    "credit_card": creditCard,
    "address": address,
    "payment_types": paymentTypes,
    "information": information,
    "contact_name": contactName,
    "background_color": backgroundColor,
    "foreground_color": foregroundColor,
    "agent_commission_type": agentCommissionType,
    "agent_commission": agentCommission,
    "admin_fees_type": adminFeesType,
    "admin_fees": adminFees,
    "account_fees_type": accountFeesType,
    "account_fees": accountFees,
    "has_booked_by": hasBookedBy,
    "fare_controller": fareController,
    "has_escort": hasEscort,
    "has_vat": hasVat,
    "admin_fees_vat": adminFeesVat,
    "account_fees_vat": accountFeesVat,
    "has_order_number": hasOrderNumber,
    "dispatch_customer_text": dispatchCustomerText,
    "confirmation_text": confirmationText,
    "arrival_text": arrivalText,
    "clear_job_text": clearJobText,
    "bank_information": bankInformation,
    "subsidiary": subsidiary?.toJson(),
  };
}

class Subsidiary {
  int? id;
  String? name;
  String? logo;
  String? backgroundColor;
  String? foregroundColor;
  String? telephoneNumber;
  String? emergencyContactNumber;
  String? email;
  String? fax;
  String? website;
  String? address;
  String? sortCode;
  String? accountNumber;
  String? accountTitle;
  String? bank;
  String? companyNumber;
  String? vatNumber;
  String? iban;
  String? balance;
  String? currency;
  String? webAccessToken;
  String? mobileAccessToken;
  int? maximumDrivers;
  int? activeDrivers;
  double? addressLatitude;
  double? addressLongitude;

  Subsidiary({
    this.id,
    this.name,
    this.logo,
    this.backgroundColor,
    this.foregroundColor,
    this.telephoneNumber,
    this.emergencyContactNumber,
    this.email,
    this.fax,
    this.website,
    this.address,
    this.sortCode,
    this.accountNumber,
    this.accountTitle,
    this.bank,
    this.companyNumber,
    this.vatNumber,
    this.iban,
    this.balance,
    this.currency,
    this.webAccessToken,
    this.mobileAccessToken,
    this.maximumDrivers,
    this.activeDrivers,
    this.addressLatitude,
    this.addressLongitude,
  });

  factory Subsidiary.fromJson(Map<String, dynamic> json) => Subsidiary(
    id: _toInt(json["id"]),
    name: json["name"]?.toString(),
    logo: json["logo"]?.toString(),
    backgroundColor: json["background_color"]?.toString(),
    foregroundColor: json["foreground_color"]?.toString(),
    telephoneNumber: json["telephone_number"]?.toString(),
    emergencyContactNumber: json["emergency_contact_number"]?.toString(),
    email: json["email"]?.toString(),
    fax: json["fax"]?.toString(),
    website: json["website"]?.toString(),
    address: json["address"]?.toString(),
    sortCode: json["sort_code"]?.toString(),
    accountNumber: json["account_number"]?.toString(),
    accountTitle: json["account_title"]?.toString(),
    bank: json["bank"]?.toString(),
    companyNumber: json["company_number"]?.toString(),
    vatNumber: json["vat_number"]?.toString(),
    iban: json["iban"]?.toString(),
    balance: json["balance"]?.toString(),
    currency: json["currency"]?.toString(),
    webAccessToken: json["web_access_token"]?.toString(),
    mobileAccessToken: json["mobile_access_token"]?.toString(),
    maximumDrivers: _toInt(json["maximum_drivers"]),
    activeDrivers: _toInt(json["active_drivers"]),
    addressLatitude: _toDouble(json["address_latitude"]),
    addressLongitude: _toDouble(json["address_longitude"]),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
    "logo": logo,
    "background_color": backgroundColor,
    "foreground_color": foregroundColor,
    "telephone_number": telephoneNumber,
    "emergency_contact_number": emergencyContactNumber,
    "email": email,
    "fax": fax,
    "website": website,
    "address": address,
    "sort_code": sortCode,
    "account_number": accountNumber,
    "account_title": accountTitle,
    "bank": bank,
    "company_number": companyNumber,
    "vat_number": vatNumber,
    "iban": iban,
    "balance": balance,
    "currency": currency,
    "web_access_token": webAccessToken,
    "mobile_access_token": mobileAccessToken,
    "maximum_drivers": maximumDrivers,
    "active_drivers": activeDrivers,
    "address_latitude": addressLatitude,
    "address_longitude": addressLongitude,
  };
}

class AccountDepartment {
  int? id;
  String? name;

  AccountDepartment({
    this.id,
    this.name,
  });

  factory AccountDepartment.fromJson(Map<String, dynamic> json) => AccountDepartment(
    id: json["id"],
    name: json["name"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
  };
}

class AccountInvoiceLineitem {
  int? id;
  Booking? booking;
  int? bookingId;
  int? accountInvoiceId;

  AccountInvoiceLineitem({
    this.id,
    this.booking,
    this.bookingId,
    this.accountInvoiceId,
  });

  factory AccountInvoiceLineitem.fromJson(Map<String, dynamic> json) => AccountInvoiceLineitem(
    id: json["id"],
    booking: json["booking"] == null ? null : Booking.fromJson(json["booking"]),
    bookingId: json["booking_id"],
    accountInvoiceId: json["account_invoice_id"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "booking": booking?.toJson(),
    "booking_id": bookingId,
    "account_invoice_id": accountInvoiceId,
  };
}

class Booking {
  int? id;
  String? name;
  double? fares;
  String? pickup;
  String? dropoff;
  String? viapoints;
  String? department;
  String? pickupDate;
  String? pickupTime;
  JourneyType? journeyType;
  dynamic orderNumber;
  AccountDepartment? paymentType;
  VehicleType? vehicleType;
  double? companyPrice;
  double? totalCharges;
  double? meetAndGreet;
  double? parkingCharges;
  double? waitingCharges;
  String? referenceNumber;
  double? congestionCharges;
  double? extraDropCharges;

  Booking({
    this.id,
    this.name,
    this.fares,
    this.pickup,
    this.dropoff,
    this.viapoints,
    this.department,
    this.pickupDate,
    this.pickupTime,
    this.journeyType,
    this.orderNumber,
    this.paymentType,
    this.vehicleType,
    this.companyPrice,
    this.totalCharges,
    this.meetAndGreet,
    this.parkingCharges,
    this.waitingCharges,
    this.referenceNumber,
    this.congestionCharges,
    this.extraDropCharges,
  });

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: _toInt(json["id"]),
    name: json["name"]?.toString(),
    fares: _toDouble(json["fares"]),
    pickup: json["pickup"]?.toString(),
    dropoff: json["dropoff"]?.toString(),
    viapoints: json["viapoints"]?.toString(),
    department: json["department"] is Map ? json["department"]["name"]?.toString() : json["department"]?.toString(),
    pickupDate: json["pickup_date"]?.toString(),
    pickupTime: json["pickup_time"]?.toString(),
    journeyType: json["journey_type"] == null ? null : JourneyType.fromJson(json["journey_type"]),
    orderNumber: json["order_number"],
    paymentType: json["payment_type"] == null ? null : AccountDepartment.fromJson(json["payment_type"]),
    vehicleType: json["vehicle_type"] == null ? null : VehicleType.fromJson(json["vehicle_type"]),
    companyPrice: _toDouble(json["company_price"]),
    totalCharges: _toDouble(json["total_charges"]),
    meetAndGreet: _toDouble(json["meet_and_greet"]),
    parkingCharges: _toDouble(json["parking_charges"]),
    waitingCharges: _toDouble(json["waiting_charges"]),
    referenceNumber: json["reference_number"]?.toString(),
    congestionCharges: _toDouble(json["congestion_charges"]),
    extraDropCharges: _toDouble(json["extra_drop_charges"]),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
    "fares": fares,
    "pickup": pickup,
    "dropoff": dropoff,
    "viapoints": viapoints,
    "department": department,
    "pickup_date": pickupDate,
    "pickup_time": pickupTime,
    "journey_type": journeyType?.toJson(),
    "order_number": orderNumber,
    "payment_type": paymentType?.toJson(),
    "vehicle_type": vehicleType?.toJson(),
    "company_price": companyPrice,
    "total_charges": totalCharges,
    "meet_and_greet": meetAndGreet,
    "parking_charges": parkingCharges,
    "waiting_charges": waitingCharges,
    "reference_number": referenceNumber,
    "congestion_charges": congestionCharges,
    "extra_drop_charges": extraDropCharges,
  };
}

class JourneyType {
  String? journeyType;

  JourneyType({
    this.journeyType,
  });

  factory JourneyType.fromJson(Map<String, dynamic> json) => JourneyType(
    journeyType: json["journey_type"],
  );

  Map<String, dynamic> toJson() => {
    "journey_type": journeyType,
  };
}

class VehicleType {
  String? name;

  VehicleType({
    this.name,
  });

  factory VehicleType.fromJson(Map<String, dynamic> json) => VehicleType(
    name: json["name"],
  );

  Map<String, dynamic> toJson() => {
    "name": name,
  };
}
