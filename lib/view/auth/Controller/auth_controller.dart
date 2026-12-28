import 'dart:convert';

import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/networks/api.dart';
import 'package:dashboard_new1/routes/app_pages.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import '../../dashboard_view/Controller/dashboard_controller.dart';
import 'package:get_storage/get_storage.dart';
import '../../../alert/cli_extention_alert.dart';
import '../../../alert/driver_login_alert.dart';
import '../../administration/model/user_model.dart';
import '../../setting/model/company_configuration_model.dart';

import '../reminder_payment_alert.dart';

// SOCKET SERVICE IMPORT

class AuthController extends GetxController {
  bool isExpiryAlertShown = false; // Add this line
  final sp = GetStorage();
  RxString currentExtension = "".obs;
  CompanyConfiguration? companyConfiguration;

  static CompanyConfiguration? get activeCompanyConfiguration {
    if (Get.isRegistered<AuthController>()) {
      final auth = Get.find<AuthController>();
      if (auth.companyConfiguration != null) return auth.companyConfiguration;
    }
    final stored = GetStorage().read('company_configuration');
    if (stored is Map<String, dynamic>) {
      return CompanyConfiguration.fromJson(stored);
    }
    if (stored is Map) {
      return CompanyConfiguration.fromJson(Map<String, dynamic>.from(stored));
    }
    return null;
  }

