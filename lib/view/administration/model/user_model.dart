// To parse this JSON data, do
//
//     final userModel = userModelFromJson(jsonString);

import 'dart:convert';

UserModel userModelFromJson(String str) => UserModel.fromJson(json.decode(str));

String userModelToJson(UserModel data) => json.encode(data.toJson());

class UserModel {
  bool? status;
  int? page;
  int? limit;
  int? total;
  int? totalPages;
  int? count;
  List<Employee>? employees;

  UserModel({
    this.status,
    this.page,
    this.limit,
    this.total,
    this.totalPages,
    this.count,
    this.employees,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    status: json["status"],
    page: json["page"],
    limit: json["limit"],
    total: json["total"],
    totalPages: json["total_pages"],
    count: json["count"],
    employees: json["employees"] == null ? [] : List<Employee>.from(json["employees"]!.map((x) => Employee.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "status": status,
    "page": page,
    "limit": limit,
    "total": total,
    "total_pages": totalPages,
    "count": count,
    "employees": employees == null ? [] : List<dynamic>.from(employees!.map((x) => x.toJson())),
  };
}

class Employee {
  static Employee? selectedEmployee;
  int? id;
  int? subsidiaryId;
  int? roleId;
  int? companyId;
  String? username;
  String? password;
  String? email;
  String? phone;
  String? fax;
  dynamic image;
  dynamic webDeviceId;
  dynamic mobileDeviceId;
  dynamic extensionNumber;
  bool? releaseNoteViewed;
  String? createdAt;
  String? updatedAt;
  String? confirmpassword;
  bool? active;
  bool? alldrivers;
  bool? allbookings;
  bool? allaccounts;
  bool? callreceiver;
  bool? allowtransferbookings;
  String? roleName;
  String? subsidiaryName;
  Role? role;
  Role? subsidiary;
  List<EmployeeExtensionItem>? employeeExtensions;

  Employee({
    this.id,
    this.subsidiaryId,
    this.roleId,
    this.companyId,
    this.username,
    this.password,
    this.email,
    this.phone,
    this.fax,
    this.image,
    this.webDeviceId,
    this.mobileDeviceId,
    this.extensionNumber,
    this.releaseNoteViewed,
    this.createdAt,
    this.updatedAt,
    this.confirmpassword,
    this.active,
    this.alldrivers,
    this.allbookings,
    this.allaccounts,
    this.callreceiver,
    this.allowtransferbookings,
    this.roleName,
    this.subsidiaryName,
    this.role,
    this.subsidiary,
    this.employeeExtensions,
  });

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
    id: json["id"] is String ? int.tryParse(json["id"]) : json["id"],
    subsidiaryId: json["subsidiary_id"],
    roleId: json["role_id"],
    companyId: json["company_id"],
    username: json["username"],
    password: json["password"],
    email: json["email"],
    phone: json["phone"],
    fax: json["fax"],
    image: json["image"],
    webDeviceId: json["web_device_id"],
    mobileDeviceId: json["mobile_device_id"],
    extensionNumber: json["extension_number"],
    releaseNoteViewed: json["release_note_viewed"],
    createdAt: json["created_at"],
    updatedAt: json["updated_at"],
    confirmpassword: json["confirmpassword"],
    active: json["active"],
    alldrivers: json["alldrivers"],
    allbookings: json["allbookings"],
    allaccounts: json["allaccounts"],
    callreceiver: json["callreceiver"],
    allowtransferbookings: json["allowtransferbookings"],
    roleName: json["role_name"] ?? (json["role"] is Map ? json["role"]["name"] : null),
    subsidiaryName: json["subsidiary_name"] ?? (json["subsidiary"] is Map ? json["subsidiary"]["name"] : null),
    role: json["role"] == null ? null : Role.fromJson(Map<String, dynamic>.from(json["role"])),
    subsidiary: json["subsidiary"] == null ? null : Role.fromJson(Map<String, dynamic>.from(json["subsidiary"])),
    employeeExtensions: json["employee_extensions"] == null
        ? []
        : List<EmployeeExtensionItem>.from(
            (json["employee_extensions"] as List)
                .map((x) => EmployeeExtensionItem.fromJson(Map<String, dynamic>.from(x)))),
  );

  List<String> get extensionNumbers {
    final seen = <String>{};
    final result = <String>[];
    if (employeeExtensions != null && employeeExtensions!.isNotEmpty) {
      for (final item in employeeExtensions!) {
        final ext = item.extensionNumber?.trim();
        if (ext != null && ext.isNotEmpty && seen.add(ext)) {
          result.add(ext);
        }
      }
    }
    if (result.isEmpty) {
      final fallback = extensionNumber?.toString().trim();
      if (fallback != null && fallback.isNotEmpty) {
        result.add(fallback);
      }
    }
    return result;
  }

  String get extensionsDisplay =>
      extensionNumbers.isNotEmpty ? extensionNumbers.join(', ') : "---";

  Map<String, dynamic> toJson() => {
    "id": id,
    "subsidiary_id": subsidiaryId,
    "role_id": roleId,
    "company_id": companyId,
    "username": username,
    "password": password,
    "email": email,
    "phone": phone,
    "fax": fax,
    "image": image,
    "web_device_id": webDeviceId,
    "mobile_device_id": mobileDeviceId,
    "extension_number": extensionNumber,
    "release_note_viewed": releaseNoteViewed,
    "created_at": createdAt,
    "updated_at": updatedAt,
    "confirmpassword": confirmpassword,
    "active": active,
    "alldrivers": alldrivers,
    "allbookings": allbookings,
    "allaccounts": allaccounts,
    "callreceiver": callreceiver,
    "allowtransferbookings": allowtransferbookings,
    "role_name": roleName,
    "subsidiary_name": subsidiaryName,
    "role": role?.toJson(),
    "subsidiary": subsidiary?.toJson(),
    "employee_extensions": employeeExtensions == null
        ? []
        : List<dynamic>.from(employeeExtensions!.map((x) => x.toJson())),
  };
}

class EmployeeExtensionItem {
  int? id;
  int? employeeId;
  String? extensionNumber;
  bool? permanentFlag;
  int? companyId;
  ExtensionEmployee? employee;

  EmployeeExtensionItem({
    this.id,
    this.employeeId,
    this.extensionNumber,
    this.permanentFlag,
    this.companyId,
    this.employee,
  });

  factory EmployeeExtensionItem.fromJson(Map<String, dynamic> json) => EmployeeExtensionItem(
    id: json["id"] is String ? int.tryParse(json["id"]) : json["id"],
    employeeId: json["employee_id"] is String ? int.tryParse(json["employee_id"]) : json["employee_id"],
    extensionNumber: json["extension_number"]?.toString(),
    permanentFlag: json["permanent_flag"] == null
        ? null
        : (json["permanent_flag"] == true || json["permanent_flag"] == 'true'),
    companyId: json["company_id"] is String ? int.tryParse(json["company_id"]) : json["company_id"],
    employee: json["employee"] == null
        ? null
        : ExtensionEmployee.fromJson(Map<String, dynamic>.from(json["employee"])),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "employee_id": employeeId,
    "extension_number": extensionNumber,
    "permanent_flag": permanentFlag,
    "company_id": companyId,
    "employee": employee?.toJson(),
  };
}

class ExtensionEmployee {
  int? id;
  String? username;

  ExtensionEmployee({
    this.id,
    this.username,
  });

  factory ExtensionEmployee.fromJson(Map<String, dynamic> json) => ExtensionEmployee(
    id: json["id"] is String ? int.tryParse(json["id"]) : json["id"],
    username: json["username"]?.toString(),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "username": username,
  };
}

class Role {
  String? name;

  Role({
    this.name,
  });

  factory Role.fromJson(Map<String, dynamic> json) => Role(
    name: json["name"],
  );

  Map<String, dynamic> toJson() => {
    "name": name,
  };
}
