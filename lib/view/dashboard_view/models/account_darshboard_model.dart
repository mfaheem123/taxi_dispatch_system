

// To parse this JSON data, do
//
//     final dashboardAccountModel = dashboardAccountModelFromJson(jsonString);

import 'dart:convert';

DashboardAccountModel dashboardAccountModelFromJson(String str) => DashboardAccountModel.fromJson(json.decode(str));

String dashboardAccountModelToJson(DashboardAccountModel data) => json.encode(data.toJson());

class DashboardAccountModel {
  bool? status;
  int? count;
  List<DashboardAccountObject>? accounts;

  DashboardAccountModel({
    this.status,
    this.count,
    this.accounts,
  });

  factory DashboardAccountModel.fromJson(Map<String, dynamic> json) => DashboardAccountModel(
    status: json["status"],
    count: json["count"],
    accounts: json["accounts"] == null
        ? []
        : List<DashboardAccountObject>.from(json["accounts"].map((x) => DashboardAccountObject.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "status": status,
    "count": count,
    "accounts": accounts == null ? [] : List<dynamic>.from(accounts!.map((x) => x.toJson())),
  };
}

class DashboardAccountObject {
  int? id;
  int? subsidiaryId;
  String? accountType;
  String? name;
  String? email;
  String? mobile;
  String? paymentTypes;
  String? information;
  bool? hasEscort;
  bool? hasBookedBy;
  bool? hasOrderNumber;
  String? backgroundColor;
  String? foregroundColor;
  List<DepartmentObject>? departments;
  List<dynamic>? orderNumbers;
  Subsidiary? subsidiary;

  DashboardAccountObject({
    this.id,
    this.subsidiaryId,
    this.accountType,
    this.name,
    this.email,
    this.mobile,
    this.paymentTypes,
    this.information,
    this.hasEscort,
    this.hasBookedBy,
    this.hasOrderNumber,
    this.backgroundColor,
    this.foregroundColor,
    this.departments,
    this.orderNumbers,
    this.subsidiary,
  });

  factory DashboardAccountObject.fromJson(Map<String, dynamic> json) => DashboardAccountObject(
    id: json["id"],
    subsidiaryId: json["subsidiary_id"],
    accountType: json["account_type"],
    name: json["name"],
    email: json["email"],
    mobile: json["mobile"],
    paymentTypes: json["payment_types"],
    information: json["information"],
    hasEscort: json["has_escort"],
    hasBookedBy: json["has_booked_by"],
    hasOrderNumber: json["has_order_number"],
    backgroundColor: json["background_color"],
    foregroundColor: json["foreground_color"],
    departments: json["departments"] == null ? [] : List<DepartmentObject>.from(json["departments"].map((x) => DepartmentObject.fromJson(x))),
    orderNumbers: json["order_numbers"] == null ? [] : List<dynamic>.from(json["order_numbers"]),
    subsidiary: json["subsidiary"] == null ? null : Subsidiary.fromJson(json["subsidiary"]),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "subsidiary_id": subsidiaryId,
    "account_type": accountType,
    "name": name,
    "email": email,
    "mobile": mobile,
    "payment_types": paymentTypes,
    "information": information,
    "has_escort": hasEscort,
    "has_booked_by": hasBookedBy,
    "has_order_number": hasOrderNumber,
    "background_color": backgroundColor,
    "foreground_color": foregroundColor,
    "departments": departments == null ? [] : List<dynamic>.from(departments!.map((x) => x.toJson())),
    "order_numbers": orderNumbers == null ? [] : List<dynamic>.from(orderNumbers!.map((x) => x is Map ? x : {"order_number": x})),
    "subsidiary": subsidiary?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardAccountObject &&
          runtimeType == other.runtimeType &&
          ((id != null && id == other.id) ||
              (id == null && other.id == null && name == other.name));

  @override
  int get hashCode => id?.hashCode ?? name.hashCode;
}

class DepartmentObject {
  int? id;
  String? name;

  DepartmentObject({
    this.id,
    this.name,
  });

  factory DepartmentObject.fromJson(Map<String, dynamic> json) => DepartmentObject(
    id: json["id"],
    name: json["name"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DepartmentObject &&
          runtimeType == other.runtimeType &&
          ((id != null && id == other.id) ||
              (id == null && other.id == null && name == other.name));

  @override
  int get hashCode => id?.hashCode ?? name.hashCode;
}

class Subsidiary {
  int? id;
  String? name;
  String? email;
  String? telephoneNumber;

  Subsidiary({
    this.id,
    this.name,
    this.email,
    this.telephoneNumber,
  });

  factory Subsidiary.fromJson(Map<String, dynamic> json) => Subsidiary(
    id: json["id"],
    name: json["name"],
    email: json["email"],
    telephoneNumber: json["telephone_number"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
    "email": email,
    "telephone_number": telephoneNumber,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Subsidiary &&
          runtimeType == other.runtimeType &&
          ((id != null && id == other.id) ||
              (id == null && other.id == null && name == other.name));

  @override
  int get hashCode => id?.hashCode ?? name.hashCode;
}