  Future<void> fetchCompanyConfiguration({dynamic subsidiaryId}) async {
    final dynamic resolvedSubId = subsidiaryId ??
        Employee.selectedEmployee?.subsidiaryId ??
        sp.read('userData')?['subsidiary_id'];
    if (resolvedSubId == null) return;

    try {
      final response = await Api().get(
        "company-configuration/subsidiary_id/$resolvedSubId",
      );
      if (response != null &&
          response.statusCode == 200 &&
          response.data != null) {
        final dynamic raw = response.data is String
            ? jsonDecode(response.data as String)
            : response.data;
        final Map<String, dynamic>? jsonMap = raw is Map<String, dynamic>
            ? raw
            : (raw is Map ? Map<String, dynamic>.from(raw) : null);
        if (jsonMap != null) {
          final model = CompanyConfigurationModel.fromJson(jsonMap);
          if (model.companyConfiguration != null) {
            companyConfiguration = model.companyConfiguration;
            sp.write(
              'company_configuration',
              companyConfiguration!.toJson(),
            );
            update();
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching company configuration: $e");
    }
  }

  checkUserStatus() async {
    String? token = sp.read('token');
    if (token != null) {
      var storedUser = sp.read('userData');
      if (storedUser != null) {
        Employee.selectedEmployee = Employee.fromJson(storedUser);


        companyConfiguration ??= activeCompanyConfiguration;

        if (Employee.selectedEmployee?.extensionNumber != null) {
          currentExtension.value = Employee.selectedEmployee!.extensionNumber.toString();
        }
        update();

        fetchCompanyConfiguration(
          subsidiaryId: Employee.selectedEmployee?.subsidiaryId,
        );
        SubscriptionSocketService.initSocket();
        refreshEmployeeExtensions();
      }
    }
  }

  Future<void> refreshEmployeeExtensions() async {
    final emp = Employee.selectedEmployee;
    final empId = emp?.id;
    if (emp == null || empId == null) return;

    try {
      final response = await Api().get(
        'employeeextension/employee-extensions/$empId',
        sendCompanyId: true,
      );
      if (response == null || response.statusCode != 200) return;

      final data = response.data is String
          ? jsonDecode(response.data)
          : response.data;
      if (data is! Map || data['status'] == false) return;

      final rawList = data['employee_extensions'];
      final parsedList = rawList is List
          ? rawList
              .map((x) => EmployeeExtensionItem.fromJson(
                  Map<String, dynamic>.from(x)))
              .toList()
          : <EmployeeExtensionItem>[];

      final previousExtensions = emp.extensionNumbers.join(',');
      emp.employeeExtensions = parsedList;

      if (parsedList.isNotEmpty) {
        final permanentExt = parsedList.firstWhereOrNull(
          (ext) => ext.permanentFlag == true,
        );
        final selectedExtension =
            (permanentExt?.extensionNumber?.trim().isNotEmpty == true)
                ? permanentExt!.extensionNumber!.trim()
                : parsedList.last.extensionNumber?.trim();
        if (selectedExtension != null && selectedExtension.isNotEmpty) {
          emp.extensionNumber = selectedExtension;
          currentExtension.value = selectedExtension;
        }
      } else {
        emp.extensionNumber = null;
        currentExtension.value = "---";
      }

      sp.write('userData', emp.toJson());
      update();

      final updatedExtensions = emp.extensionNumbers.join(',');
      if (updatedExtensions != previousExtensions &&
          Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().connectToCli(sendCompanyId: true);
      }
    } catch (e) {
      debugPrint("refreshEmployeeExtensions error: $e");
    }
  }

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  RxBool PostAuthLoader = false.obs;

  postLoginDetails() async {
    PostAuthLoader(true);
    try {
      //  FCM Token
      String? fcmToken = await FirebaseMessaging.instance.getToken();
      print("FCM Token: $fcmToken");

      var formData = {
        "username": usernameController.text.trim(),
        "password": passwordController.text.trim(),
        "web_device_id": fcmToken ?? "",
      };

      var response = await Api()
          .post(formData, 'employees/login', sendCompanyId: true, auth: false, isProgressShow: true);

      // Api.post returns null when the request never got a response - the
      // backend refusing connections, a handshake timing out. Api has already
      // said so on screen; all that is left here is to stop, rather than read
      // .statusCode off null and land in the catch below, which only
      // debugPrints. That is what made a transient network failure look like
      // a LOGIN button that does nothing at all.
      if (response == null) {
        PostAuthLoader(false);
        return;
      }

      if (response.statusCode == 200) {
        var employeeData = response.data['employee'];
        var token = response.data['token'];
        usernameController.clear();
        passwordController.clear();

        String userRole = "";
        if (employeeData['role'] != null && employeeData['role']['name'] != null) {
          userRole = employeeData['role']['name'].toString();
        } else if (employeeData['role_name'] != null) {
          userRole = employeeData['role_name'].toString();
        }
        sp.write('userRole', userRole);
        sp.write('token', token);
        sp.write('userData', employeeData);

        // --- COMPANY ID SAVE & SOCKET CONNECT ---
        if (employeeData['company_id'] != null) {
          sp.write('company_id', employeeData['company_id'].toString());
        }
        SubscriptionSocketService.initSocket();

        if (employeeData['role_id'] != null) {
          await getRole(id: employeeData['role_id']);
        }

        Employee.selectedEmployee = Employee.fromJson(employeeData);
        await fetchCompanyConfiguration(
          subsidiaryId: employeeData['subsidiary_id'] ??
              Employee.selectedEmployee?.subsidiaryId,
        );

        // The dashboard's controller lives only while someone is signed in.
        DashboardController.register();

        List extensions = employeeData['employee_extensions'] ?? [];

        if (extensions.isNotEmpty) {
          // Check for permanent_flag true extension first
          var permanentExt = extensions.firstWhere(
            (ext) => ext['permanent_flag'] == true || ext['permanent_flag'] == 'true',
            orElse: () => null,
          );

          String selectedExtension = permanentExt != null
              ? permanentExt['extension_number'].toString()
              : extensions.last['extension_number'].toString();

          Employee.selectedEmployee!.extensionNumber = selectedExtension;
          currentExtension.value = selectedExtension;
          print("Extension Found: $selectedExtension");
          Get.offAllNamed(Routes.myHomePage);
          PostAuthLoader(false);
          update();
        } else if (employeeData['extension_number'] != null &&
            employeeData['extension_number'].toString().isNotEmpty) {
          String selectedExtension = employeeData['extension_number'].toString();
          Employee.selectedEmployee!.extensionNumber = selectedExtension;
          currentExtension.value = selectedExtension;
          print("Extension Found: $selectedExtension");
          Get.offAllNamed(Routes.myHomePage);
          PostAuthLoader(false);
          update();
        } else {
          Get.offAllNamed(Routes.myHomePage);
          PostAuthLoader(false);
          Future.delayed(const Duration(milliseconds: 800), () {
            ExtensionAlert.show();
          });
        }
        // Naya Code:
        Future.delayed(const Duration(milliseconds: 600), () {
          checkExpiryDocumentsOnLogin();
        });
      } else {
        PostAuthLoader(false);
        // Error handling behtar karne ke liye response message bhi dikha sakte hain
        BotToast.showText(text: response.data['message'] ?? "Login failed!");
      }
    } catch (e) {
      PostAuthLoader(false);
      BotToast.showText(text: "Login failed. Please try again.");
      debugPrint("Unknown error: $e");
    }

  }
  /// get role
  getRole({id}) async{
    if (id == null) return;
    try {
      var response = await Api().get('authorizations/role/$id');
      if (response != null && response.statusCode == 200) {
        Map<String, dynamic> permissionsMap = response.data['permissions'] ?? {};

        List<String> permissionList = permissionsMap.entries
            .where((entry) => entry.value == true)
            .map((entry) => entry.key)
            .toList();
        sp.write('all_permissions', permissionList);
        List permissions = sp.read('all_permissions') ?? [];
        print(permissions);
        update();
      }
    } catch (e) {
      debugPrint("getRole error: $e");
    }
  }

  /// Guards against a second logout starting while the first is still waiting
  /// on the API. Two runs would each tear the sockets down and each push a
  /// login route, leaving a duplicate screen on the stack.
  bool _isLoggingOut = false;

  Future<void> logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    // Everything sits inside the try so that however it fails - a socket that
    // never connected, a server that never answers - the finally still clears
    // the session and lands on the login screen. Staying signed in is the one
    // outcome a logout must never have.
    try {
      // Torn down BEFORE the token is erased, not after. Every socket and
      // poller below is authenticated with the token still in storage, so
      // closing them first leaves nothing in flight to come back against a
      // session that no longer exists.
      SubscriptionSocketService.closeSocket();

      // The dashboard's own sockets and pollers. They live on the
      // DashboardController, which is put with Get.put(permanent: true) and
      // is only deleted once the login screen is up (see the finally) - without
      // this its CLI /
      // driver-login / driver-busy sockets and its table pollers keep running
      // against a token that is about to be erased.
      //
      // Guarded by isRegistered: logging out from the login screen, or before
      // the dashboard has ever been opened, means there is nothing to close.
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().disposeSockets();
      }

      var rawId = Employee.selectedEmployee?.id;
      if (rawId != null) {
        String empId = rawId.toString();

        // isProgressShow: true suppresses Api.post's full-screen BotToast
        // loader. It is a modal barrier, and anything that stops it closing
        // leaves it over the login screen swallowing taps - signing out must
        // not be able to make signing in impossible.
        final Future<dynamic> call = Api().post(
          {},
          'employees/logout/$empId',
          auth: false,
          isProgressShow: true,
        );

        // Api.post builds a bare Dio() with no connect or receive timeout, so
        // a backend that accepts the connection and then goes quiet would hang
        // this await - and with it the navigation below - indefinitely. The
        // local session is being cleared either way, so there is nothing to
        // gain by waiting longer.
        final response =
            await call.timeout(const Duration(seconds: 8), onTimeout: () => null);

        if (response?.statusCode == 200) {
          BotToast.showText(text: "Logged out successfully");
        }
      }
    } catch (e) {
      // The server-side logout failing must not strand the user in a signed-in
      // shell: the local session is cleared either way, below.
      print("Logout API Error: $e");
    } finally {
      sp.remove('token');
      sp.remove('userData');
      sp.remove('company_id');
      sp.remove('company_configuration');
      companyConfiguration = null;
      Employee.selectedEmployee = null;
      currentExtension.value = "---";
      isExpiryAlertShown = false;
      // The login button returns early while this is true. A logout landing
      // mid sign-in would otherwise leave it stuck, and every later tap on
      // LOGIN would do nothing at all.
      PostAuthLoader(false);
      _isLoggingOut = false;
      update();
      Get.offAllNamed(Routes.loginScreen);
      // Delete the dashboard's controller once the login screen has replaced
      // the signed-in screens — they keep using its text controllers until
      // their route is actually gone (after the transition). Skipped if
      // someone has already signed back in by then.
      Future.delayed(const Duration(milliseconds: 800), () {
        if (sp.read('token') == null) DashboardController.unregister();
      });
    }
  }

  DriverExpiryResponse? driverExpiryResponse;

  checkExpiryDocumentsOnLogin() async {
    if (isExpiryAlertShown) return;
    var response = await Api().get("drivers/driver-expiry-documents",
      sendCompanyId: true,
    );
    if (response.statusCode == 200 ) {
      final expiryData = DriverExpiryResponse.fromJson(response.data);
      print("${response.data} driver API Response API1111111111111111111111111111111111111111111111111111");
      // Condition: Agar Drivers list me items hon to alert show karo
      if (expiryData.status && expiryData.drivers.isNotEmpty) {
        // Safe check: Ensure context exists before showing alert
        if (Get.context != null) {
          DriverExpiryDocumentsAlert.show(Get.context!, expiryData.drivers);
          print("${response.data} driver API Response 22222222222222222222222222222222222222222222");
        }
        // DriverExpiryDocumentsAlert.show(Get.context!, expiryData.drivers);
      }
    }else{
      print("Expiry API Error: $response");

    }
  }


}
