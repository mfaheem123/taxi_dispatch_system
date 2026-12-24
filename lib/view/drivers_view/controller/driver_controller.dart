import 'dart:convert';
import 'dart:math';
import 'package:collection/collection.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:dashboard_new1/component/networks/api.dart';
import 'package:dashboard_new1/view/drivers_view/driver/login_drivers/driver_login_logout_model.dart';
import 'package:dashboard_new1/view/drivers_view/model/driver_commission_filter_model.dart';
import 'package:dashboard_new1/view/drivers_view/model/list_drivers_model.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:excel/excel.dart';
import 'dart:html' as html;

import 'package:path_provider/path_provider.dart';

import '../../../Model/driver_models/driver_model.dart' hide Driver;

import 'package:file_picker/file_picker.dart';
import '../../../Model/driver_models/single_driver_model.dart' as singleDriver;
import '../../../Model/image_model.dart';
import '../../../component/color.dart';
import '../../administration/model/list_subsDiary.dart';
import '../../customer/model/restricDriver.dart';
import '../../dashboard_view/Controller/dashboard_controller.dart';
import '../driver/bulk_drivers/bulk_driver_preview.dart';
import '../driver/create_driver_form/driver_form.dart';
import '../driver/driver_app_features/driver_app_future_model.dart';
import '../model/driver_attribute_model.dart';
import '../model/driver_audit_model.dart';
import '../model/create_driver_rent_model.dart';
import '../model/driver_commission_alert_model.dart';
import '../model/driver_commission_payment_model.dart';
import '../model/driver_commission_model.dart';
import '../model/driver_form_model.dart';
import 'package:dio/dio.dart';
import 'package:dio/dio.dart' as dio;

import '../model/driver_rent_alt_model.dart';

import '../model/driver_rent_filter_model.dart';
import '../model/driver_rent_model.dart';
import '../model/get_bulk_commission_model.dart';
import '../model/get_bulk_rent_model.dart';
import '../model/get_driver_pay_model.dart';
import '../model/list_driver_commission_model.dart';
import '../model/update_driver_commission_model.dart';
import '../model/update_driver_rent_model.dart';

class DriverController extends GetxController {
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo create driver form functionality

  /// RxBool variable
  RxBool hasPDA = false.obs;
  RxBool rentPaid = false.obs;
  RxBool isActive = false.obs;
  RxBool vehicleInformation = false.obs;

  String? driverType;
  // String driverType = 'COMMISSION';
  String? dobDate = "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
  String? vehicleStartDate = "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
  String? vehicleEndeDate = "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
  String? startDate = "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";
  String? endDate = "${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}";

  /// text editing controller
  final driverUserNameController = TextEditingController();
  final driverPasswordController = TextEditingController();
  final driverFullNameController = TextEditingController();
  final driverEmailController = TextEditingController();
  final driverMobileController = TextEditingController();
  final driverTelController = TextEditingController();
  final driverNLController = TextEditingController();
  final driverCommissionController = TextEditingController();
  final driverRendLimitController = TextEditingController();
  final driverBalanceController = TextEditingController();
  final driverAddressController = TextEditingController();
  final vehicleNameController = TextEditingController();
  final vehicleMakeController = TextEditingController();
  final vehicleModelController = TextEditingController();
  final vehicleColorController = TextEditingController();
  final vehicleOwnerController = TextEditingController();
  final vehicleLogBookController = TextEditingController();

  String formatted = DateFormat("yyyy-MM-dd").format(DateTime.now());

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>table data
  var rows = <DocumentRow>[
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "PHC VEHICLE",
        paramTitle: "PHC_VEHICLE",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "PHC DRIVER",
        paramTitle: "PHC_DRIVER",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "MOT",
        paramTitle: "MOT",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "MOT 2",
        paramTitle: "MOT2",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "INSURANCE",
        paramTitle: "INSURANCE",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "LICENSE",
        paramTitle: "LICENCE",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "ROAD TAX",
        paramTitle: "ROAD_TAX",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "V5 REGISTRATION",
        paramTitle: "V5_REGISTRATION",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
    DocumentRow(
        batchNo: TextEditingController(),
        documentTitle: "RENTAL AGREEMENT",
        paramTitle: "RENTAL_AGREEMENT",
        expiryDate: DateFormat("yyyy-MM-dd")
            .parse(DateFormat("yyyy-MM-dd").format(DateTime.now())),
        expiryTime: TextEditingController(text: "00:00")),
  ].obs;

  // void addEmptyRow() {
  //   rows.add(DocumentRow());
  // }

  void updateExpiryDate(int index, DateTime date) {
    rows[index].expiryDate = date;
    rows.refresh();
  }

  void updateExpiryTime(int index, dynamic time) {
    if (time == null) return;
    rows[index].expiryTime.text = time.toString();
    rows.refresh();
  }


  void addDocument(int index) async {
    await pickImage(singleImg: "profileImg", docImg: "docImg");
    rows[index].fileName = docImgg;
    rows.refresh();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>shift alert controllers
  List shiftList = <ShiftAlertClass>[].obs;
  List noteList = <NoteAlertClass>[].obs;
  RxList<DriverAttribute> selectedAttributeList = <DriverAttribute>[].obs;
  final notesCtrl = TextEditingController();

  /// Rx String variable
  RxString? fileName;
  ImageModel? profileImg;
  ImageModel? docImgg;

  /// List variables
  List<ImageModel> imageList = [];

  Uint8List? imageBytes;

  Future<void> pickImage({singleImg, docImg}) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result != null && result.files.single.bytes != null) {
      if (singleImg == null) {
        imageList.clear();
        imageList.insert(
            0,
            ImageModel(
                name: result.files.single.name,
                bytes: result.files.single.bytes!,
                path: result.files.single.path));
        // imageList.add(ImageModel(
        //     name: result.files.single.name,
        //     bytes: result.files.single.bytes!,
        //     path: result.files.single.path));
      } else {
        if (docImg == "docImg") {
          docImgg = ImageModel(
              name: result.files.single.name,
              bytes: result.files.single.bytes!,
              path: result.files.single.path);
        } else {
          profileImg = ImageModel(
              name: result.files.single.name,
              bytes: result.files.single.bytes!,
              path: result.files.single.path);
        }
      }
    }
    update();
  }

  DriverFormModel? getCombineVehicleData;
  SubsidiaryObject? companyType;
  SubsidiaryObject? selectCompanyVehicle;
  CompanyVehicleObject? vehicleType;

  RxBool getCombineVehicleLoading = false.obs;

  getCombineVehicle({id}) async {
    getCombineVehicleLoading(true);
    var response = await Api().get("driver-combine/get", sendCompanyId: true);
    if (response.statusCode == 200) {
      getCombineVehicleData = DriverFormModel.fromJson(response.data);
      if (id != null) {
        driverDataBinding(id);
      }
      getCombineVehicleLoading(false);
      update();
    }
  }

  addDriverFtn() async {
    try {
      // 🧩 Step 1: Prepare multipart image files
      final Map<String, dio.MultipartFile> rowsImageList = {};

      var profileImage;
      var docImages;

      if (profileImg != null) {
        profileImage = await dio.MultipartFile.fromBytes(
          profileImg!.bytes,
          filename: profileImg!.name,
        );
      }

      if (vehicleInformation.value == false) {
        for (final action in rows) {
          if (action.fileName != null && action.fileName!.bytes.isNotEmpty) {
            rowsImageList["${action.paramTitle}_DOCUMENT"] =
            await dio.MultipartFile.fromBytes(
              action.fileName!.bytes,
              filename: action.fileName!.name,
            );
          }
        }
      }

      if (imageList.isNotEmpty) {
        docImages = await dio.MultipartFile.fromBytes(
          imageList[0].bytes,
          filename: imageList[0].name,
        );
      }

      // 🧾 Step 2: Prepare base data (normal form fields)
      final Map<String, dynamic> baseData = {
        if (profileImage != null) "image": profileImage,
        if (docImages != null) "log_book_document": docImages,
        "has_pda": hasPDA.value,
        "rent_paid": rentPaid.value,
        "active": isActive.value,
        if (companyType != null) "subsidiary_id": companyType!.id,
        "username": driverUserNameController.text.trim(),
        "name": driverFullNameController.text.trim(),
        "dob": dobDate,
        "email": driverEmailController.text.trim(),
        "mobile": driverMobileController.text.trim(),
        "telephone": driverTelController.text.trim(),
        if (driverType != null) "driver_type": driverType,
        "driver_commission": driverCommissionController.text.trim(),
        "rent_limit": driverRendLimitController.text.trim(),
        "balance": driverBalanceController.text.trim(),
        "address": driverAddressController.text.trim(),
        "use_company_vehicle": vehicleInformation.value,
        "start_date": startDate,
        "end_date": endDate,
        "ni": driverNLController.text.trim(),
        if (noteList.isNotEmpty) "notes": noteList,
        if (vehicleInformation.value == false)
          "vehicle": {
            if (selectCompanyVehicle != null)
              "vehicle_type_id": selectCompanyVehicle!.id,
            "vehicle_number": vehicleNameController.text,
            "make": vehicleMakeController.text,
            "model": vehicleModelController.text,
            "color": vehicleColorController.text,
            "owner": vehicleOwnerController.text,
            "start_date": vehicleStartDate,
            "end_date": vehicleEndeDate,
            "log_book_number": vehicleLogBookController.text
          },
        if (vehicleInformation.value) "company_vehicle_id": vehicleType!.id,
      };

      // ✅ PASSWORD SAFE FIX
      if (driverPasswordController.text.trim().isNotEmpty) {
        baseData["password"] = driverPasswordController.text.trim();
      }

      // 🧠 Step 3: Convert each row into JSON string (to preserve structure)
      if (vehicleInformation.value == false) {
        for (final action in rows) {
          if (action.paramTitle == null) continue; // safety guard

          String expiryFormatted = "";
          if (action.expiryDate != null) {
            try {
              expiryFormatted =
                  DateFormat("yyyy-MM-dd").format(action.expiryDate!);
            } catch (_) {
              expiryFormatted = "";
            }
          }

          final Map<String, dynamic> rowJson = {
            "${action.paramTitle!.toLowerCase()}_number": action.batchNo.text,
            "${action.paramTitle!.toLowerCase()}_expiry": expiryFormatted,
            "${action.paramTitle!.toLowerCase()}_expiry_time":
            action.expiryTime.text,
          };

          // 🔹 Encode to JSON string so it doesn't flatten
          baseData[action.paramTitle.toString()] = jsonEncode(rowJson);
        }

        // 🖼️ Step 4: Merge image files
        baseData.addAll(rowsImageList);
      }

      print(shiftList);
      if (shiftList.isNotEmpty) {
        List<Map<String, dynamic>> allShifts = [];

        for (final action in shiftList) {
          final Map<String, dynamic> rowJson = {
            "name": action.shiftTitle,
            "start_time": action.startTime,
            "end_time": action.endTime,
          };

          allShifts.add(rowJson);
        }
        baseData["shifts"] = jsonEncode(allShifts);
      }

      if (noteList.isNotEmpty) {
        List<Map<String, dynamic>> allNotes = [];

        for (final action in noteList) {
          final Map<String, dynamic> rowJson = {
            "note": action.notesTitle,
            "created_at": action.createdItTime,
            "created_by": action.createdByTime,
          };

          allNotes.add(rowJson);
        }

        baseData["notes"] = jsonEncode(allNotes);
      }

      if (selectedAttributeList.isNotEmpty) {
        List<Map<String, dynamic>> allAttributes = [];

        for (final item in selectedAttributeList) {
          final Map<String, dynamic> rowJson = {
            "id": item.id,
            "attribute_name": item.attributeName,
            "short_name": item.shortName,
          };

          allAttributes.add(rowJson);
        }

        baseData["attributes"] = jsonEncode(allAttributes);
      }

      // 📦 Step 5: Create FormData
      final formData = dio.FormData.fromMap(baseData);

      // 🧭 Debug log
      print("✅ Final FormData:");
      formData.fields.forEach((field) {
        print("${field.key}: ${field.value}");
      });
      var response = await Api().post(
        formData,
        singleDriverData != null
            ? "drivers/edit/${singleDriverData!.driver!.id}"
            : "drivers/add",
        multiPart: true,
        sendCompanyId: true,
      );
      if (response.statusCode == 200) {
        clearAddDriverData();
        BotToast.showText(text: response.data['message']);
      }
    } catch (e, stack) {
      print("❌ Error in addDriverFtn: $e");
      print(stack);
    }
  }



  clearAddDriverData() async {
    driverRendLimitController.clear();
    driverBalanceController.clear();
    driverAddressController.clear();
    vehicleNameController.clear();
    vehicleLogBookController.clear();
    vehicleMakeController.clear();
    vehicleModelController.clear();
    vehicleColorController.clear();
    vehicleOwnerController.clear();
    driverUserNameController.clear();
    driverPasswordController.clear();
    driverFullNameController.clear();
    driverEmailController.clear();
    driverMobileController.clear();
    driverTelController.clear();
    driverCommissionController.clear();
    driverNLController.clear();
    startDate = null;
    endDate = null;
    dobDate = null;
    vehicleStartDate = null;
    vehicleEndeDate = null;
    hasPDA.value = false;
    rentPaid.value = false;
    isActive.value = false;
    vehicleInformation.value = false;
    shiftList.clear();
    noteList.clear();
    selectedAttributeList.clear();
    companyType = null;
    singleDriverData = null;
    driverType = null;
    vehicleType = null;
    profileImg = null;
    selectCompanyVehicle = null;
    vehicleInformation.value = false;
    imageList.clear();
    for (var action in rows) {
      action.fileName = null;
      action.batchNo.clear();
      action.expiryDate = DateFormat("yyyy-MM-dd")
          .parse(DateFormat("yyyy-MM-dd").format(DateTime.now()));
      action.expiryTime.text = "00:00";
    }
    datePickerKey++;
    update();
  }

  /// Download Driver Information PDF
  Future<void> downloadDriverInfoPdf() async {
    if (singleDriverData == null) return;

    final driver = singleDriverData!.driver!;
    final pdf = pw.Document();

    /// Get company name from subsidiary
    String companyName = driver.subsidiaryName?.toUpperCase() ?? 'DEMO COMPANY';

    /// Format license expiry with time
    String licenceExpiryFormatted = '-';
    if (driver.licenceExpiry != null) {
      licenceExpiryFormatted = driver.licenceExpiry!;
      if (driver.licenceExpiryTime != null && driver.licenceExpiryTime!.isNotEmpty) {
        licenceExpiryFormatted += ' ${driver.licenceExpiryTime}';
      }
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              /// Company Name & Title
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.SizedBox(height: 20),
                    pw.Text(companyName,
                        style: pw.TextStyle(
                            fontSize: 24, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text('DRIVER INFORMATION',
                        style: pw.TextStyle(
                            fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 20),
                  ],
                ),
              ),



              /// Main table with driver info
              pw.Table(
                border: pw.TableBorder(
                  top: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                  bottom: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                  left: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                  right: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(2.5),
                  3: const pw.FlexColumnWidth(2.5),
                },
                children: [
                  /// Driver ID row
                  // pw.TableRow(
                  //   children: [
                  //     _buildPdfCell('ID', bold: true),
                  //     _buildPdfCell('${driver.id ?? '-'}', bold: true),
                  //     _buildPdfCell(''),
                  //     _buildPdfCell(''),
                  //   ],                  ),



                  /// Name + NI row
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('NAME'),
                      _buildPdfValueCell(driver.name?.toUpperCase() ?? '-'),
                      _buildPdfLabelCell('NI'),
                      _buildPdfValueCell(driver.ni ?? '-'),
                    ],
                  ),
                  /// Address row
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('ADDRESS'),
                      _buildPdfValueCell(driver.address?.toUpperCase() ?? '-'),
                      _buildPdfLabelCell(''),
                      _buildPdfValueCell(''),
                    ],
                  ),
                  /// DOB + PHC License row
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('DATE OF BIRTH'),
                      _buildPdfValueCell(driver.dob ?? '-'),
                      _buildPdfLabelCell('PRIVATE HIRE LICENSE #'),
                      _buildPdfValueCell(driver.phcDriverNumber ?? '-'),
                    ],
                  ),
                  /// License # + License Expiry row
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('LICENSE #'),
                      _buildPdfValueCell(driver.licenceNumber ?? '-'),
                      _buildPdfLabelCell('LICENSE EXPIRY'),
                      _buildPdfValueCell(licenceExpiryFormatted),
                    ],
                  ),
                  /// Start Date + End Date row
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('START DATE'),
                      _buildPdfValueCell(driver.startDate ?? '-'),
                      _buildPdfLabelCell('END DATE'),
                      _buildPdfValueCell(driver.endDate ?? '-'),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              /// Reminder text
              pw.Center(
                child: pw.Text(
                  'REMEMBER TO CHECK DRIVER LICENCE DETAILS AT REGULAR INTERVALS USING DVSA AND TFL DATABASE',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#FF0000'),
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );

    final bytes = await pdf.save();

    /// Download PDF in browser
    final blob = html.Blob([bytes], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'driver_${driver.id}.pdf')
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  /// Download Vehicle Information PDF
  Future<void> downloadVehicleInfoPdf() async {
    if (singleDriverData == null) return;

    final driver = singleDriverData!.driver!;
    final vehicle = driver.vehicle;
    final pdf = pw.Document();

    /// Get company name from subsidiary
    String companyName = driver.subsidiaryName?.toUpperCase() ?? 'DEMO COMPANY';

    /// Helper to format expiry with time
    String formatExpiry(String? expiry, String? expiryTime) {
      if (expiry == null) return '-';
      String result = expiry;
      if (expiryTime != null && expiryTime.isNotEmpty) {
        result += ' $expiryTime';
      }
      return result;
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              /// Company Name & Title
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.SizedBox(height: 20),
                    pw.Text(companyName,
                        style: pw.TextStyle(
                            fontSize: 24, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text('VEHICLE INFORMATION',
                        style: pw.TextStyle(
                            fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 20),
                  ],
                ),
              ),

              /// Main table with vehicle info
              pw.Table(
                border: pw.TableBorder(
                  top: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                  bottom: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                  left: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                  right: const pw.BorderSide(color: PdfColors.black, width: 0.5),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.5),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(2.5),
                  3: const pw.FlexColumnWidth(3),
                },
                children: [
                  /// Driver ID row
                  // pw.TableRow(
                  //   children: [
                  //     _buildPdfCell('ID', bold: true),
                  //     _buildPdfCell('${driver.id ?? '-'}', bold: true),
                  //     _buildPdfCell(''),
                  //     _buildPdfCell(''),
                  //   ],
                  // ),

                  /// Vehicle Number + Vehicle Type
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('VEHICLE NUMBER'),
                      _buildPdfValueCell(vehicle?.vehicleNumber?.toUpperCase() ?? '-'),
                      _buildPdfLabelCell('VEHICLE TYPE'),
                      _buildPdfValueCell(vehicle?.vehicleType?.name?.toUpperCase() ?? '-'),
                    ],
                  ),
                  /// Make + Model
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('MAKE'),
                      _buildPdfValueCell(vehicle?.make?.toUpperCase() ?? '-'),
                      _buildPdfLabelCell('MODEL'),
                      _buildPdfValueCell(vehicle?.model?.toUpperCase() ?? '-'),
                    ],
                  ),
                  /// Color + Owner
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('COLOR'),
                      _buildPdfValueCell(vehicle?.color?.toUpperCase() ?? '-'),
                      _buildPdfLabelCell('OWNER'),
                      _buildPdfValueCell(vehicle?.owner?.toUpperCase() ?? '-'),
                    ],
                  ),

                  /// PHC Vehicle
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('PHC VEHICLE #'),
                      _buildPdfValueCell(vehicle?.phcVehicle?.phcVehicleNumber ?? '-'),
                      _buildPdfLabelCell('PHC VEHICLE EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.phcVehicle?.phcVehicleExpiry,
                          vehicle?.phcVehicle?.phcVehicleExpiryTime)),
                    ],
                  ),
                  /// PHC Driver
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('PHC DRIVER #'),
                      _buildPdfValueCell(vehicle?.phcDriver?.phcDriverNumber ?? '-'),
                      _buildPdfLabelCell('PHC DRIVER EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.phcDriver?.phcDriverExpiry,
                          vehicle?.phcDriver?.phcDriverExpiryTime)),
                    ],
                  ),
                  /// MOT
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('MOT #'),
                      _buildPdfValueCell(vehicle?.mot?.motNumber ?? '-'),
                      _buildPdfLabelCell('MOT EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.mot?.motExpiry,
                          vehicle?.mot?.motExpiryTime)),
                    ],
                  ),
                  /// MOT 2
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('MOT 2 #'),
                      _buildPdfValueCell(vehicle?.mot2?.mot2Number ?? '-'),
                      _buildPdfLabelCell('MOT 2 EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.mot2?.mot2Expiry,
                          vehicle?.mot2?.mot2ExpiryTime)),
                    ],
                  ),
                  /// Insurance
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('INSURANCE #'),
                      _buildPdfValueCell(vehicle?.insurance?.insuranceNumber ?? '-'),
                      _buildPdfLabelCell('INSURANCE EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.insurance?.insuranceExpiry,
                          vehicle?.insurance?.insuranceExpiryTime)),
                    ],
                  ),
                  /// License
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('LICENSE #'),
                      _buildPdfValueCell(vehicle?.licence?.licenceNumber ?? '-'),
                      _buildPdfLabelCell('LICENSE EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.licence?.licenceExpiry,
                          vehicle?.licence?.licenceExpiryTime)),
                    ],
                  ),
                  /// Road Tax
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('ROAD TAX #'),
                      _buildPdfValueCell(vehicle?.roadTax?.roadTaxNumber ?? '-'),
                      _buildPdfLabelCell('ROAD TAX EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.roadTax?.roadTaxExpiry,
                          vehicle?.roadTax?.roadTaxExpiryTime)),
                    ],
                  ),
                  /// V5 Registration
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('V5 REGISTRATION #'),
                      _buildPdfValueCell(vehicle?.v5Registration?.v5RegistrationNumber ?? '-'),
                      _buildPdfLabelCell('V5 REGISTRATION EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.v5Registration?.v5RegistrationExpiry,
                          vehicle?.v5Registration?.v5RegistrationExpiryTime)),
                    ],
                  ),
                  /// Rental Agreement
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('RENTAL AGREEMENT #'),
                      _buildPdfValueCell(vehicle?.rentalAgreement?.rentalAgreementNumber ?? '-'),
                      _buildPdfLabelCell('RENTAL AGREEMENT EXPIRY'),
                      _buildPdfValueCell(formatExpiry(
                          vehicle?.rentalAgreement?.rentalAgreementExpiry,
                          vehicle?.rentalAgreement?.rentalAgreementExpiryTime)),
                    ],
                  ),
                  /// Log Book
                  pw.TableRow(
                    children: [
                      _buildPdfLabelCell('LOG BOOK #'),
                      _buildPdfValueCell(vehicle?.logBook?.logBookNumber ?? '-'),
                      _buildPdfLabelCell(''),
                      _buildPdfValueCell(''),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              /// Reminder text
              pw.Center(
                child: pw.Text(
                  'REMEMBER TO CHECK VEHICLE DETAILS AT REGULAR INTERVALS USING DVSA AND TFL DATABASE',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#FF0000'),
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );

    final bytes = await pdf.save();

    /// Download PDF in browser
    final blob = html.Blob([bytes], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'vehicle_${driver.id}.pdf')
      ..click();
    html.Url.revokeObjectUrl(url);
  }



  singleDriver.SingleDriverModel? singleDriverData;
  RxBool driverDataBindingLoading = false.obs;

  RxBool isAuditDriverLoading = false.obs;
  RxString auditDriverError = ''.obs;
  Map<String, dynamic>? auditDriverData;
  DriverAuditModel? driverAuditModel;
  Subsidiaries? auditSubsidiary;

  Future<void> fetchAuditDriverData(String driverId) async {
    isAuditDriverLoading.value = true;
    auditDriverError.value = '';
    driverAuditModel = null;
    auditDriverData = null;
    auditSubsidiary = null;

    try {
      final auditFuture = Api().get(
        "audits/booking",
        queryParameters: {
          'driver_id': driverId,
          'type': 'driver',
        },
      );
      final driverFuture = Api().get("drivers/getbyid/$driverId");
      final subsidiaryFuture = Api()
          .get('subsidiaries/get', sendCompanyId: true)
          .catchError((_) => null);

      final results =
          await Future.wait([auditFuture, driverFuture, subsidiaryFuture]);
      final auditResponse = results[0];
      final driverResponse = results[1];
      final subsidiaryResponse = results[2];

      if (auditResponse != null && auditResponse.statusCode == 200) {
        final data = auditResponse.data;
        if (data is Map<String, dynamic>) {
          driverAuditModel = DriverAuditModel.fromJson(data);
        } else if (data is Map) {
          driverAuditModel =
              DriverAuditModel.fromJson(Map<String, dynamic>.from(data));
        }
      } else {
        auditDriverError.value = 'Failed to load driver audit report.';
      }

      if (driverResponse != null &&
          driverResponse.statusCode == 200 &&
          driverResponse.data is Map &&
          driverResponse.data['driver'] is Map) {
        auditDriverData =
            Map<String, dynamic>.from(driverResponse.data['driver'] as Map);
      }

      if (subsidiaryResponse != null &&
          subsidiaryResponse.statusCode == 200 &&
          subsidiaryResponse.data is Map) {
        final model = SubsDiaryModel.fromJson(
          Map<String, dynamic>.from(subsidiaryResponse.data as Map),
        );
        subsDiaryModel = model;
        final list = model.subsidiaries;
        if (list != null && list.isNotEmpty) {
          final subId = int.tryParse(
            auditDriverData?['subsidiary_id']?.toString() ?? '',
          );
          Subsidiaries? matched;
          if (subId != null) {
            matched = list.firstWhereOrNull((s) => s.id == subId);
          }
          auditSubsidiary = matched ?? selectedSubsidiary ?? list.first;
        }
      }

      if (auditSubsidiary == null && auditDriverData?['subsidiary'] is Map) {
        auditSubsidiary = Subsidiaries.fromJson(
          Map<String, dynamic>.from(auditDriverData!['subsidiary'] as Map),
        );
      }
    } catch (e) {
      auditDriverError.value = 'Error loading driver audit report: $e';
      print("Error fetching driver audit data: $e");
    } finally {
      isAuditDriverLoading.value = false;
    }
  }

  /// PDF helper: label cell (bold)
  pw.Widget _buildPdfLabelCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text,
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
    );
  }

  /// PDF helper: value cell
  pw.Widget _buildPdfValueCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 10)),
    );
  }

  driverDataBinding(id) async {
    driverDataBindingLoading(true);
    var response = await Api().get("drivers/getbyid/$id");
    if (response.statusCode == 200) {
      print(response.data);
      singleDriverData = singleDriver.SingleDriverModel.fromJson(response.data);

      ///todo hit for to assign dropdown data
      ///todo hit for to assign dropdown data
      if (singleDriverData!.driver!.rentLimit != null) {
        driverRendLimitController.text = singleDriverData!.driver!.rentLimit!;
      }

      if (singleDriverData!.driver!.balance != null) {
        driverBalanceController.text =
            singleDriverData!.driver!.balance.toString();
      }

      if (singleDriverData!.driver!.address != null) {
        driverAddressController.text =
            singleDriverData!.driver!.address.toString().toUpperCase();
      }

      if (singleDriverData!.driver!.useCompanyVehicle == false && singleDriverData!.driver!.vehicle != null) {
        if (singleDriverData!.driver!.vehicle!.vehicleNumber != null) {
          vehicleNameController.text =
              singleDriverData!.driver!.vehicle!.vehicleNumber.toString().toUpperCase();
        }

        if (singleDriverData!.driver!.vehicle!.make != null) {
          vehicleMakeController.text =
              singleDriverData!.driver!.vehicle!.make.toString().toUpperCase();
        }

        if (singleDriverData!.driver!.vehicle!.model != null) {
          vehicleModelController.text =
              singleDriverData!.driver!.vehicle!.model.toString().toUpperCase();
        }

        if (singleDriverData!.driver!.vehicle!.color != null) {
          vehicleColorController.text =
              singleDriverData!.driver!.vehicle!.color.toString().toUpperCase();
        }

        if (singleDriverData!.driver!.vehicle!.owner != null) {
          vehicleOwnerController.text =
              singleDriverData!.driver!.vehicle!.owner.toString().toUpperCase();
        }

        if (singleDriverData!.driver!.vehicle!.logBook!.logBookNumber != null) {
          vehicleLogBookController.text = singleDriverData!
              .driver!.vehicle!.logBook!.logBookNumber
              .toString().toUpperCase();
        }

        int index = getCombineVehicleData!.vehicleTypes!.indexWhere((test) =>
            test.id == singleDriverData!.driver!.vehicle!.vehicleTypeId!);
        selectCompanyVehicle = getCombineVehicleData!.vehicleTypes![index];
        for (var action in rows) {
          if (action.documentTitle == "PHC VEHICLE") {
            action.expiryDate = DateTime.parse(singleDriverData!
                .driver!.vehicle!.phcVehicle!.phcVehicleExpiry!);
            action.expiryTime.text = singleDriverData!
                    .driver!.vehicle!.phcVehicle!.phcVehicleExpiryTime ??
                "";
            action.batchNo.text = singleDriverData!
                    .driver!.vehicle!.phcVehicle!.phcVehicleNumber ??
                "";
            if (singleDriverData!.driver!.vehicle!.phcVehicle!.phcVehicleDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.phcVehicle!.phcVehicleDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.phcVehicle!.phcVehicleDocument!;
          } else if (action.documentTitle == "PHC DRIVER") {
            action.expiryDate = DateTime.parse(
                singleDriverData!.driver!.vehicle!.phcDriver!.phcDriverExpiry!);
            action.expiryTime.text = singleDriverData!
                    .driver!.vehicle!.phcDriver!.phcDriverExpiryTime ??
                "";
            action.batchNo.text =
                singleDriverData!.driver!.vehicle!.phcDriver!.phcDriverNumber ??
                    "";
            if (singleDriverData!.driver!.vehicle!.phcDriver!.phcDriverDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.phcDriver!.phcDriverDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.phcDriver!.phcDriverDocument!;
          } else if (action.documentTitle == "MOT") {
            action.expiryDate = DateTime.parse(
                singleDriverData!.driver!.vehicle!.mot!.motExpiry!);
            action.expiryTime.text =
                singleDriverData!.driver!.vehicle!.mot!.motExpiryTime ?? "";
            action.batchNo.text =
                singleDriverData!.driver!.vehicle!.mot!.motNumber ?? "";
            if (singleDriverData!.driver!.vehicle!.mot!.motDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.mot!.motDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.mot!.motDocument!;
          } else if (action.documentTitle == "MOT 2") {
            action.expiryDate = DateTime.parse(
                singleDriverData!.driver!.vehicle!.mot2!.mot2Expiry!);
            action.expiryTime.text =
                singleDriverData!.driver!.vehicle!.mot2!.mot2ExpiryTime ?? "";
            action.batchNo.text =
                singleDriverData!.driver!.vehicle!.mot2!.mot2Number ?? "";
            if (singleDriverData!.driver!.vehicle!.mot2!.mot2Document != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.mot2!.mot2Document!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.mot2!.mot2Document!;
          } else if (action.documentTitle == "INSURANCE") {
            action.expiryDate = DateTime.parse(
                singleDriverData!.driver!.vehicle!.insurance!.insuranceExpiry!);
            action.expiryTime.text = singleDriverData!
                    .driver!.vehicle!.insurance!.insuranceExpiryTime ??
                "";
            action.batchNo.text =
                singleDriverData!.driver!.vehicle!.insurance!.insuranceNumber ??
                    "";
            if (singleDriverData!.driver!.vehicle!.insurance!.insuranceDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.insurance!.insuranceDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.insurance!.insuranceDocument!;
          } else if (action.documentTitle == "LICENSE") {
            action.expiryDate = DateTime.parse(
                singleDriverData!.driver!.vehicle!.licence!.licenceExpiry!);
            action.expiryTime.text =
                singleDriverData!.driver!.vehicle!.licence!.licenceExpiryTime ??
                    "";
            action.batchNo.text =
                singleDriverData!.driver!.vehicle!.licence!.licenceNumber ?? "";
            if (singleDriverData!.driver!.vehicle!.licence!.licenceDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.licence!.licenceDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.licence!.licenceDocument!;
          } else if (action.documentTitle == "ROAD TAX") {
            action.expiryDate = DateTime.parse(
                singleDriverData!.driver!.vehicle!.roadTax!.roadTaxExpiry!);
            action.expiryTime.text =
                singleDriverData!.driver!.vehicle!.roadTax!.roadTaxExpiryTime ??
                    "";
            action.batchNo.text =
                singleDriverData!.driver!.vehicle!.roadTax!.roadTaxNumber ?? "";
            if (singleDriverData!.driver!.vehicle!.roadTax!.roadTaxDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.roadTax!.roadTaxDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.roadTax!.roadTaxDocument!;
          } else if (action.documentTitle == "V5 REGISTRATION") {
            if (singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationExpiry != null) {
              action.expiryDate = DateTime.parse(singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationExpiry!);
            }
            else if (singleDriverData!.driver!.createdAt != null) {
              action.expiryDate = singleDriverData!.driver!.createdAt;
            }
            else {
              action.expiryDate = DateTime.now();
            }
            action.expiryTime.text = singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationExpiryTime ?? "";
            action.batchNo.text = singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationNumber ?? "";
            if (singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
          // } else if (action.documentTitle == "V5 REGISTRATION") {
          //   action.expiryDate = DateTime.parse(singleDriverData!
          //       .driver!.vehicle!.v5Registration!.v5RegistrationExpiry!);
          //   action.expiryTime.text = singleDriverData!.driver!.vehicle!
          //           .v5Registration!.v5RegistrationExpiryTime ??
          //       "";
          //   action.batchNo.text = singleDriverData!
          //           .driver!.vehicle!.v5Registration!.v5RegistrationNumber ??
          //       "";
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.v5Registration!.v5RegistrationDocument!;
          } else {
            action.expiryDate = DateTime.parse(singleDriverData!
                .driver!.vehicle!.rentalAgreement!.rentalAgreementExpiry!);
            action.expiryTime.text = singleDriverData!.driver!.vehicle!
                    .rentalAgreement!.rentalAgreementExpiryTime ??
                "";
            action.batchNo.text = singleDriverData!
                    .driver!.vehicle!.rentalAgreement!.rentalAgreementNumber ??
                "";
            if (singleDriverData!.driver!.vehicle!.rentalAgreement!.rentalAgreementDocument != null) {
              action.fileName = ImageModel(
                name: singleDriverData!.driver!.vehicle!.rentalAgreement!.rentalAgreementDocument!,
                bytes: Uint8List(0),
                path: null,
              );
            }
            // action.fileName!.name = singleDriverData!.driver!.vehicle!.rentalAgreement!.rentalAgreementDocument!;
          }
        }
      } else {
        // selectCompanyVehicle = null;
        int indexx = getCombineVehicleData!.companyVehicles!.indexWhere(
            (test) => test.id == singleDriverData!.driver!.companyVehicleId);
        // vehicleType = getCombineVehicleData!.companyVehicles![indexx];
        if (indexx != -1) {
          vehicleType = getCombineVehicleData!.companyVehicles![indexx];
        }
      }
      if (singleDriverData!.driver!.username != null) {
        driverUserNameController.text =
            singleDriverData!.driver!.username.toString().toUpperCase();
      }
      if (singleDriverData!.driver!.password != null) {

        driverPasswordController.clear();
      }
      if (singleDriverData!.driver!.name != null) {
        driverFullNameController.text =
            singleDriverData!.driver!.name.toString().toUpperCase();
      }
      if (singleDriverData!.driver!.dob != null) {
        dobDate = formatDateForUi(singleDriverData!.driver!.dob);
      }
      if (singleDriverData!.driver!.startDate != null) {
        startDate = formatDateForUi(singleDriverData!.driver!.startDate);
      }
      if (singleDriverData!.driver!.endDate != null) {
        endDate = formatDateForUi(singleDriverData!.driver!.endDate);
      }

      if (singleDriverData!.driver!.vehicle?.startDate != null) {
        vehicleStartDate = formatDateForUi(singleDriverData!.driver!.vehicle!.startDate);
      }
      if (singleDriverData!.driver!.vehicle?.endDate != null) {
        vehicleEndeDate = formatDateForUi(singleDriverData!.driver!.vehicle!.endDate);
      }
      if (singleDriverData!.driver!.email != null) {
        driverEmailController.text = singleDriverData!.driver!.email.toString().toUpperCase();
      }
      if (singleDriverData!.driver!.mobile != null) {
        driverMobileController.text =
            singleDriverData!.driver!.mobile.toString();
      }
      if (singleDriverData!.driver!.telephone != null) {
        driverTelController.text =
            singleDriverData!.driver!.telephone.toString();
      }
      if (singleDriverData!.driver!.driverCommission != null) {
        driverCommissionController.text =
            singleDriverData!.driver!.driverCommission.toString();
      }
      if (singleDriverData!.driver!.ni != null) {
        driverNLController.text = singleDriverData!.driver!.ni.toString();
      }
      driverType = singleDriverData!.driver!.driverType.toString();
      hasPDA.value = singleDriverData!.driver!.hasPda!;
      rentPaid.value = singleDriverData!.driver!.rentPaid!;
      isActive.value = singleDriverData!.driver!.active!;
      vehicleInformation.value = singleDriverData!.driver!.useCompanyVehicle!;
      int companyTypeIndex = getCombineVehicleData!.subsidiaries!.indexWhere(
          (test) => test.id == singleDriverData!.driver!.subsidiaryId);
      // companyType = getCombineVehicleData!.subsidiaries![companyTypeIndex];
      if (companyTypeIndex != -1) {
        companyType = getCombineVehicleData!.subsidiaries![companyTypeIndex];
      } else {
        print("Subsidiary not found or ID is null");
      }

      print(singleDriverData!.driver);
      if (singleDriverData!.driver!.shifts!.isNotEmpty) {
        for (var action in singleDriverData!.driver!.shifts!) {
          shiftList.add(ShiftAlertClass(
            startTime: action.startTime,
            endTime: action.endTime,
            shiftTitle: action.name,
          ));
        }
      }

      if (singleDriverData!.driver!.notes!.isNotEmpty) {
        for (var action in singleDriverData!.driver!.notes!) {
          noteList.add(NoteAlertClass(
            notesTitle: action.note,
            createdByTime:
                "${action.createdAt!.day}-${action.createdAt!.month}-${action.createdAt!.year}",
            createdItTime: action.createdBy,
          ));
        }
      }

      if (singleDriverData!.driver!.attributes != null &&
          singleDriverData!.driver!.attributes!.isNotEmpty) {
        selectedAttributeList.value = List<DriverAttribute>.from(
            singleDriverData!.driver!.attributes!);
      } else {
        selectedAttributeList.clear();
      }

      final DashboardController _controller = Get.find();
      int index = _controller.selectedMenuItems
          .indexWhere((element) => element.title == "ADD DRIVER");
      if (index != -1) {
        _controller.selectedMenuItems[index].selectedItem = true;
        _controller.currentPage.value = DriverForm(
          driverUpdateFlow: true,
        );
      } else {
        _controller.currentPage.value = DriverForm(
          driverUpdateFlow: true,
        );
        _controller.menuBarRefresh(title: "ADD DRIVER", pageName: DriverForm());
      }

      driverDataBindingLoading(false);
      update();
    }
  }
  String formatDateForUi(dynamic dateInput) {
    if (dateInput == null || dateInput.toString().isEmpty) {
      return "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
    }

    String apiDate = dateInput.toString();
    List<String> parts = apiDate.split('-');
    if (parts.length == 3 && parts[0].length <= 2) {
      return "${parts[2]}-${parts[1]}-${parts[0]}";
    }

    return apiDate;
  }
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo create driver form functionality

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo driver list screen
  /// Remove document image from a specific row by index
  void removeDocument(int index) {
    rows[index].fileName = null;
    rows.refresh();
    update();
  }

  RxBool activeDrivers = false.obs;
  GetDriverModel? listDriverModel;
  RxBool driverLoading = false.obs;
  var driverCurrentPage = 1.obs;
  var driverTotalPage = 1.obs;
  final int driverLimit = 20;
  RxList<GetDriverList> driverAll = <GetDriverList>[].obs;
  RxList<GetDriverList> driverFilter = <GetDriverList>[].obs;
  RxString searchDriverName = ''.obs;
  RxString searchDriverUserName = ''.obs;
  RxString searchVehicleName = ''.obs;
  RxString searchDriverExpiry = ''.obs;
  RxString searchVehicleExpiry = ''.obs;
  RxString searchMOTExpiry = ''.obs;
  RxString searchMOT2Expiry = ''.obs;
  RxString searchInsuranceExpiry = ''.obs;
  RxString searchLicenseExpiry = ''.obs;
  RxString searchMobile = ''.obs;
  RxString searchSubsiDiary = ''.obs;

  Future<void> getDriverList() async {
    try {
      driverLoading.value = true;
      final response =
          await Api().get( 'drivers/get?', auth: true ,sendCompanyId: true, queryParameters: {
        'active': activeDrivers.value == true ? false : true,
        'page': driverCurrentPage.value,
        'limit': driverLimit,
        "name": searchDriverName.value.toLowerCase(),
        "username": searchDriverUserName.value.toLowerCase(),
        "vehicle_type": searchVehicleName.value.toLowerCase(),
        "driver_end_date": searchDriverExpiry.value.toLowerCase(),
        "vehicle_end_date": searchVehicleExpiry.value.toLowerCase(),
        "mot_expiry": searchMOTExpiry.value.toLowerCase(),
        "mot2_expiry": searchMOT2Expiry.value.toLowerCase(),
        "insurance_expiry": searchInsuranceExpiry.value.toLowerCase(),
        "licence_expiry": searchLicenseExpiry.value.toLowerCase(),
        "mobile": searchMobile.value.toLowerCase(),
        "subsidiary": searchSubsiDiary.value.toLowerCase(),
      });
      if (response.statusCode == 200) {
        listDriverModel = GetDriverModel.fromJson(response.data);
        driverTotalPage.value = listDriverModel?.totalPages ?? 1;
        driverAll.value = listDriverModel?.drivers ?? [];
        driverFilter.value = driverAll;
        print('Driver Data Loaded Successfully');
        print('API  ${response.statusCode}');
      }
    } catch (e) {
      print("Error in getDriverList : $e");
    } finally {
      driverLoading.value = false;
      update();
    }
  }

  void driverSearch() {
    driverCurrentPage.value = 1;
    getDriverList();
  }

  void driverPage(int page) {
    driverCurrentPage.value = page;
    getDriverList();
  }

//------------------------------------------------------------------------- Delete

  deleteDriver(int? id) async {
    var response = await Api().delete("drivers/delete/$id");
    if (response.statusCode == 200) {
      getDriverList();
      BotToast.showText(text:"DRIVER DELETED SUCCESSFULLY!");
      print(json.encode(response.data));
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo driver list screen

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo driver list screen and login drivers screen functionality
  RxBool loggedOut = false.obs;

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo driver list screen and login drivers screen functionality

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER APP FEATURES screen functionality
  /// RxBool variable
  RxBool selectAllDrivers = false.obs;
  RxBool showCustomerValue = false.obs;
  RxBool enableCustomerValue = false.obs;
  RxBool enableFlagDownValue = false.obs;
  RxBool showAccountFareValue = false.obs;
  RxBool hideBreakValue = false.obs;
  RxBool hideDeclineValue = false.obs;
  RxBool hideRecoverValue = false.obs;
  RxBool hideNoPickUpValue = false.obs;
  RxBool hidePickUpValue = false.obs;
  RxBool hideDropOffValue = false.obs;
  RxBool fareMeterValue = false.obs;
  RxBool diableFareMeterValue = false.obs;
  RxBool fareMeterWaitingValue = false.obs;
  RxBool payByCardValue = false.obs;
  RxBool waitingAfterArrivalValue = false.obs;
  RxBool disablePanicButtonValue = false.obs;
  RxBool showCompleteJobValue = false.obs;
  RxBool showNavigationValue = false.obs;
  RxBool showSwipeArriveValue = false.obs;
  RxBool shawFareValue = false.obs;
  RxBool hasCompanyCarValue = false.obs;
  RxBool hidePaymentTypeValue = false.obs;
  RxBool enableTollChargesValue = false.obs;

  /// TextEditingControllers
  final bookingTimerController = TextEditingController();
  final imeController = TextEditingController();
  final modelController = TextEditingController();
  final makeController = TextEditingController();
  final simNetworkController = TextEditingController();
  final simNumberController = TextEditingController();
  final networkProviderController = TextEditingController();
  final dataAllowanceController = TextEditingController();
  final pdaDepositController = TextEditingController();
  final commentsController = TextEditingController();
  final breakController = TextEditingController();

  // get All Driver dropDown
  RestricDriverModel? allDriverData;
  DriverObject? selectDriverObject;
  bool isDriversLoading = false;
  getAllDrivers() async {
    isDriversLoading = true;
    update();
    var response = await Api().get("drivers/get", sendCompanyId: true);
    if (response.statusCode == 200) {
      allDriverData = RestricDriverModel.fromJson(response.data);
    }
    isDriversLoading = false;
    update();
  }

  DriverAppFutureModel? driverAppFutureModel;
  getDriversAppFuture(int driverId) async {
    var response = await Api().get("drivers-app/app_features?driver_id=$driverId", sendCompanyId: true);
    if (response.statusCode == 200) {

      driverAppFutureModel = DriverAppFutureModel.fromJson(response.data);
      if (driverAppFutureModel?.appFeatures?.isNotEmpty ?? false) {
        var feat = driverAppFutureModel!.appFeatures!.first.features;
        if (feat != null) {
          showCustomerValue.value = feat.showCustomerNumber ?? false;
          enableCustomerValue.value = feat.enableCustomerCall ?? false;
          enableFlagDownValue.value = feat.enableFlagdown ?? false;
          showAccountFareValue.value = feat.showAccountFare ?? false;
          hideBreakValue.value = feat.hideBreak ?? false;
          hideDeclineValue.value = feat.hideDecline ?? false;
          hideRecoverValue.value = feat.hideRecover ?? false;
          hideNoPickUpValue.value = feat.hideNoPickup ?? false;
          hidePickUpValue.value = feat.hidePickup ?? false;
          hideDropOffValue.value = feat.hideDropoff ?? false;
          fareMeterValue.value = feat.fareMeter ?? false;
          diableFareMeterValue.value = feat.disableFareMeterAccountJob ?? false;
          fareMeterWaitingValue.value = feat.fareMeterWaitingCharges ?? false;
          payByCardValue.value = feat.payByCard ?? false;
          waitingAfterArrivalValue.value = feat.waitingAfterArrival ?? false;
          disablePanicButtonValue.value = feat.disablePanicButon ?? false;
          showNavigationValue.value = feat.showNavigation ?? false;
          showSwipeArriveValue.value = feat.showStaNear500Yards ?? false;
          shawFareValue.value = feat.showFare ?? false;
          hasCompanyCarValue.value = feat.hasCompanyCar ?? false;
          hidePaymentTypeValue.value = feat.hidePaymentType ?? false;
          enableTollChargesValue.value = feat.enableTollCharges ?? false;
          // TextFields
          bookingTimerController.text = feat.bookingTimer?.toString() ?? "";
          breakController.text = feat.breakTimer?.toString() ?? "";
          imeController.text = feat.mobileImeiNumber?.toString() ?? "";
          makeController.text = feat.mobileMake?.toString() ?? "";
          modelController.text = feat.mobileModel?.toString() ?? "";
          simNetworkController.text = feat.mobileSimNetwork?.toString() ?? "";
          simNumberController.text = feat.mobileSimNumber?.toString() ?? "";
          networkProviderController.text = feat.mobileNetworkProvider?.toString() ?? "";
          dataAllowanceController.text = feat.mobileDataAllowance?.toString() ?? "";
          pdaDepositController.text = feat.pdaDeposit?.toString() ?? "";
          commentsController.text = feat.pdaComments?.toString() ?? "";
        }
      }
      update();
    }
  }

  void toggleFeature(RxBool feature) {
    feature.value = !feature.value;
    update(); // Taake GetBuilder refresh ho jaye
  }
  RxBool saveFeaturesLoad = false.obs;
  saveDriverFeatures() async {
    if (selectDriverObject == null) {
      BotToast.showText(text: 'PLEASE SELECT A DRIVER FIRST');
      return;
    }
    saveFeaturesLoad(true);
    var formData = {
      "driver_id": selectDriverObject!.id,
      "show_customer_number": showCustomerValue.value,
      "enable_customer_call": enableCustomerValue.value,
      "enable_flagdown": enableFlagDownValue.value,
      "show_account_fare": showAccountFareValue.value,
      "hide_break": hideBreakValue.value,
      "hide_decline": hideDeclineValue.value,
      "hide_recover": hideRecoverValue.value,
      "hide_no_pickup": hideNoPickUpValue.value,
      "hide_pickup": hidePickUpValue.value,
      "hide_dropoff": hideDropOffValue.value,
      "fare_meter": fareMeterValue.value,
      // "fare_meter": true,
      "disable_fare_meter_account_job": diableFareMeterValue.value,
      "fare_meter_waiting_charges": fareMeterWaitingValue.value,
      "pay_by_card": payByCardValue.value,
      "waiting_after_arrival": waitingAfterArrivalValue.value,
      "disable_panic_buton": disablePanicButtonValue.value,
      "show_navigation": showNavigationValue.value,
      "show_sta_near_500_yards" :showSwipeArriveValue.value,
      "show_fare": shawFareValue.value,
      "has_company_car": hasCompanyCarValue.value,
      "hide_payment_type": hidePaymentTypeValue.value,
      "enable_toll_charges": enableTollChargesValue.value,
      "booking_timer": bookingTimerController.text,
      "break_timer": breakController.text,
      "mobile_imei_number": imeController.text,
      "mobile_make": makeController.text,
      "mobile_model": modelController.text,
      "mobile_sim_network": simNetworkController.text,
      "mobile_sim_number": simNumberController.text,
      "mobile_network_provider": networkProviderController.text,
      "mobile_data_allowance": dataAllowanceController.text,
      "pda_deposit": pdaDepositController.text,
      "pda_comments": commentsController.text,
    };
    print("Sending Data: $formData");
    var response = await Api().post(
      formData,
      "drivers-app/app_features",
      auth: true,
    );
    if (response.statusCode == 200) {
      BotToast.showText(text: 'DRIVER FEATURES UPDATED SUCCESSFULLY');
      print("Features Updated Successfully");
      saveFeaturesLoad(false);
      selectDriverObject = null; // Reset dropdown to placeholder state
      clearDriverFeaturesFields();
      update();
    } else {
      print("Error Updating Features");
      print(response);
      saveFeaturesLoad(false);
      update();
    }
  }

  void clearDriverFeaturesFields() {
    showCustomerValue.value = false;
    enableCustomerValue.value = false;
    enableFlagDownValue.value = false;
    showAccountFareValue.value = false;
    hideBreakValue.value = false;
    hideDeclineValue.value = false;
    hideRecoverValue.value = false;
    hideNoPickUpValue.value = false;
    hidePickUpValue.value = false;
    hideDropOffValue.value = false;
    fareMeterValue.value = false;
    diableFareMeterValue.value = false;
    fareMeterWaitingValue.value = false;
    payByCardValue.value = false;
    waitingAfterArrivalValue.value = false;
    disablePanicButtonValue.value = false;
    showCompleteJobValue.value = false;
    showNavigationValue.value = false;
    showSwipeArriveValue.value = false;
    shawFareValue.value = false;
    hasCompanyCarValue.value = false;
    hidePaymentTypeValue.value = false;
    enableTollChargesValue.value = false;

    bookingTimerController.clear();
    breakController.clear();
    imeController.clear();
    makeController.clear();
    modelController.clear();
    simNetworkController.clear();
    simNumberController.clear();
    networkProviderController.clear();
    dataAllowanceController.clear();
    pdaDepositController.clear();
    commentsController.clear();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER APP FEATURES screen functionality

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER Commission screen functionality

  /// TextEditingControllers
  final commissionController = TextEditingController();
  final UpdateCommissionController = TextEditingController();
  final pdaRentController = TextEditingController();
  final UpdatePdaRentController = TextEditingController();
  final TextEditingController fromDateController = TextEditingController();
  final TextEditingController toDateController = TextEditingController();
  TextEditingController driverSelectionController = TextEditingController();
  TextEditingController updateDriverSelectionController =
      TextEditingController();
  String transactionDate = "";

  Set<String> selectedIds = {};

  @override
  void onInit() {
    super.onInit();
    driverSelectionController.addListener(() {
      autoFillDriverDetails(driverSelectionController.text);
    });
    rentDriverSelectionController.addListener(() {
      fillDriverDetails(rentDriverSelectionController.text);
    });
  }

  /// RxBool variable
  RxBool ptValue = false.obs;
  RxBool cashValue = false.obs;
  RxBool creditCardValue = false.obs;
  RxBool accountValue = false.obs;

  /// drop down API

  ListDriverCommissionModel? listDriverCommission;
  CreateDriverCommission? createDriverCommission;
  bool isCreateDriverCommission = false;

  void resetCreateFields() {
    cashTotalValue = 0.0;
    accountFareTotalVar = 0.0;
    grandTotalVar = 0.0;
    parkingCongestionVar = 0.0;
    totalCommissionVar = 0.0;
    owedVar = 0.0;
    newBalanceVar = 0.0;
    accountWOCmmVar = 0.0;
    oldBalanceVar = 0.0;

    driverSelectionController.clear();
    commissionController.clear();
    pdaRentController.clear();
    fromDateController.clear();
    toDateController.clear();

    selectedIds.clear();
    selectedPaymentTypeIds.clear();
    filterData = null;

    transactionDate = "";
    filterFromDate = "";
    filterToDate = "";

    update();
  }

  getCreateDriverCommission() async {
    resetCreateFields();
    isCreateDriverCommission = true;
    update();
    var response = await Api()
        .get("drivers/commission?active=true&driver_type=COMMISSION", sendCompanyId: true);
    if (response.statusCode == 200) {
      // print("API Response: ${response.data}");
      listDriverCommission = ListDriverCommissionModel.fromJson(response.data);

      oldBalanceVar = 0.0;
    }
    isCreateDriverCommission = false;
    update();
  }

  double oldBalanceVar = 0.0;

  void autoFillDriverDetails(String selectedText) {
    if (selectedText.isEmpty) return;
    final driver = listDriverCommission?.drivers?.firstWhere(
      (d) => "${d.username} ${d.name}".toUpperCase() == selectedText.toUpperCase(),
      // orElse: () => null,
    );

    if (driver != null) {
      commissionController.text = driver.driverCommission ?? "0";
      pdaRentController.text = driver.pdaRent ?? "0";
      oldBalanceVar = double.tryParse(driver.balance?.toString() ?? "0") ?? 0.0;

      //  fields (Commission Pay)
      commissionDueController.text = driver.driverCommission ?? "0";
      currentBalanceController.text = driver.balance?.toString() ?? "0";
      update();
    }
  }

  // checkboxes
  DriverCommissionPaymentModel? paymentTypesModel;
  List<int> selectedPaymentTypeIds = [];
  bool isLoadingPayments = false;

  getPaymentTypes() async {
    isLoadingPayments = true;
    update();

    var response = await Api().get("enumerations/payment-types");
    if (response.statusCode == 200) {
      paymentTypesModel = DriverCommissionPaymentModel.fromJson(response.data);
      print("PAYMENT API DATA: ${response.data}");
    }
    isLoadingPayments = false;
    update();
  }

  // Filter Button

  RxList<Booking> commissionAll = <Booking>[].obs;
  RxList<Booking> filteredCommission = <Booking>[].obs;

  RxString searchRef = ''.obs;
  RxString searchDateTime = ''.obs;
  RxString searchPickup = ''.obs;
  RxString searchDropOff = ''.obs;
  RxString searchVehicle = ''.obs;
  RxString searchAccount = ''.obs;
  RxString searchJourType = ''.obs;
  RxString searchPaymentType = ''.obs;
  RxString searchFare = ''.obs;
  RxString searchPc = ''.obs;
  RxString searchWc = ''.obs;
  RxString searchEdc = ''.obs;
  RxString searchCc = ''.obs;
  RxString searchWComm = ''.obs;
  RxString searchCommission = ''.obs;
  RxString searchTotal = ''.obs;

  DriverCommissionFilterModel? filterData;
  Booking? bookings;
  String filterFromDate = "";
  String filterToDate = "";

  void resolveDefaultDates() {
    final now = DateTime.now();

    if (filterFromDate.isEmpty) {
      final defaultFrom = now.subtract(const Duration(days: 7));
      filterFromDate = defaultFrom.toIso8601String().split("T").first;
    }

    if (filterToDate.isEmpty) {
      final defaultTo =  now;
      filterToDate = defaultTo.toIso8601String().split("T").first;
    }
  }

  bool isFilterLoading = false;

  getDriverCommissionByFilter() async {
    resolveDefaultDates();
    isFilterLoading = true;
    // update();

    final selectedText = driverSelectionController.text;
    final driver = listDriverCommission?.drivers?.firstWhere(
          (d) => "${d.username} ${d.name}".toUpperCase() == selectedText.toUpperCase(),
      orElse: () => null as dynamic,
    );

    String dId = driver?.id?.toString() ?? "";
    String pIds = selectedPaymentTypeIds.isNotEmpty
        ? "[${selectedPaymentTypeIds.join(",")}]"
        : "";

    var response = await Api().get(
      "bookings/driver-commission",
      queryParameters: {
        'driver_id': dId,
        'payment_type_id': pIds,
        'from_date': filterFromDate,
        'to_date': filterToDate,
        "ref_number": searchRef.value.toLowerCase(),
        "datetime": searchDateTime.value.toLowerCase(),
        "pickup": searchPickup.value.toLowerCase(),
        "dropoff": searchDropOff.value.toLowerCase(),
        "vehicle": searchVehicle.value.toLowerCase(),
        "account": searchAccount.value.toLowerCase(),
        "journey_type": searchJourType.value.toLowerCase(),
        "payment_type": searchPaymentType.value.toLowerCase(),
        "fare": searchFare.value.toLowerCase(),
        "parking_charges": searchPc.value.toLowerCase(),
        "waiting_charges": searchWc.value.toLowerCase(),
        "extra_drop_charges": searchEdc.value.toLowerCase(),
        "congestion_charges": searchCc.value.toLowerCase(),
        "total_charges": searchTotal.value.toLowerCase(),
      },
    );
    if (response.statusCode == 200) {
      filterData = DriverCommissionFilterModel.fromJson(response.data);
      commissionAll.value = filterData?.bookings ?? [];
      filteredCommission = commissionAll;

      print("API Response: ${response.data}");
      if (filterData?.bookings != null) {
        for (var booking in filterData!.bookings!) {
          recalculateDriverCommissionRow(booking);
        }
      }
    }
    isFilterLoading = false;
    update();
  }

  void onSearch() {
    getDriverCommissionByFilter();
  }

  /// Frontend filter for calculated W/COMM and COMM columns.
  bool _matchesCommSearch(dynamic booking, String wQuery, String cQuery) {
    final w = wQuery.trim().toLowerCase();
    final c = cQuery.trim().toLowerCase();
    if (w.isEmpty && c.isEmpty) return true;
    if (booking == null) return false;
    if (w.isNotEmpty &&
        !calculateWithoutCommission(booking).toLowerCase().contains(w)) {
      return false;
    }
    if (c.isNotEmpty &&
        !calculateFinalDriverComm(booking).toLowerCase().contains(c)) {
      return false;
    }
    return true;
  }

  List<Booking> get filteredCreateBookings {
    final list = filterData?.bookings ?? [];
    return list
        .where((b) =>
            _matchesCommSearch(b, searchWComm.value, searchCommission.value))
        .toList();
  }

  List<dynamic> get filteredUpdateLineItems {
    final list = updateDriverCommissionByIdModel
            ?.driverCommission?.driverCommissionLineitems ??
        [];
    return list
        .where((item) => _matchesCommSearch(
            item.booking, searchUpdateWComm.value, searchUpdateCommission.value))
        .toList();
  }

  /// Editable cell
  String calculateFinalDriverComm(dynamic booking) {
    if (booking.commission == false) {
      return "0.00";
    }

    double wComm = double.tryParse(calculateWithoutCommission(booking)) ?? 0.0;
    var drPct = booking is CommissionBooking
        ? (updateDriverCommissionByIdModel
                ?.driverCommission?.driver?.driverCommission ??
            0)
        : (booking.driver?.driverCommission ?? 0);

    double drValue = double.tryParse(drPct.toString()) ?? 0.0;
    return ((drValue / 100) * wComm).toStringAsFixed(2);
  }

  void recalculateDriverCommissionRow(dynamic booking) {
    double parse(dynamic value) =>
        double.tryParse(value?.toString() ?? "0") ?? 0.0;

    double f = parse(booking.fares);
    double pc = parse(booking.parkingCharges);
    double wc = parse(booking.waitingCharges);
    double edc = parse(booking.extraDropCharges);
    double cc = parse(booking.congestionCharges);

    double total = f + pc + wc + edc + cc;

    booking.totalCharges = calculateBookingTotalCharges(booking);
    // calculateAllTotals();
    update();
  }

  String calculateWithoutCommission(dynamic booking) {
    double parse(dynamic value) =>
        double.tryParse(value?.toString() ?? "0") ?? 0.0;

    double f = parse(booking.fares);
    double wc = parse(booking.waitingCharges);
    double edc = parse(booking.extraDropCharges);

    double totalWithoutComm = f + wc + edc;
    return totalWithoutComm.toStringAsFixed(2);
  }

  String calculateBookingTotalCharges(dynamic booking) {
    double parse(dynamic value) =>
        double.tryParse(value?.toString() ?? "0") ?? 0.0;

    double f = parse(booking.fares);
    double pc = parse(booking.parkingCharges);
    double wc = parse(booking.waitingCharges);
    double edc = parse(booking.extraDropCharges);
    double cc = parse(booking.congestionCharges);

    double total = f + pc + wc + edc + cc;
    return total.toStringAsFixed(2);
  }


  updateBookingCharges(dynamic booking) async {
    var formData = {
      "fares": (booking.fares ?? "0").toString(),
      "parking_charges": (booking.parkingCharges ?? "0").toString(),
      "waiting_charges": (booking.waitingCharges ?? "0").toString(),
      "extra_drop_charges": (booking.extraDropCharges ?? "0").toString(),
      "congestion_charges": (booking.congestionCharges ?? "0").toString(),
      "total_charges": (booking.totalCharges ?? "0").toString(),
      // "meet_and_greet": "",
    };
    print("Sending Data: $formData");
    var response = await Api()
        .post(formData, "bookings/fare-charges/${booking.id}", auth: true);
    if (response.statusCode == 200) {
      calculateUpdateTotals();
      update();
      BotToast.showText(text: "CHARGES UPDATED SUCCESSFULLY");
    }
  }

  double parseDouble(dynamic value) =>
      double.tryParse(value?.toString() ?? "0") ?? 0.0;

  double getCreateColumnTotal(String field) {
    if (selectedIds.isEmpty) return 0.0;

    final list = filterData?.bookings
            ?.where((b) => selectedIds.contains(b.id.toString()))
            .toList() ??
        [];

    return _calculateListTotal(list, field);
  }

  double getUpdateColumnTotal(String field) {
    final updateItems = updateDriverCommissionByIdModel
        ?.driverCommission?.driverCommissionLineitems;

    if (updateItems == null || updateItems.isEmpty) return 0.0;
    final list =
        updateItems.map((e) => e.booking).where((b) => b != null).toList();

    return _calculateListTotal(list, field);
  }

  double _calculateListTotal(List<dynamic> list, String field) {
    return list.fold(0.0, (sum, item) {
      return sum +
          parseDouble({
            'fare': item.fares,
            'pc': item.parkingCharges,
            'wc': item.waitingCharges,
            'edc': item.extraDropCharges,
            'cc': item.congestionCharges,
            'total': calculateBookingTotalCharges(item),
            'wcomm': calculateWithoutCommission(item),
            'finalcomm': calculateFinalDriverComm(item),
          }[field]);
    });
  }

  double cashTotalValue = 0.0;
  double accountFareTotalVar = 0.0;
  double grandTotalVar = 0.0;
  double parkingCongestionVar = 0.0;
  double totalCommissionVar = 0.0;
  double owedVar = 0.0;
  double newBalanceVar = 0.0;
  double accountWOCmmVar = 0.0;

  void calculateAllTotals() {
    if (filterData?.bookings == null || selectedIds.isEmpty) {
      cashTotalValue = 0.0;
      accountFareTotalVar = 0.0;
      grandTotalVar = 0.0;
      parkingCongestionVar = 0.0;
      totalCommissionVar = 0.0;
      owedVar = 0.0;
      newBalanceVar = 0.0;
      accountWOCmmVar = 0.0;
    } else {
      final selectedBookings = filterData!.bookings!
          .where((b) => selectedIds.contains(b.id.toString()));

      // Cash Total
      cashTotalValue = selectedBookings
          .where((b) => b.paymentType?.id == 1)
          .fold(0.0, (sum, b) {
        if (b.commission == false) return sum + 0.0;
        return sum + (double.tryParse(calculateWithoutCommission(b)) ?? 0.0);
      });
      // Account Fare Total
      accountFareTotalVar = selectedBookings
          .where((b) => b.paymentType?.id == 3)
          .fold(0.0, (sum, b) {
        if (b.commission == false) return sum + 0.0;
        return sum + (double.tryParse(b.fares?.toString() ?? "0") ?? 0.0);
      });

      //   par/con Total
      parkingCongestionVar = selectedBookings
          .where((b) => b.paymentType?.id == 3)
          .fold(0.0, (sum, b) {
        double pc = double.tryParse(b.parkingCharges?.toString() ?? "0") ?? 0.0;
        double cc =
            double.tryParse(b.congestionCharges?.toString() ?? "0") ?? 0.0;
        return sum + pc + cc;
      });

      // Total Commission
      totalCommissionVar = selectedBookings.fold(0.0, (sum, b) {
        return sum + (double.tryParse(calculateFinalDriverComm(b)) ?? 0.0);
      });

      //   Total = Cash + Account
      grandTotalVar = cashTotalValue + accountFareTotalVar;
      // Account Wo-Comm
      accountWOCmmVar = selectedBookings
          .where((b) => b.paymentType?.id == 3 && b.commission == false)
          .fold(0.0, (sum, b) {
        double rowWComm = double.tryParse(calculateWithoutCommission(b)) ?? 0.0;
        return sum + rowWComm;
      });
      owedVar = totalCommissionVar - accountFareTotalVar - parkingCongestionVar;

      newBalanceVar = oldBalanceVar + owedVar;
    }
    update();
  }
  // Update Screen specific variables
  double updateCashTotalValue = 0.0;
  double updateAccountFareTotalVar = 0.0;
  double updateGrandTotalVar = 0.0;
  double updateParkingCongestionVar = 0.0;
  double updateTotalCommissionVar = 0.0;
  double updateOwedVar = 0.0;
  double updateNewBalanceVar = 0.0;
  double updateAccountWOCmmVar = 0.0;

  void calculateUpdateTotals() {
    final updateItems = updateDriverCommissionByIdModel?.driverCommission?.driverCommissionLineitems;

    if (updateItems == null || updateItems.isEmpty) {
      _resetTotals();
      return;
    }

    final List<dynamic> activeBookings =
    updateItems.map((e) => e.booking).where((b) => b != null).toList();

    // 1. Cash Total
    if (activeBookings.isNotEmpty) {
      updateCashTotalValue = activeBookings.fold(0.0, (sum, b) {
        bool isCash = b?.paymentType?.name?.toString().toLowerCase() == "cash";
        if (isCash && b?.commission == true) {
          return sum + parseDouble(calculateWithoutCommission(b));
        }
        return sum;
      });
    } else {
      updateCashTotalValue = double.tryParse(updateDriverCommissionByIdModel?.driverCommission?.cashJobsTotal ?? "0") ?? 0.0;
    }

    // 2. account total
    if (activeBookings.isNotEmpty) {
      updateAccountFareTotalVar = activeBookings.fold(0.0, (sum, b) {
        bool isAccount = b?.paymentType?.name?.toString().toLowerCase() == "account";
        if (isAccount && b?.commission == true) {
          return sum + parseDouble(b?.fares);
        }
        return sum;
      });
    } else {
      updateAccountFareTotalVar = double.tryParse(updateDriverCommissionByIdModel?.driverCommission?.accountJobsTotal ?? "0") ?? 0.0;
    }


    // 3. Parking/Congestion
    updateParkingCongestionVar = activeBookings.fold(0.0, (sum, b) {
      bool isAccount = b?.paymentType?.name?.toString().toLowerCase() == "account";
      if (isAccount) {
        return sum + parseDouble(b?.parkingCharges) + parseDouble(b?.congestionCharges);
      }
      return sum;
    });

    // 4. Total Commission

    if (activeBookings.isNotEmpty) {
      updateTotalCommissionVar = activeBookings.fold(0.0, (sum, b) {
      return sum + parseDouble(calculateFinalDriverComm(b));
    });
    } else {
      updateTotalCommissionVar = double.tryParse(updateDriverCommissionByIdModel?.driverCommission?.commissionTotal ?? "0") ?? 0.0;
    }


    // 5. Account Wo-Comm
    updateAccountWOCmmVar = activeBookings.fold(0.0, (sum, b) {
      bool isAccount = b?.paymentType?.name?.toString().toLowerCase() == "account";
      if (isAccount && b?.commission == false) {
        return sum + parseDouble(calculateWithoutCommission(b));
      }
      return sum;
    });

    // 6. Grand Totals Logic
    updateGrandTotalVar = updateCashTotalValue + updateAccountFareTotalVar;
    updateOwedVar = updateTotalCommissionVar - updateAccountFareTotalVar - updateParkingCongestionVar;
    updateNewBalanceVar = oldBalanceVar + updateOwedVar;
    update();
  }

  void _resetTotals() {
    updateCashTotalValue = 0.0;
    updateAccountFareTotalVar = 0.0;
    updateGrandTotalVar = 0.0;
    updateParkingCongestionVar = 0.0;
    updateTotalCommissionVar = 0.0;
    updateOwedVar = 0.0;
    updateAccountWOCmmVar = 0.0;
    update();
  }

  void updateCommissionOnToggle() {
    final updateItems = updateDriverCommissionByIdModel
        ?.driverCommission?.driverCommissionLineitems;

    if (updateItems == null) return;

    final List<dynamic> activeBookings =
        updateItems.map((e) => e.booking).where((b) => b != null).toList();

    updateTotalCommissionVar = activeBookings.fold(0.0, (sum, b) {
      return sum + double.parse(calculateFinalDriverComm(b));
    });

    updateOwedVar = updateTotalCommissionVar -
        updateAccountFareTotalVar -
        updateParkingCongestionVar;
    updateNewBalanceVar = oldBalanceVar + updateOwedVar;

    update();
  }

  // Save
  bool saveDriverCommissionLoad = false;

  saveDriverCommission() async {
    saveDriverCommissionLoad = true;
    update();

    String finalDate = transactionDate.isEmpty
        ? DateTime.now().toIso8601String().split("T").first
        : transactionDate;

    final selectedText = driverSelectionController.text;
    final driver = listDriverCommission?.drivers?.firstWhere(
          (d) => "${d.username} ${d.name}".toUpperCase() == selectedText.toUpperCase(),
      orElse: () => null as dynamic,
    );

    String dId = driver?.id?.toString() ?? "";

    var formData = {
      "transaction_date": finalDate,
      "driver_id": dId,
      "jobs_total": grandTotalVar.toStringAsFixed(2),
      "commission_total": totalCommissionVar.toStringAsFixed(2),
      "cash_jobs_total": cashTotalValue.toStringAsFixed(2),
      "account_jobs_total": accountFareTotalVar.toStringAsFixed(2),
      "owed": owedVar.toStringAsFixed(2),
      "old_balance": oldBalanceVar.toStringAsFixed(2),
      "current_balance": newBalanceVar.toStringAsFixed(2),
      "from_date": filterFromDate,
      "to_date": filterToDate,
      "last_modified": filterToDate,
      "driver_commission_lineitems": selectedIds
          .map((id) => {"booking_id": int.tryParse(id) ?? id})
          .toList(),
    };
    print("Submitting Payload: $formData");
    var response =
        await Api().post(formData, "driver_commission/add", sendCompanyId: true, auth: true);
    if (response.statusCode == 200) {
      BotToast.showText(text: "DRIVER COMMISSION ADDED SUCCESSFULLY!");
      clearDriverCommission();
    }
    saveDriverCommissionLoad = false;
    update();
  }

  var datePickerKey = 0;

  void clearDriverCommission() {
    driverSelectionController.clear();
    selectedIds.clear();
    selectedPaymentTypeIds.clear();
    commissionController.clear();
    pdaRentController.clear();
    filterData = null;
    transactionDate = "";
    filterFromDate = "";
    filterToDate = "";
    cashTotalValue = 0.0;
    grandTotalVar = 0.0;
    owedVar = 0.0;
    oldBalanceVar = 0.0;
    newBalanceVar = 0.0;
    accountFareTotalVar = 0.0;
    accountWOCmmVar = 0.0;
    parkingCongestionVar = 0.0;
    totalCommissionVar = 0.0;
    searchWComm.value = '';
    searchCommission.value = '';
    datePickerKey++;
    update();
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER Commission screen functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER Commission list functionality

  RxList<DriverCommissionModel> commissionListAll = <DriverCommissionModel>[].obs;
  RxList<DriverCommissionModel> filteredCommissionList = <DriverCommissionModel>[].obs;

  RxString searchUserName = ''.obs;
  RxString searchDrvName = ''.obs;
  RxString searchDrvCommission = ''.obs;
  RxString searchLastModified = ''.obs;


  DriverCommissionModel? driverCommission;
  RxBool isLoading = false.obs;

  getDriverCommission() async {
    isLoading(true);
    var response = await Api().get("driver_commission/distinct", sendCompanyId: true,
    queryParameters: {
      "username": searchUserName.value.toLowerCase(),
      "name": searchDrvName.value.toLowerCase(),
      "commission": searchDrvCommission.value.toLowerCase(),
      "last_modified": searchLastModified.value.toLowerCase(),
    });

    if (response.statusCode == 200) {
      driverCommission = DriverCommissionModel.fromJson(response.data);
      print("Error fetching driver commission: $e");
      isLoading(false);
      update();
    }
  }

  void onSearchCommission() {
    getDriverCommission();
  }


  // For Alert
  DriverCommissionAlertModel? driverCommissionAlert;
  bool isLoadingDriverCommission = false;

  getDriverCommissionDetails(id) async {
    isLoadingDriverCommission = true;
    update();
    var response = await Api().get(
      "driver_commission/driverid?driver_id=$id",
      sendCompanyId: true,
    );

    if (response.statusCode == 200) {
      // print(response.data);
      driverCommissionAlert =
          DriverCommissionAlertModel.fromJson(response.data);
      isLoadingDriverCommission = false;
      update();
    }
  }

  // Delete
  driverCommissionDelete(int? id) async {
    var response = await Api().delete("driver_commission/delete/$id");
    if (response.statusCode == 200) {
      getDriverCommission();
      BotToast.showText(text:"DRIVER COMMISSION DELETED SUCCESSFULLY!");
      print("DriverCommission deleted successfully!");
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER Commission list functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Update Driver Commission Screen functionality

  String updateTransactionDateController = "2000-01-01";
  String updateFilterFromDate = "";
  String updateFilterToDate = "";

  UpdateDriverCommissionByIdModel? updateDriverCommissionByIdModel;
  UpdateDriverCommission? updateDriverCommission;

  ListDriverCommissionModel? updateDriverCommissionModel;
  CreateDriverCommission? UpdatedDriverCommission;
  bool isLoadingUpdate = false;

  Rxn<UpdateDriverCommission> updateDriverComm = Rxn<UpdateDriverCommission>();
  int? selectedUpdateCommissionId;

  RxString searchUpdateRef = ''.obs;
  RxString searchUpdateDateTime = ''.obs;
  RxString searchUpdatePickup = ''.obs;
  RxString searchUpdateDropOff = ''.obs;
  RxString searchUpdateVehicle = ''.obs;
  RxString searchUpdateAccount = ''.obs;
  RxString searchUpdateJourType = ''.obs;
  RxString searchUpdatePaymentType = ''.obs;
  RxString searchUpdateFare = ''.obs;
  RxString searchUpdatePc = ''.obs;
  RxString searchUpdateWc = ''.obs;
  RxString searchUpdateEdc = ''.obs;
  RxString searchUpdateCc = ''.obs;
  RxString searchUpdateWComm = ''.obs;
  RxString searchUpdateCommission = ''.obs;
  RxString searchUpdateTotal = ''.obs;


  getDriverCommissionData({selectedId, bool showLoading = true}) async {
    if (selectedId != null) {
      selectedUpdateCommissionId = selectedId;
    }

    final commId = selectedId ?? selectedUpdateCommissionId ?? updateDriverCommissionByIdModel?.driverCommission?.id;
    if (commId == null) return;

    if (showLoading) {
      isLoadingUpdate = true;
      update();
    }

    var response = await Api().get("driver_commission/getbyid/$commId",
    queryParameters: {
      "ref_number": searchUpdateRef.value.toLowerCase(),
      "datetime": searchUpdateDateTime.value.toLowerCase(),
      "pickup": searchUpdatePickup.value.toLowerCase(),
      "dropoff": searchUpdateDropOff.value.toLowerCase(),
      "vehicle": searchUpdateVehicle.value.toLowerCase(),
      "account": searchUpdateAccount.value.toLowerCase(),
      "journey_type": searchUpdateJourType.value.toLowerCase(),
      "payment_type": searchUpdatePaymentType.value.toLowerCase(),
      "fare": searchUpdateFare.value.toLowerCase(),
      "parking_charges": searchUpdatePc.value.toLowerCase(),
      "waiting_charges": searchUpdateWc.value.toLowerCase(),
      "extra_drop_charges": searchUpdateEdc.value.toLowerCase(),
      "congestion_charges": searchUpdateCc.value.toLowerCase(),
      "total_charges": searchUpdateTotal.value.toLowerCase(),
    });

    if (response.statusCode == 200) {
      updateDriverCommissionByIdModel = UpdateDriverCommissionByIdModel.fromJson(response.data);
      updateDriverComm.value = updateDriverCommissionByIdModel?.driverCommission;

      _assignApiResponseToVariables(updateDriverCommissionByIdModel?.driverCommission);
    }
    isLoadingUpdate = false;
    update();
  }

  void onSearchUpdate() {
    getDriverCommissionData(showLoading: false);
  }


// Helper Function
  void _assignApiResponseToVariables(dynamic data) {
    if (data == null) return;

    double parse(String? val) => double.tryParse(val ?? "0") ?? 0.0;

    updateCashTotalValue = parse(data.cashJobsTotal);
    updateGrandTotalVar = parse(data.jobsTotal);
    updateOwedVar = parse(data.owed);
    oldBalanceVar = parse(data.oldBalance);
    updateNewBalanceVar = parse(data.currentBalance);
    updateAccountFareTotalVar = parse(data.accountJobsTotal);
    updateTotalCommissionVar = parse(data.commissionTotal);
    updateDriverSelectionController.text = "${data.driver?.username ?? ''} ${data.driver?.name ?? ''}";
    UpdateCommissionController.text = (data.driver?.driverCommission ?? "0").toString();
    UpdatePdaRentController.text = (data.driver?.pdaRent ?? "0").toString();
    String formatDate(dynamic date) => date?.toString().split(' ')[0] ?? "2000-01-01";
    updateFilterFromDate = formatDate(data.fromDate);
    updateFilterToDate = formatDate(data.toDate);
    updateTransactionDateController = formatDate(data.transactionDate);

    if (data.driverCommissionLineitems != null) {
      for (var item in data.driverCommissionLineitems!) {
        if (item.booking != null) {
          item.booking.commission = true;
        }
      }
    }

    calculateUpdateTotals();
  }

  // UpdateScreenSave
  bool saveUpdatedCommissionLoad = false;

  saveUpdatedCommission(int selectedId) async {
    try {
      saveUpdatedCommissionLoad = true;
      update();

      String dId = updateDriverCommissionByIdModel?.driverCommission?.driverId?.toString() ?? "";

      // String dId = driverSelectionController.text.split(" ").first;
      String todayDate = DateTime.now().toIso8601String().split("T").first;

      final updateItems = updateDriverCommissionByIdModel
          ?.driverCommission?.driverCommissionLineitems
          ?.where((e) => e.booking?.commission == true)
          .toList();

      var formData = {
        "transaction_date": updateTransactionDateController,
        "driver_id": dId,
        "jobs_total": updateGrandTotalVar.toStringAsFixed(2),
        "commission_total": updateTotalCommissionVar.toStringAsFixed(2),
        "cash_jobs_total": updateCashTotalValue.toStringAsFixed(2),
        "account_jobs_total": updateAccountFareTotalVar.toStringAsFixed(2),
        "owed": updateOwedVar.toStringAsFixed(2),
        "old_balance": oldBalanceVar.toStringAsFixed(2),
        "current_balance": updateNewBalanceVar.toStringAsFixed(2),
        "from_date": updateFilterFromDate,
        "to_date": updateFilterToDate,
        "last_modified": todayDate,
        "driver_commission_lineitems":
            updateItems?.map((e) => {"booking_id": e.bookingId}).toList() ?? [],
      };
      print(formData);

      var response = await Api()
          .post(formData, "driver_commission/update/$selectedId", auth: true);

      if (response.statusCode == 200) {
        BotToast.showText(text: "DRIVER COMMISSION UPDATED SUCCESSFULLY");
        clearUpdateCommissionData();
      }
    } catch (err) {
      print("Error: $err");
      BotToast.showText(text: "Update Failed!");
    }
    saveUpdatedCommissionLoad = false;
    update();
  }

  void clearUpdateCommissionData() {
    updateDriverSelectionController.clear();
    UpdateCommissionController.clear();
    UpdatePdaRentController.clear();
    updateTransactionDateController = DateTime.now().toIso8601String().split("T").first;
    updateFilterFromDate = "";
    updateFilterToDate = "";
    updateCashTotalValue = 0.0;
    updateGrandTotalVar = 0.0;
    updateOwedVar = 0.0;
    oldBalanceVar = 0.0;
    updateNewBalanceVar = 0.0;
    updateAccountFareTotalVar = 0.0;
    updateTotalCommissionVar = 0.0;
    searchUpdateWComm.value = '';
    searchUpdateCommission.value = '';

    updateDriverCommissionByIdModel = null;
    update();
  }

  /// Download pdf
  Future<void> exportToPdf({int? selectedId}) async {
    if (selectedId != null) {
      await getDriverCommissionData(selectedId: selectedId);
    }
    final mainData = updateDriverCommissionByIdModel?.driverCommission;
    if (mainData == null) {
      BotToast.showText(text: "NO COMMISSION DATA FOUND TO EXPORT.");
      return;
    }
    if (subsDiaryModel == null) {
      await getSubsidiary();
    }

    final subId = mainData.driver?.subsidiaryId;
    Subsidiaries? matchedSubsidiary;
    if (subId != null && subsDiaryModel?.subsidiaries != null) {
      matchedSubsidiary =
          subsDiaryModel!.subsidiaries!.firstWhereOrNull((s) => s.id == subId);
    }
    final subsidiaryData = matchedSubsidiary ??
        selectedSubsidiary ??
        (subsDiaryModel?.subsidiaries?.isNotEmpty ?? false
            ? subsDiaryModel!.subsidiaries!.first
            : null);

    final String finalHtml = _buildDriverCommissionHtml(
      mainData: mainData,
      subsidiaryData: subsidiaryData,
      isLive: selectedId == null,
    );
    _downloadHtmlFile(
      finalHtml,
      "Driver_Commission_Report.html",
    );
  }

  ///Download Excel
  Future<void> exportToExcel() async {
    var excel = Excel.createExcel();
    String sheetName = "Driver Commission";
    Sheet sheetObject = excel[sheetName];
    excel.delete('Sheet1');

    //  Headers
    List<String> headers = [
      'REF #',
      'DATETIME',
      'PICKUP',
      'DROPOFF',
      'VEH',
      'ACC',
      'J/T',
      'P/T',
      'FARE',
      'PC',
      'WC',
      'EDC',
      'CC',
      'W/COMM',
      'COMM',
      'TOTAL'
    ];
    sheetObject.appendRow(headers.map((e) => TextCellValue(e)).toList());

    // 3. Data Rows
    final items = updateDriverCommissionByIdModel
            ?.driverCommission?.driverCommissionLineitems ??
        [];
    for (var item in items) {
      final b = item.booking;
      if (b == null) continue;

      sheetObject.appendRow([
        TextCellValue(b.referenceNumber ?? ""),
        TextCellValue("${b.pickupDate ?? ""} ${b.pickupTime ?? ""}"),
        TextCellValue((b.pickup ?? "").toUpperCase()),
        TextCellValue((b.dropoff ?? "").toUpperCase()),
        TextCellValue((b.vehicleType?.name?.toLowerCase() ?? "").toUpperCase()),
        TextCellValue((b.account?.name ?? "").toUpperCase()),
        TextCellValue((b.journeyType?.journeyType ?? "").toUpperCase()),
        TextCellValue((b.paymentType?.name ?? "").toUpperCase()),
        DoubleCellValue(double.tryParse(b.fares?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.parkingCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.waitingCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.extraDropCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.congestionCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(calculateWithoutCommission(b).toString()) ?? 0.0),
        DoubleCellValue(double.tryParse(calculateFinalDriverComm(b).toString()) ?? 0.0),
        DoubleCellValue(double.tryParse(calculateBookingTotalCharges(b).toString()) ?? 0.0),
        // DoubleCellValue(double.tryParse(b.totalCharges?.toString() ?? '0') ?? 0.0),
      ]);
    }

    try {
      var fileBytes = excel.encode();
      if (fileBytes != null) {
        final content = base64Encode(fileBytes);
        final anchor = html.AnchorElement(
            href:
                "data:application/octet-stream;charset=utf-16le;base64,$content")
          ..setAttribute("download", "Driver_Commission_Report.xlsx")
          ..click();
      }
    } catch (e) {
      print("Excel Error: $e");
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Update Driver Commission Screen functionality

///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> Driver Login/Logout

  DriverLoginLogoutModel? driverLoginLogoutModel;
  var driverLoginCurrentPage = 1.obs;
  var driverLoginTotalPage = 1.obs;
  final int driverLoginLimit = 15;
  RxList<Driver> driverLoginAll = <Driver>[].obs;
  RxList<Driver> driverLoginFilter = <Driver>[].obs;
  RxString searchUsername = ''.obs;
  RxString searchName = ''.obs;
  RxString searchLoginVehicleName = ''.obs;
  RxString searchVehicleloginExpiry = ''.obs;
  RxString searchDriverloginExpiry = ''.obs;
  RxString searchMOTLoginExpiry = ''.obs;
  RxString searchMOT2LoginExpiry = ''.obs;
  RxString searchInsuranceLoginExpiry = ''.obs;
  RxString searchLicenseLoginExpiry = ''.obs;
  RxString searchMobileLogin = ''.obs;
  RxString searchSubsiDiaryLogin = ''.obs;

  RxBool activeLogout = false.obs;
  bool isLoadingDriverlogin = false;

  getDriverLoginLogout() async {
    isLoadingDriverlogin = true;
    update();
      String status = activeLogout.value ? "logged_out" : "logged_in";
      var response = await Api().get("drivers/session", queryParameters: {
        'session_status': status,
        'page': driverLoginCurrentPage.value, // Pagination fix
        'limit': driverLoginLimit,
        "name": searchName.value.toLowerCase(),
        "username": searchUsername.value.toLowerCase(),
        "vehicle_type": searchLoginVehicleName.value.toLowerCase(),
        "end_date": searchDriverloginExpiry.value.toLowerCase(),
        "vehicle_end_date": searchVehicleloginExpiry.value.toLowerCase(),
        "mot_expiry": searchMOTLoginExpiry.value.toLowerCase(),
        "mot2_expiry": searchMOT2LoginExpiry.value.toLowerCase(),
        "insurance_expiry": searchInsuranceLoginExpiry.value.toLowerCase(),
        "licence_expiry": searchLicenseLoginExpiry.value.toLowerCase(),
        "mobile": searchMobileLogin.value.toLowerCase(),
        "subsidiary": searchSubsiDiaryLogin.value.toLowerCase(),
      }, sendCompanyId: true,);

      if (response.statusCode == 200) {
        driverLoginLogoutModel = DriverLoginLogoutModel.fromJson(response.data);
        driverLoginTotalPage.value = driverLoginLogoutModel?.totalPages ?? 1;
        driverLoginAll.value = driverLoginLogoutModel?.drivers ?? [];
        driverLoginFilter.value = driverLoginAll;
        print('Drivers Loaded: ${driverLoginAll.length}');
      isLoadingDriverlogin = false;
      update();
      print("Error fetching drivers: $e");
      }

  }

  void driverloginSearch() {
    driverLoginCurrentPage.value = 1;
    getDriverLoginLogout();
  }

  void driverloginPage(int page) {
    driverLoginCurrentPage.value = page;
    getDriverLoginLogout();
  }



  // // Delete
  driverLoginLogoutDelete(int? id) async {
    var response = await Api().delete("drivers/delete/$id");
    if (response.statusCode == 200) {
      getDriverLoginLogout();
      BotToast.showText(text:"DRIVER LOGIN LOGOUT DELETED SUCCESSFULLY!");
      print("Driver Login logout deleted successfully!");
    }
  }


  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Driver Rent Screen functionality

  final rentWeekController = TextEditingController();
  final updateRentWeekController = TextEditingController();
  final pdaRentWeekController = TextEditingController();
  final updatePdaRentWeekController = TextEditingController();
  final TextEditingController rentFromDateController = TextEditingController();
  final TextEditingController rentToDateController = TextEditingController();
  TextEditingController rentDriverSelectionController = TextEditingController();
  TextEditingController updateRentDriverSelectionController = TextEditingController();
  String rentTransactionDate = "";
  // Set<String> selectedBookings = {};

  ///drop down API
  DriverRentModel? driverRentModel;
  bool isCreateDriverRent = false;

  void resetCreateRentFields() {
    cashTotal = 0.0;
    accountTotal = 0.0;
    grandTotal = 0.0;
    parkingCongestion = 0.0;
    rentTotal = 0.0;
    owed = 0.0;
    newBalance = 0.0;
    oldBalance = 0.0;

    rentDriverSelectionController.clear();
    rentWeekController.clear();
    pdaRentWeekController.clear();
    rentFromDateController.clear();
    rentToDateController.clear();

    selectedIds.clear();
    selectedPaymentTypeIds.clear();
    driverRentFilterModel = null;

    rentTransactionDate = "";
    rentFilterFromDate = "";
    rentFilterToDate = "";

    update();
  }

  getDriver() async {
    resetCreateRentFields();
    isCreateDriverRent = true;
    update();
    var response =
    await Api().get("drivers/commission?active=true&driver_type=RENT/WEEK", sendCompanyId: true,);
    if (response.statusCode == 200) {
      print("API Response: ${response.data}");
      driverRentModel = DriverRentModel.fromJson(response.data);

      oldBalance = 0.0;
      rentTotal = 0.0;
    }
    isCreateDriverRent = false;
    update();
  }

  double oldBalance = 0.0;
  double rentTotal = 0.0;

  void fillDriverDetails(String selectedText) {
    if (selectedText.isEmpty) return;
    final driver = driverRentModel?.drivers?.firstWhere(
      (d) => "${d.username} ${d.name}".toUpperCase() == selectedText.toUpperCase(),
      // orElse: () => null,
    );

    if (driver != null) {
      rentWeekController.text = driver.driverCommission ?? "0";
      pdaRentWeekController.text = driver.pdaRent ?? "0";
      oldBalance = double.tryParse(driver.balance?.toString() ?? "0") ?? 0.0;
      rentTotal = double.tryParse(driver.driverCommission?.toString() ?? "0") ?? 0.0;

      commissionDueController.text = driver.driverCommission ?? "0";
      currentBalanceController.text = driver.balance?.toString() ?? "0";
      update();
    }
  }

  // Filter Button
  RxList<RentBooking> rentAll = <RentBooking>[].obs;
  RxList<RentBooking> filteredRent = <RentBooking>[].obs;

  RxString searchRentRef = ''.obs;
  RxString searchRentDateTime = ''.obs;
  RxString searchRentPickup = ''.obs;
  RxString searchRentDropOff = ''.obs;
  RxString searchRentVehicle = ''.obs;
  RxString searchRentAccount = ''.obs;
  RxString searchRentJourType = ''.obs;
  RxString searchRentPaymentType = ''.obs;
  RxString searchRentFare = ''.obs;
  RxString searchRentPc = ''.obs;
  RxString searchRentWc = ''.obs;
  RxString searchRentEdc = ''.obs;
  RxString searchRentCc = ''.obs;
  RxString searchRentTotal = ''.obs;

  DriverRentFilterModel? driverRentFilterModel;
  RentBooking? rentBooking;
  String rentFilterFromDate = "";
  String rentFilterToDate = "";
  bool isRentFilterLoading = false;

  void resolveDefaultRentDates() {
    final now = DateTime.now();

    if (rentFilterFromDate.isEmpty) {
      final defaultFrom = now.subtract(const Duration(days: 7));
      rentFilterFromDate = defaultFrom.toIso8601String().split("T").first;
    }

    if (rentFilterToDate.isEmpty) {
      final defaultTo =  now;
      rentFilterToDate = defaultTo.toIso8601String().split("T").first;
    }
  }

  getDriverRentByFilter() async {

    resolveDefaultRentDates();
    isRentFilterLoading = true;
    // update();

    final selectedText = rentDriverSelectionController.text;
    final driver = driverRentModel?.drivers?.firstWhere(
          (d) => "${d.username} ${d.name}".toUpperCase() == selectedText.toUpperCase(),
      orElse: () => null as dynamic,
    );

    String drId = driver?.id?.toString() ?? "";
    String pIds = selectedPaymentTypeIds.isNotEmpty
        ? "[${selectedPaymentTypeIds.join(",")}]"
        : "";

    var response = await Api().get(
      "bookings/driver-rent",
      queryParameters: {
        'driver_id': drId,
        'payment_type_id': pIds,
        'from_date': rentFilterFromDate,
        'to_date': rentFilterToDate,
        "ref_number": searchRentRef.value.toLowerCase(),
        "datetime": searchRentDateTime.value.toLowerCase(),
        "pickup": searchRentPickup.value.toLowerCase(),
        "dropoff": searchRentDropOff.value.toLowerCase(),
        "vehicle": searchRentVehicle.value.toLowerCase(),
        "account": searchRentAccount.value.toLowerCase(),
        "journey_type": searchRentJourType.value.toLowerCase(),
        "payment_type": searchRentPaymentType.value.toLowerCase(),
        "fare": searchRentFare.value.toLowerCase(),
        "parking_charges": searchRentPc.value.toLowerCase(),
        "waiting_charges": searchRentWc.value.toLowerCase(),
        "extra_drop_charges": searchRentEdc.value.toLowerCase(),
        "congestion_charges": searchRentCc.value.toLowerCase(),
        "total_charges": searchRentTotal.value.toLowerCase(),
      },
    );
    print("API Response: ${response.data}");
    if (response.statusCode == 200) {
      driverRentFilterModel = DriverRentFilterModel.fromJson(response.data);
      rentAll.value = driverRentFilterModel?.bookings ?? [];
      filteredRent = rentAll;

      if (driverRentFilterModel?.bookings != null) {
        for (var booking in driverRentFilterModel!.bookings!) {
          recalculateDriverCommissionRow(booking);
        }
      }
    }
    isRentFilterLoading = false;
    update();
  }

  void onSearchRent() {
    getDriverRentByFilter();
  }

  double doubleParse(dynamic value) =>
      double.tryParse(value?.toString() ?? "0") ?? 0.0;

  double getCreateRentColumnTotal(String field) {
    if (selectedIds.isEmpty) return 0.0;

    final list = driverRentFilterModel?.bookings
            ?.where((b) => selectedIds.contains(b.id.toString()))
            .toList() ??
        [];

    return _calculateRentListTotal(list, field);
  }
  double getUpdateRentColumnTotal(String field) {
    final list = updateDriverRentByIdModel?.driverRent?.driverRentLineitems ?? [];

    if (list.isEmpty) return 0.0;

    return _calculateRentListTotal(list, field);
  }

  double _calculateRentListTotal(List<dynamic> list, String field) {
    return list.fold(0.0, (sum, item) {
      dynamic data;
      if (item is DriverRentLineitem) {
        data = item.booking;
      } else {
        data = item;
      }

      if (data == null) return sum;
      final Map<String, dynamic> mapping = {
        'fare': data.fares,
        'pc': data.parkingCharges,
        'wc': data.waitingCharges,
        'edc': data.extraDropCharges,
        'cc': data.congestionCharges,
        'total': calculateBookingTotalCharges(data),
      };

      return sum + doubleParse(mapping[field]);
    });
  }

  double cashTotal = 0.0;
  double accountTotal = 0.0;
  double grandTotal = 0.0;
  double parkingCongestion = 0.0;
  double owed = 0.0;
  double newBalance = 0.0;

  void calculateTotals() {
    double parseD(dynamic val) => double.tryParse(val?.toString() ?? "0") ?? 0.0;

    if (driverRentFilterModel?.bookings == null || selectedIds.isEmpty) {
      cashTotal = 0.0;
      accountTotal = 0.0;
      parkingCongestion = 0.0;
      grandTotal = 0.0;
      owed = 0.0;
      newBalance = 0.0;
      update();
      return;
    }

    final selectedBookings = driverRentFilterModel!.bookings
        ?.where((b) => selectedIds.contains(b.id.toString()));

    // Cash Total
    cashTotal = selectedBookings!.where((b) => b.paymentTypeId == 1).fold(0.0, (sum, b) {
      return sum + parseD(b.fares) + parseD(b.waitingCharges) + parseD(b.extraDropCharges);
    });

    // 2. ACCOUNT TOTAL
    accountTotal = selectedBookings.where((b) => b.paymentTypeId == 3).fold(0.0, (sum, b) {
      return sum + parseD(b.fares) + parseD(b.waitingCharges) + parseD(b.extraDropCharges);
    });

    // 3. PARKING/CONGESTION TOTAL (All Selected Bookings)
    parkingCongestion = selectedBookings.fold(0.0, (sum, b) {
      return sum + parseD(b.parkingCharges) + parseD(b.congestionCharges);
    });

    // 4. GRAND TOTAL (Cash + Account)
    grandTotal = cashTotal + accountTotal;
    // 5. Owed (total - rentTotal)
    owed = grandTotal - rentTotal;
    // . NewBalance (owed + OldBalance)
    newBalance = owed + oldBalance;

    update();
  }

  // update calculation

  double updateCashTotal = 0.0;
  double updateAccountTotal = 0.0;
  double updateGrandTotal = 0.0;
  double updateParkingCongestion = 0.0;
  double updateOwed = 0.0;
  double updateNewBalance = 0.0;
  double oBalance = 0.0;
  double rTotal = 0.0;

  void updateTotals() {
    final rentData = updateDriverRentByIdModel?.driverRent;
    final updateItems = rentData?.driverRentLineitems;

    if (updateItems == null || updateItems.isEmpty) {
      _resetTotal();
      return;
    }

    double parseD(dynamic val) => double.tryParse(val?.toString() ?? "0") ?? 0.0;

    // 1. Reset values
    updateCashTotal = 0.0;
    updateAccountTotal = 0.0;
    updateParkingCongestion = 0.0;

    for (var item in updateItems) {
      var b = item.booking;
      if (b == null) continue;

      // double rowTotal = parseD(b.totalCharges);
      double rowTotal = parseD(calculateBookingTotalCharges(b));
      double rowPC = parseD(b.parkingCharges);
      double rowCC = parseD(b.congestionCharges);

      double netAmount = rowTotal - (rowPC + rowCC);
      String pType = b.paymentType?.name?.toLowerCase() ?? "";

      if (pType == "cash") {
        updateCashTotal += netAmount;
      } else if (pType == "account") {
        updateAccountTotal += netAmount;
      }
      updateParkingCongestion += (rowPC + rowCC);
    }

    // 3. Grand Total
    updateGrandTotal = updateCashTotal + updateAccountTotal;

    // 4. Owed calculation
    rTotal = parseD(rentData?.driver?.driverCommission);
    updateOwed = updateGrandTotal - rTotal;

    // 5. Balance calculation
    oBalance = parseD(rentData?.oldBalance);
    updateNewBalance = updateOwed + oBalance;

    update();
  }
  void _resetTotal() {
    updateCashTotal = 0.0;
    updateAccountTotal = 0.0;
    updateGrandTotal = 0.0;
    updateParkingCongestion = 0.0;
    updateOwed = 0.0;
    updateNewBalance = 0.0;
    oBalance = 0.0;
    rTotal = 0.0;
    update();
  }

  // Save
  bool saveDriverRentLoad = false;

  saveDriverRent() async {
    saveDriverRentLoad = true;
    update();

    String finalTDate = rentTransactionDate.isEmpty
        ? DateTime.now().toIso8601String().split("T").first
        : rentTransactionDate;

    final selectedText = rentDriverSelectionController.text;
    final driver = driverRentModel?.drivers?.firstWhere(
          (d) => "${d.username} ${d.name}".toUpperCase() == selectedText.toUpperCase(),
      orElse: () => null as dynamic,
    );

    String drId = driver?.id?.toString() ?? "";


    var formData = {
      "transaction_date": finalTDate,
      "driver_id": drId,
      "jobs_total": grandTotal.toStringAsFixed(2),
      "rent_total": rentTotal.toStringAsFixed(2),
      "cash_jobs_total": cashTotal.toStringAsFixed(2),
      "account_jobs_total": accountTotal.toStringAsFixed(2),
      "owed": owed.toStringAsFixed(2),
      "old_balance": oldBalance.toStringAsFixed(2),
      "current_balance": newBalance.toStringAsFixed(2),
      "from_date": rentFilterFromDate,
      "to_date": rentFilterToDate,
      "last_modified": rentFilterToDate,
      "driver_rent_lineitems": selectedIds
          .map((id) => {"booking_id": int.tryParse(id) ?? id})
          .toList(),
    };
    print("Submitting Payload: $formData");
    var response = await Api().post(formData, "driver_rent/add",sendCompanyId: true, auth: true);
    if (response.statusCode == 200) {
      BotToast.showText(text: "DRIVER RENT ADDED SUCCESSFULLY!");
      clearDriverRent();
    }
    saveDriverRentLoad = false;
    update();
  }

  void clearDriverRent() {
    rentDriverSelectionController.clear();
    selectedIds.clear();
    selectedPaymentTypeIds.clear();
    rentWeekController.clear();
    pdaRentWeekController.clear();
    driverRentFilterModel = null;
    rentTransactionDate = "";
    rentFilterFromDate = "";
    rentFilterToDate = "";
    cashTotal = 0.0;
    grandTotal = 0.0;
    owed = 0.0;
    oldBalance = 0.0;
    newBalance = 0.0;
    accountTotal = 0.0;
    parkingCongestion = 0.0;
    rentTotal = 0.0;
    datePickerKey++;
    update();
  }



  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Driver Rent Screen functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Driver Rent List functionality

  ListDriverRentModel? listDriverRentModel;
  RxBool isListLoading = false.obs;

  RxList<DriverRentList> driverRentAll = <DriverRentList>[].obs;
  RxList<DriverRentList> filteredRentAll = <DriverRentList>[].obs;

  RxString searchRentUsername = ''.obs;
  RxString searchRentName = ''.obs;
  RxString searchDriverRent = ''.obs;
  RxString searchRentLastModified = ''.obs;

  getDriverRent() async {
    isListLoading(true);
    // update();

    try {
    var response = await Api().get("driver_rent/distinct", sendCompanyId: true,
    queryParameters: {
      "username": searchRentUsername.value.toLowerCase(),
      "name": searchRentName.value.toLowerCase(),
      "driver_rent": searchDriverRent.value.toLowerCase(),
      "last_modified": searchRentLastModified.value.toLowerCase(),
    }
    );

    if (response.statusCode == 200) {
      listDriverRentModel = ListDriverRentModel.fromJson(response.data);
      driverRentAll.value = listDriverRentModel?.driverRents ?? [];
      filteredRentAll = driverRentAll;
    } else {
      print("Error fetching driver rent: ${response.statusCode}");
    }
    } catch (e) {
      print("Error fetching driver rent: $e");
    } finally {
      isListLoading(false);
      update();
    }
  }

  void onSearchRentList() {
    getDriverRent();
  }

  // For Alert
  DriverRentAltModel? driverRentAlert;
  bool isLoadingDriverRent = false;

  getDriverRentDetails(id) async {
    isLoadingDriverRent = true;
    update();
    var response = await Api().get(
      "driver_rent/driverid?driver_id=$id",sendCompanyId: true,
    );

    if (response.statusCode == 200) {
      driverRentAlert =
          DriverRentAltModel.fromJson(response.data);
      isLoadingDriverRent = false;
      update();
    }
  }

  // Delete
  driverRentDelete(int? id) async {
    var response = await Api().delete("driver_rent/delete/$id");
    if (response.statusCode == 200) {
      BotToast.showText(text:"DRIVER RENT DELETED SUCCESSFULLY!");
      print("DriverRent deleted successfully!");
    }
  }
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Driver Rent List functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Update Driver Rent List functionality

  String rentTransactionDateController = "2000-01-01";
  String updateRentFilterFromDate = "";
  String updateRentFilterToDate = "";

  Rxn<UpdateDriverRent> updateDriverRent = Rxn<UpdateDriverRent>();
  int? selectedUpdateRentId;

  RxString searchUpdateRentRef = ''.obs;
  RxString searchUpdateRentDateTime = ''.obs;
  RxString searchUpdateRentPickup = ''.obs;
  RxString searchUpdateRentDropOff = ''.obs;
  RxString searchUpdateRentVehicle = ''.obs;
  RxString searchUpdateRentAccount = ''.obs;
  RxString searchUpdateRentJourType = ''.obs;
  RxString searchUpdateRentPaymentType = ''.obs;
  RxString searchUpdateRentFare = ''.obs;
  RxString searchUpdateRentPc = ''.obs;
  RxString searchUpdateRentWc = ''.obs;
  RxString searchUpdateRentEdc = ''.obs;
  RxString searchUpdateRentCc = ''.obs;
  RxString searchUpdateRentTotal = ''.obs;

  DriverRentByIdModel? updateDriverRentByIdModel;
  bool isLoadingRentUpdate = false;

  getDriverRentData({selectedId, bool showLoading = true}) async {

    if (selectedId != null) {
      selectedUpdateRentId = selectedId;
    }

    final rentId =
        selectedId ?? selectedUpdateRentId ?? updateDriverRentByIdModel?.driverRent?.id;
    if (rentId == null) return;

    if (showLoading) {
      isLoadingRentUpdate = true;
      update();
    }

    var response = await Api().get("driver_rent/getbyid/$rentId",
        queryParameters: {
          "ref_number": searchUpdateRentRef.value.toLowerCase(),
          "datetime": searchUpdateRentDateTime.value.toLowerCase(),
          "pickup": searchUpdateRentPickup.value.toLowerCase(),
          "dropoff": searchUpdateRentDropOff.value.toLowerCase(),
          "vehicle": searchUpdateRentVehicle.value.toLowerCase(),
          "account": searchUpdateRentAccount.value.toLowerCase(),
          "journey_type": searchUpdateRentJourType.value.toLowerCase(),
          "payment_type": searchUpdateRentPaymentType.value.toLowerCase(),
          "fare": searchUpdateRentFare.value.toLowerCase(),
          "parking_charges": searchUpdateRentPc.value.toLowerCase(),
          "waiting_charges": searchUpdateRentWc.value.toLowerCase(),
          "extra_drop_charges": searchUpdateRentEdc.value.toLowerCase(),
          "congestion_charges": searchUpdateRentCc.value.toLowerCase(),
          "total_charges": searchUpdateRentTotal.value.toLowerCase(),
        });

    if (response.statusCode == 200) {
      updateDriverRentByIdModel = DriverRentByIdModel.fromJson(response.data);
      updateDriverRent.value = updateDriverRentByIdModel?.driverRent;

      _ApiVariables(updateDriverRentByIdModel?.driverRent);
    }
    isLoadingRentUpdate = false;
    update();
  }

  void onSearchUpdateRent() {
    getDriverRentData(showLoading: false);
  }

// Helper Function
  void _ApiVariables(dynamic data) {
    if (data == null) return;

    double parse(String? val) => double.tryParse(val ?? "0") ?? 0.0;

    updateCashTotal  = parse(data.cashJobsTotal);
    updateGrandTotal  = parse(data.jobsTotal);
    updateOwed  = parse(data.owed);
    oBalance = parse(data.oldBalance);
    updateNewBalance  = parse(data.currentBalance);
    updateAccountTotal  = parse(data.accountJobsTotal);
    // rTotal = parse(data.driver?.driverCommission);
    updateRentDriverSelectionController.text = "${data.driver?.username ?? ''} ${data.driver?.name ?? ''}";
    updateRentWeekController.text = (data.driver?.driverCommission ?? "0").toString();
    updatePdaRentWeekController.text = (data.driver?.pdaRent ?? "0").toString();
    String formatDate(dynamic date) => date?.toString().split(' ')[0] ?? "2000-01-01";
    updateRentFilterFromDate = formatDate(data.fromDate);
    updateRentFilterToDate = formatDate(data.toDate);
    rentTransactionDateController = formatDate(data.transactionDate);
    updateTotals();
  }

  // UpdateScreenSave
  bool saveUpdatedRentLoad = false;

  saveUpdatedRent(int selectedId) async {
    print("DEBUG: Driver Controller Text: '${rentDriverSelectionController.text}'");
    print("DEBUG: Model Status: ${updateDriverRentByIdModel == null ? 'NULL' : 'Data Present'}");
    print("DEBUG: Selected ID: $selectedId");
    try {
      saveUpdatedRentLoad = true;
      update();

      String drId = updateDriverRentByIdModel?.driverRent?.driverId?.toString() ?? "";
      String todayDate = DateTime.now().toIso8601String().split("T").first;

      final updateItems = updateDriverRentByIdModel
          ?.driverRent?.driverRentLineitems
          ?.where((e) => e.booking?.commission == true)
          .toList();

      var formData = {
        "transaction_date": rentTransactionDateController,
        "driver_id": drId,
        "jobs_total": updateGrandTotal.toStringAsFixed(2),
        "rent_total": rTotal.toStringAsFixed(2),
        "cash_jobs_total": updateCashTotal.toStringAsFixed(2),
        "account_jobs_total": updateAccountTotal.toStringAsFixed(2),
        "owed": updateOwed.toStringAsFixed(2),
        "old_balance": oBalance.toStringAsFixed(2),
        "current_balance": updateNewBalance.toStringAsFixed(2),
        "from_date": updateRentFilterFromDate,
        "to_date": updateRentFilterToDate,
        "last_modified": todayDate,
        "driver_rent_lineitems":
        updateItems?.map((e) => {"booking_id": e.bookingId}).toList() ?? [],
      };
      print(formData);

      var response = await Api()
          .post(formData, "driver_rent/update/$selectedId", auth: true);

      if (response.statusCode == 200) {
        BotToast.showText(text: "DRIVER RENT UPDATED SUCCESSFULLY");
        clearUpdateRentData();
      }
    } catch (err) {
      print("Error: $err");
      BotToast.showText(text: "Update Failed!");
    }
    saveUpdatedRentLoad = false;
    update();
  }

  void clearUpdateRentData() {
    updateRentDriverSelectionController.clear();
    updateRentWeekController.clear();
    updatePdaRentWeekController.clear();
    rentTransactionDateController = DateTime.now().toIso8601String().split("T").first;
    updateRentFilterFromDate = "";
    updateRentFilterToDate = "";
    updateDriverRentByIdModel = null;
    updateCashTotal = 0.0;
    updateGrandTotal = 0.0;
    updateOwed = 0.0;
    updateAccountTotal = 0.0;
    updateParkingCongestion = 0.0;
    rTotal = 0.0;
    update();
  }

  /// Download pdf
  Future<void> exportPdf({int? selectedId}) async {
    if (selectedId != null) {
      await getDriverRentData(selectedId: selectedId);
    }
    final mainData = updateDriverRentByIdModel?.driverRent;
    if (mainData == null) {
      BotToast.showText(text: "NO RENT DATA FOUND TO EXPORT.");
      return;
    }
    if (subsDiaryModel == null) {
      await getSubsidiary();
    }

    final subId = mainData.driver?.subsidiaryId;
    Subsidiaries? matchedSubsidiary;
    if (subId != null && subsDiaryModel?.subsidiaries != null) {
      matchedSubsidiary =
          subsDiaryModel!.subsidiaries!.firstWhereOrNull((s) => s.id == subId);
    }
    final subsidiaryData = matchedSubsidiary ??
        selectedSubsidiary ??
        (subsDiaryModel?.subsidiaries?.isNotEmpty ?? false
            ? subsDiaryModel!.subsidiaries!.first
            : null);

    final String finalHtml = _buildDriverRentHtml(
      mainData: mainData,
      subsidiaryData: subsidiaryData,
      isLive: selectedId == null,
    );
    _downloadHtmlFile(
      finalHtml,
      "Driver_Rent_Report.html",
    );
  }

  void _downloadHtmlFile(String htmlContent, String filename) {
    try {
      final bytes = utf8.encode(htmlContent);
      final blob = html.Blob([bytes], 'text/html');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute("download", filename)
        ..click();
      html.Url.revokeObjectUrl(url);
    } catch (e) {
      print("Download Error: $e");
    }
  }

  ///Download Excel
  Future<void> exportExcel() async {
    var excel = Excel.createExcel();
    String sheetName = "Driver Rent";
    Sheet sheetObject = excel[sheetName];
    excel.delete('Sheet1');

    //  Headers
    List<String> headers = [
      'REF #',
      'DATETIME',
      'PICKUP',
      'DROPOFF',
      'VEH',
      'ACC',
      'J/T',
      'P/T',
      'FARE',
      'PC',
      'WC',
      'EDC',
      'CC',
      'TOTAL'
    ];
    sheetObject.appendRow(headers.map((e) => TextCellValue(e)).toList());

    // 3. Data Rows
    final items = updateDriverRentByIdModel
        ?.driverRent?.driverRentLineitems ??
        [];
    for (var item in items) {
      final b = item.booking;
      if (b == null) continue;

      sheetObject.appendRow([
        TextCellValue(b.referenceNumber ?? ""),
        TextCellValue("${b.pickupDate ?? ""} ${b.pickupTime ?? ""}"),
        TextCellValue((b.pickup ?? "").toUpperCase()),
        TextCellValue((b.dropoff ?? "").toUpperCase()),
        TextCellValue((b.vehicleType?.name ?? "").toUpperCase()),
        TextCellValue((b.account?.name ?? "").toUpperCase()),
        TextCellValue((b.journeyType?.journeyType ?? "").toUpperCase()),
        TextCellValue((b.paymentType?.name ?? "").toUpperCase()),
        DoubleCellValue(double.tryParse(b.fares?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.parkingCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.waitingCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.extraDropCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.congestionCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(b.congestionCharges?.toString() ?? '0') ?? 0.0),
        DoubleCellValue(double.tryParse(calculateBookingTotalCharges(b).toString()) ?? 0.0),
        // DoubleCellValue(double.tryParse(b.totalCharges?.toString() ?? '0') ?? 0.0),
      ]);
    }

    try {
      var fileBytes = excel.encode();
      if (fileBytes != null) {
        final content = base64Encode(fileBytes);
        final anchor = html.AnchorElement(
            href: "data:application/octet-stream;charset=utf-16le;base64,$content")
          ..setAttribute("download", "Driver_Rent_Report.xlsx")
          ..click();
      }
    } catch (e) {
      print("Excel Error: $e");
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo Email functionality

  bool isLoadingEmail = false;

  String _formatHtmlDate(dynamic d) {
    if (d == null) return "";
    return d.toString().split('T').first.split(' ').first;
  }

  String _formatHtmlTime(String? t) {
    if (t == null || t.isEmpty) return "";
    final parts = t.split('.')[0].split(':');
    return parts.length >= 2 ? "${parts[0]}:${parts[1]}" : t.split('.')[0];
  }

  String _buildDriverCommissionHtml({
    required UpdateDriverCommission mainData,
    Subsidiaries? subsidiaryData,
    bool isLive = false,
  }) {
    final items = mainData.driverCommissionLineitems ?? [];
    final commPct = double.tryParse(mainData.driver?.driverCommission?.toString() ?? '0') ?? 0.0;
    double pVal(dynamic v) => double.tryParse(v?.toString() ?? '0') ?? 0.0;

    String tableRows = "";
    double cashTotal = 0.0;
    double accountWComm = 0.0;
    double accountWOComm = 0.0;
    double parkingCongestion = 0.0;
    double commissionTotal = 0.0;

    for (var item in items) {
      final b = item.booking;
      if (b == null) continue;

      double fare = pVal(b.fares);
      double pc = pVal(b.parkingCharges);
      double wc = pVal(b.waitingCharges);
      double edc = pVal(b.extraDropCharges);
      double cc = pVal(b.congestionCharges);
      double wComm = fare + wc + edc;
      bool hasComm = b.commission ?? true;
      double comm = hasComm ? (commPct / 100) * wComm : 0.0;
      double total = fare + pc + wc + edc + cc;

      String pType = (b.paymentType?.name ?? "").trim().toLowerCase();
      if (pType == "cash" && hasComm) cashTotal += wComm;
      if (pType == "account") {
        if (hasComm) {
          accountWComm += fare;
        } else {
          accountWOComm += wComm;
        }
        parkingCongestion += pc + cc;
      }
      if (hasComm) commissionTotal += comm;

      String cleanDate = _formatHtmlDate(b.pickupDate);
      String cleanTime = _formatHtmlTime(b.pickupTime);

      tableRows += """
      <tr>
        <td>${b.referenceNumber ?? ""}</td>
        <td>$cleanDate<br>$cleanTime</td>
        <td>${(b.pickup ?? "").toUpperCase()}</td>
        <td>${(b.dropoff ?? "").toUpperCase()}</td>
        <td>${(b.vehicleType?.name ?? "").toUpperCase()}</td>
        <td>${(b.account?.name ?? "").toUpperCase()}</td>
        <td>${(b.journeyType?.journeyType ?? "").toUpperCase()}</td>
        <td>${(b.paymentType?.name ?? "").toUpperCase()}</td>
        <td>£${fare.toStringAsFixed(2)}</td>
        <td>£${pc.toStringAsFixed(2)}</td>
        <td>£${wc.toStringAsFixed(2)}</td>
        <td>£${edc.toStringAsFixed(2)}</td>
        <td>£${cc.toStringAsFixed(2)}</td>
        <td>£${wComm.toStringAsFixed(2)}</td>
        <td>£${comm.toStringAsFixed(2)}</td>
        <td>£${total.toStringAsFixed(2)}</td>
      </tr>
      """;
    }

    double grandTotal = isLive ? updateGrandTotalVar : (items.isEmpty ? pVal(mainData.jobsTotal) : cashTotal + accountWComm);
    double finalCash = isLive ? updateCashTotalValue : (items.isEmpty ? pVal(mainData.cashJobsTotal) : cashTotal);
    double finalAccWComm = isLive ? updateAccountFareTotalVar : (items.isEmpty ? pVal(mainData.accountJobsTotal) : accountWComm);
    double finalAccWOComm = isLive ? updateAccountWOCmmVar : accountWOComm;
    double finalPC = isLive ? updateParkingCongestionVar : parkingCongestion;
    double finalComm = isLive ? updateTotalCommissionVar : (items.isEmpty ? pVal(mainData.commissionTotal) : commissionTotal);
    double finalOwed = isLive ? updateOwedVar : (items.isEmpty ? pVal(mainData.owed) : (commissionTotal - accountWComm - parkingCongestion));

    String fromDate = isLive && updateFilterFromDate.isNotEmpty ? updateFilterFromDate : _formatHtmlDate(mainData.fromDate);
    String toDate = isLive && updateFilterToDate.isNotEmpty ? updateFilterToDate : _formatHtmlDate(mainData.toDate);
    String txDate = isLive && updateTransactionDateController.isNotEmpty ? updateTransactionDateController : _formatHtmlDate(mainData.transactionDate);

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
p b { text-transform: uppercase; }
</style>
</head>
<body>

<h2>DRIVER COMMISSION</h2>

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
            <b>DRIVER:</b> (${mainData.driver?.username ?? ""})<br>
            <b>NAME:</b> ${(mainData.driver?.name ?? "").toUpperCase()}<br>
            <b>COMMISSION:</b> ${mainData.driver?.driverCommission ?? ""}%<br>
            <b>DATE:</b> $txDate
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>

<p><b>PERIOD:</b> ($fromDate TO $toDate)</p>

<table>
<thead>
<tr>
  <th>REF#</th>
  <th>D/T</th>
  <th>PICKUP</th>
  <th>DROPOFF</th>
  <th>VEH</th>
  <th>ACC</th>
  <th>J/T</th>
  <th>P/T</th>
  <th>FARE</th>
  <th>PC</th>
  <th>WC</th>
  <th>EDC</th>
  <th>CC</th>
  <th>W/COMM</th>
  <th>COMM</th>
  <th>TOTAL</th>
</tr>
</thead>
<tbody>
$tableRows
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">CASH TOTAL</td><td>£${finalCash.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">TOTAL</td><td>£${grandTotal.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">ACCOUNT W/COMM TOTAL</td><td>£${finalAccWComm.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">ACCOUNT WO/COMM TOTAL</td><td>£${finalAccWOComm.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">PARKING/CONGESTION TOTAL</td><td>£${finalPC.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">COMMISSION TOTAL</td><td>£${finalComm.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="15" class="right" style="text-align: right;">OWED</td><td>£${finalOwed.toStringAsFixed(2)}</td></tr>
</tbody>
</table>

</body>
</html>
""";
  }

  String _buildDriverRentHtml({
    required dynamic mainData,
    Subsidiaries? subsidiaryData,
    bool isLive = false,
  }) {
    final List items = mainData.driverRentLineitems ?? [];
    double pVal(dynamic v) => double.tryParse(v?.toString() ?? '0') ?? 0.0;

    String tableRows = "";
    double cashTotal = 0.0;
    double accountTotal = 0.0;
    double parkingCongestion = 0.0;

    for (var item in items) {
      final b = item.booking;
      if (b == null) continue;

      double fare = pVal(b.fares);
      double pc = pVal(b.parkingCharges);
      double wc = pVal(b.waitingCharges);
      double edc = pVal(b.extraDropCharges);
      double cc = pVal(b.congestionCharges);
      double total = fare + pc + wc + edc + cc;
      double net = total - (pc + cc);

      String pType = (b.paymentType?.name ?? "").trim().toLowerCase();
      if (pType == "cash") cashTotal += net;
      if (pType == "account") accountTotal += net;
      parkingCongestion += (pc + cc);

      String cleanDate = _formatHtmlDate(b.pickupDate);
      String cleanTime = _formatHtmlTime(b.pickupTime);

      tableRows += """
      <tr>
        <td>${b.referenceNumber ?? ""}</td>
        <td>$cleanDate<br>$cleanTime</td>
        <td>${(b.pickup ?? "").toUpperCase()}</td>
        <td>${(b.dropoff ?? "").toUpperCase()}</td>
        <td>${(b.vehicleType?.name ?? "").toUpperCase()}</td>
        <td>${(b.account?.name ?? "").toUpperCase()}</td>
        <td>${(b.journeyType?.journeyType ?? "").toUpperCase()}</td>
        <td>${(b.paymentType?.name ?? "").toUpperCase()}</td>
        <td>£${fare.toStringAsFixed(2)}</td>
        <td>£${pc.toStringAsFixed(2)}</td>
        <td>£${wc.toStringAsFixed(2)}</td>
        <td>£${edc.toStringAsFixed(2)}</td>
        <td>£${cc.toStringAsFixed(2)}</td>
        <td>£${total.toStringAsFixed(2)}</td>
      </tr>
      """;
    }

    double rentTotalVal = isLive
        ? rTotal
        : (mainData.rentTotal != null && mainData.rentTotal.toString().isNotEmpty
            ? pVal(mainData.rentTotal)
            : pVal(mainData.driver?.driverCommission));
    double finalCash = isLive ? updateCashTotal : (items.isEmpty ? pVal(mainData.cashJobsTotal) : cashTotal);
    double finalAcc = isLive ? updateAccountTotal : (items.isEmpty ? pVal(mainData.accountJobsTotal) : accountTotal);
    double grandTotal = isLive ? updateGrandTotal : (items.isEmpty ? pVal(mainData.jobsTotal) : (cashTotal + accountTotal));
    double finalPC = isLive ? updateParkingCongestion : parkingCongestion;
    double finalOwed = isLive ? updateOwed : (items.isEmpty ? pVal(mainData.owed) : (grandTotal - rentTotalVal));

    String fromDate = isLive && updateRentFilterFromDate.isNotEmpty ? updateRentFilterFromDate : _formatHtmlDate(mainData.fromDate);
    String toDate = isLive && updateRentFilterToDate.isNotEmpty ? updateRentFilterToDate : _formatHtmlDate(mainData.toDate);
    String txDate = isLive && rentTransactionDateController.isNotEmpty ? _formatHtmlDate(rentTransactionDateController) : _formatHtmlDate(mainData.transactionDate);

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
p b { text-transform: uppercase; }
</style>
</head>
<body>

<h2>DRIVER RENT</h2>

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
            <b>DRIVER:</b> (${mainData.driver?.username ?? ""})<br>
            <b>NAME:</b> ${(mainData.driver?.name ?? "").toUpperCase()}<br>
            <b>RENT:</b> £${rentTotalVal.toStringAsFixed(2)}<br>
            <b>DATE:</b> $txDate
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>

<p><b>PERIOD:</b> ($fromDate TO $toDate)</p>

<table>
<thead>
<tr>
  <th>REF#</th>
  <th>D/T</th>
  <th>PICKUP</th>
  <th>DROPOFF</th>
  <th>VEH</th>
  <th>ACC</th>
  <th>J/T</th>
  <th>P/T</th>
  <th>FARE</th>
  <th>PC</th>
  <th>WC</th>
  <th>EDC</th>
  <th>CC</th>
  <th>TOTAL</th>
</tr>
</thead>
<tbody>
$tableRows
<tr style="font-weight:bold;"><td colspan="13" class="right" style="text-align: right;">CASH TOTAL</td><td>£${finalCash.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="13" class="right" style="text-align: right;">TOTAL</td><td>£${grandTotal.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="13" class="right" style="text-align: right;">ACCOUNT TOTAL</td><td>£${finalAcc.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="13" class="right" style="text-align: right;">PARKING/CONGESTION TOTAL</td><td>£${finalPC.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="13" class="right" style="text-align: right;">RENT TOTAL</td><td>£${rentTotalVal.toStringAsFixed(2)}</td></tr>
<tr style="font-weight:bold;"><td colspan="13" class="right" style="text-align: right;">OWED</td><td>£${finalOwed.toStringAsFixed(2)}</td></tr>
</tbody>
</table>

</body>
</html>
""";
  }

  Future<String> getDriverEmailById({
    required int id,
    required bool isCommission,
  }) async {
    final res = await Api().get(
      isCommission ? "driver_commission/getbyid/$id" : "driver_rent/getbyid/$id",
    );
    if (res == null || res.statusCode != 200) return "";
    if (isCommission) {
      final parsed = UpdateDriverCommissionByIdModel.fromJson(res.data);
      updateDriverCommissionByIdModel = parsed;
      return parsed.driverCommission?.driver?.email?.trim() ?? "";
    } else {
      final parsed = DriverRentByIdModel.fromJson(res.data);
      updateDriverRentByIdModel = parsed;
      return parsed.driverRent?.driver?.email?.trim() ?? "";
    }
  }

  Future<bool> sendDriverEmail({
    required String recipientEmail,
    required bool isCommission,
    int? id,
    dynamic directData,
    String? customSubject,
    Subsidiaries? overrideSubsidiary,
    bool showToast = true,
  }) async {
    final cleanEmail = recipientEmail.trim();
    if (cleanEmail.isEmpty) {
      if (showToast) BotToast.showText(text: "PLEASE ENTER RECIPIENT EMAIL");
      return false;
    }

    isLoadingEmail = true;
    update();

    try {
      dynamic mainData = directData;
      if (mainData == null) {
      if (isCommission) {
        if (id != null) {
            var res = await Api().get("driver_commission/getbyid/$id");
            mainData = (res != null && res.statusCode == 200)
                ? UpdateDriverCommissionByIdModel.fromJson(res.data).driverCommission
                : updateDriverCommissionByIdModel?.driverCommission;
            for (final line in (mainData?.driverCommissionLineitems ?? [])) {
              line.booking?.commission = true;
            }
        } else {
          mainData = updateDriverCommissionByIdModel?.driverCommission;
        }
      } else {
        if (id != null) {
          var res = await Api().get("driver_rent/getbyid/$id");
          mainData = (res != null && res.statusCode == 200)
              ? DriverRentByIdModel.fromJson(res.data).driverRent
              : updateDriverRentByIdModel?.driverRent;
        } else {
          mainData = updateDriverRentByIdModel?.driverRent;
        }
      }
      }

      if (mainData == null) {
        if (showToast) BotToast.showText(text: "NO DATA FOUND TO SEND");
        return false;
      }

      if (subsDiaryModel == null && (subsDiaryModel?.subsidiaries?.isEmpty ?? true)) {
        await getSubsidiary();
      }
      final subId = mainData.driver?.subsidiaryId;
      Subsidiaries? matchedSub;
      if (subId != null && subsDiaryModel?.subsidiaries != null) {
        matchedSub = subsDiaryModel!.subsidiaries!.firstWhereOrNull((s) => s.id == subId);
      }
      final subsidiaryData = overrideSubsidiary ??
          matchedSub ??
          selectedSubsidiary ??
          ((subsDiaryModel?.subsidiaries?.isNotEmpty ?? false)
              ? subsDiaryModel!.subsidiaries!.first
              : null);

      final isLive = id == null && directData == null;
      final String htmlContent = isCommission
          ? _buildDriverCommissionHtml(
              mainData: mainData as UpdateDriverCommission,
              subsidiaryData: subsidiaryData,
              isLive: isLive,
            )
          : _buildDriverRentHtml(
              mainData: mainData,
              subsidiaryData: subsidiaryData,
              isLive: isLive,
            );

      final subject = (customSubject != null && customSubject.trim().isNotEmpty)
          ? customSubject.trim()
          : "${isCommission ? 'DRIVER COMMISSION' : 'DRIVER RENT'} #${(mainData.transactionNumber ?? '').toString().toUpperCase()}";


      final formData = {
        "subsidiary_id": subsidiaryData?.id,
        "to": cleanEmail,
        "subject": subject,
        "html": htmlContent,
      };

      print("emails/send payload -> subsidiary_id: ${subsidiaryData?.id}, to: $cleanEmail, "
          "subject: $subject, htmlLen: ${htmlContent.length}");

      var response = await Api().post(
        formData,
        "emails/send",
        sendCompanyId: true,
        auth: true,
      );

      print("emails/send response -> statusCode: ${response?.statusCode}, data: ${response?.data}");

      final resMap = response?.data is Map ? response!.data as Map : null;
      final bool apiRejected = resMap != null &&
          (resMap["status"] == false ||
              resMap["status"]?.toString() == "false" ||
              resMap["success"] == false ||
              resMap["success"]?.toString() == "false");

      if (response != null && response.statusCode == 200 && !apiRejected) {
        if (showToast) {
          BotToast.showText(
              text: "EMAIL SENT SUCCESSFULLY!");
        }
        return true;
      } else {
        print(
            "Send Driver Email Failed -> status: ${response?.statusCode}, data: ${response?.data}, payload_to: $cleanEmail, sub: ${subsidiaryData?.id}");
        if (showToast || apiRejected) {
          BotToast.showText(
              text: resMap?["message"]?.toString() ?? "FAILED TO SEND EMAIL");
        }
        return false;
      }
    } catch (e) {
      print("Send Driver Email Error: $e");
      if (showToast) BotToast.showText(text: "SOMETHING WENT WRONG WHILE SENDING EMAIL");
      return false;
    } finally {
      isLoadingEmail = false;
      update();
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo BULK DRIVER COMMISSION functionality
  /// TextEditingControllers
  final emailSubjectController = TextEditingController();

  SubsDiaryModel? subsDiaryModel;
  Subsidiaries? selectedSubsidiary;
  bool isSubsidiary = false;

  getSubsidiary() async {
    isSubsidiary = true;
    update();

    var response = await Api().get('subsidiaries/get', sendCompanyId: true);
    if (response.statusCode == 200) {
      subsDiaryModel = SubsDiaryModel.fromJson(response.data);
      isSubsidiary = false;
      update();
    }
  }

  ///Get Bulk Commission

  String bulkFromDate = "";
  String bulkToDate = "";

  RxBool selectBulkDrivers = false.obs;

  final fromBulkCommissionController = TextEditingController();
  bool isBulkCommission = false;
  bool isSendingBulkCommissionEmail = false;
  bool isBulkCommissionEmailSent = false;
  GetBulkCommissionModel? getBulkCommissionModel;

  getBulkCommission() async {
    isBulkCommission = true;
    isBulkCommissionEmailSent = false;
    selectedDriverIds.clear();
    selectBulkDrivers.value = false;
    update();

    try {
    var response = await Api().get("driver_commission/bulk-preview", sendCompanyId: true,
      queryParameters: {
        "subsidiary_id": selectedSubsidiary?.id,
        "from_date": bulkFromDate,
        "to_date": bulkToDate
      }
    );

    if (response.statusCode == 200) {
      getBulkCommissionModel = GetBulkCommissionModel.fromJson(response.data);
      isBulkCommission = false;
    }
    } finally {
      isBulkCommission = false;
      update();
    }
  }

  void clearBulkCommission() {
    bulkFromDate = "";
    bulkToDate = "";
    selectedSubsidiary = null;
    getBulkCommissionModel = null;
    selectBulkDrivers.value = false;
    selectedDriverIds.clear();
    isBulkCommissionEmailSent = false;
    isSendingBulkCommissionEmail = false;
    emailSubjectController.clear();
    update();
  }

  ///POST Bulk Commission

  bool isLoadBulkCommission = false;
  generateBulkCommission() async {
    isLoadBulkCommission = true;
    update();

    List itemsList = [];

    if (getBulkCommissionModel?.data != null) {
      for (var item in getBulkCommissionModel!.data!) {
        itemsList.add({
          "driver_id": item.driverId,
          "jobs_total": item.jobsTotal,
          "commission_total": item.commissionTotal,
          "cash_jobs_total": item.cashJobsTotal,
          "account_jobs_total": item.accountJobsTotal,
          "owed": item.owed,
          "old_balance": item.oldBalance,
          "current_balance": item.currentBalance,
          "driver_commission_lineitems": item.driverCommissionLineitems?.map((line) => {
            "booking_id": line.bookingId,
          }).toList() ?? [],
        });
      }
    }

    var formData = {
      "from_date": bulkFromDate,
      "to_date": bulkToDate,
      "transaction_date": DateTime.now().toIso8601String().split("T").first,
      "items": jsonEncode(itemsList),
    };

    print("Bulk Payload: $formData");

    var response = await Api().post(
        formData,
        "driver_commission/bulk-create", sendCompanyId: true, auth: true);

    if (response.statusCode == 200) {
      BotToast.showText(text: "COMMISSION GENERATED SUCCESSFULLY");
      clearBulkCommission();

      isLoadBulkCommission = false;
      update();
    }
  }

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo BULK DRIVER COMMISSION functionality
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo BULK DRIVER RENT functionality


  final bulkRentEmailController = TextEditingController();

  ///Get Bulk Commission

  String bulkRentFromDate = "";
  String bulkRentToDate = "";

  RxBool selectBulkRentDrivers = false.obs;
  List<String> selectedDriverIds = [];
  List<String> selectedRentDriverIds = [];

  void toggleDriverSelection(String id) {
    selectedDriverIds.contains(id) ? selectedDriverIds.remove(id) : selectedDriverIds.add(id);
    final total = getBulkCommissionModel?.data?.length ?? 0;
    selectBulkDrivers.value = total > 0 && selectedDriverIds.length == total;
    update();
  }
  void toggleRentDriverSelection(String id) {
    selectedRentDriverIds.contains(id) ? selectedRentDriverIds.remove(id) : selectedRentDriverIds.add(id);
    final total = getBulkRentModel?.data?.length ?? 0;
    selectBulkRentDrivers.value = total > 0 && selectedRentDriverIds.length == total;
    update();
  }

  void toggleSelectAllDrivers(bool? val) {
    selectBulkRentDrivers.value = val ?? false;
    selectedRentDriverIds = selectBulkRentDrivers.value
        ? getBulkRentModel?.data?.map((e) => e.driverId.toString()).toList() ?? []
        : [];
    update();
  }

  void toggleSelectAllComDrivers(bool? val) {
    selectBulkDrivers.value = val ?? false;
    selectedDriverIds = selectBulkDrivers.value
        ? getBulkCommissionModel?.data?.map((e) => e.driverId.toString()).toList() ?? []
        : [];
    update();
  }

  bool isBulkRent = false;
  bool isSendingBulkRentEmail = false;
  bool isBulkRentEmailSent = false;
  GetBulkRentModel? getBulkRentModel;

  getBulkRent() async {
    isBulkRent = true;
    isBulkRentEmailSent = false;
    selectedRentDriverIds.clear();
    selectBulkRentDrivers.value = false;
    update();

    try {
    var response = await Api().get("driver_rent/bulk-preview", sendCompanyId: true,
        queryParameters: {
          "subsidiary_id": selectedSubsidiary?.id,
          "from_date": bulkRentFromDate,
          "to_date": bulkRentToDate
        }
    );

    if (response.statusCode == 200) {
      getBulkRentModel = GetBulkRentModel.fromJson(response.data);
    }
    } finally {
      isBulkRent = false;
      update();
    }
  }

  void clearBulkRent() {
    bulkRentFromDate = "";
    bulkRentToDate = "";
    selectedSubsidiary = null;
    getBulkRentModel = null;
    selectBulkRentDrivers.value = false;
    selectedRentDriverIds.clear();
    isBulkRentEmailSent = false;
    isSendingBulkRentEmail = false;
    bulkRentEmailController.clear();
    update();
  }

  ///POST Bulk Rent

  bool isLoadBulkRent = false;
  generateBulkRent() async {
    isLoadBulkRent = true;
    update();

    List itemsList = [];

    if (getBulkRentModel?.data != null) {
      for (var item in getBulkRentModel!.data!) {
        itemsList.add({
          "driver_id": item.driverId,
          "jobs_total": item.jobsTotal,
          "rent_total": item.rentTotal,
          "cash_jobs_total": item.cashJobsTotal,
          "account_jobs_total": item.accountJobsTotal,
          "owed": item.owed,
          "old_balance": item.oldBalance,
          "current_balance": item.currentBalance,
          "driver_rent_lineitems": item.driverRentLineitems?.map((line) => {
            "booking_id": line.bookingId,
          }).toList() ?? [],
        });
      }
    }

    var formData = {
      "from_date": bulkRentFromDate,
      "to_date": bulkRentToDate,
      "transaction_date": DateTime.now().toIso8601String().split("T").first,
      "items": jsonEncode(itemsList),
    };

    print("Bulk Payload: $formData");

    var response = await Api().post(
        formData,
        "driver_rent/bulk-create", sendCompanyId: true, auth: true);

    if (response.statusCode == 200) {
      BotToast.showText(text: "BULK DRIVER RENT GENERATED SUCCESSFULLY");
      clearBulkRent();

      isLoadBulkRent = false;
      update();
    }
  }


  Future<void> sendBulkDriverEmails({required bool isCommission}) async {
    if ((isCommission && (isSendingBulkCommissionEmail || isBulkCommissionEmailSent)) ||
        (!isCommission && (isSendingBulkRentEmail || isBulkRentEmailSent))) return;

    final List<dynamic>? allItems = isCommission ? getBulkCommissionModel?.data : getBulkRentModel?.data;
    final selectedIdsList = isCommission ? selectedDriverIds : selectedRentDriverIds;
    final targetItems = (allItems ?? []).where((e) => selectedIdsList.contains(e.driverId?.toString() ?? "")).toList();
    if (targetItems.isEmpty) {
      BotToast.showText(text: allItems == null || allItems.isEmpty ? "NO DATA FOUND TO SEND" : "PLEASE SELECT AT LEAST ONE DRIVER");
      return;
    }

    final rawSubject = (isCommission ? emailSubjectController.text : bulkRentEmailController.text).trim();
    final subject = rawSubject.isNotEmpty ? rawSubject : (isCommission ? "DRIVER COMMISSION" : "DRIVER RENT");

    if (isCommission) {
      isSendingBulkCommissionEmail = true;
    } else {
      isSendingBulkRentEmail = true;
    }
    update();

    int sent = 0, failed = 0, noEmail = 0;
    String lastSentEmail = "";
    try {
      for (final item in targetItems) {
        final built = await fetchBulkDriverViewModel(
          item: item,
          isCommission: isCommission,
          fromDate: isCommission ? bulkFromDate : bulkRentFromDate,
          toDate: isCommission ? bulkToDate : bulkRentToDate,
          defaultSubsidiaryId: selectedSubsidiary?.id,
        );
        final mainData = isCommission ? built.driverCommission : built.driverRent;
        final email = mainData?.driver?.email?.trim() ?? "";
        print("Bulk Email -> driverId: ${mainData?.driverId}, email: '$email', subject: '$subject'");
        if (email.isEmpty) {
          noEmail++;
          continue;
        }
        final ok = await sendDriverEmail(
          recipientEmail: email,
          isCommission: isCommission,
          directData: mainData,
          customSubject: subject,
          overrideSubsidiary: selectedSubsidiary,
          showToast: false,
        );
        if (ok) {
          sent++;
          lastSentEmail = email;
        } else {
          failed++;
        }
      }

      if (sent > 0) {
        if (isCommission) {
          isBulkCommissionEmailSent = true;
        } else {
          isBulkRentEmailSent = true;
        }
      }
      BotToast.showText(
        text: sent > 0 && failed == 0 && noEmail == 0
            ? "EMAIL SENT SUCCESSFULLY"
            : (sent > 0 ? "SENT: $sent, FAILED: $failed, NO EMAIL: $noEmail" : (noEmail > 0 ? "NO EMAIL FOUND FOR SELECTED DRIVER(S)" : "FAILED TO SEND EMAIL")),
      );
    } catch (e) {
      print("Bulk Send Email Error: $e");
      BotToast.showText(text: "ERROR SENDING BULK EMAIL: $e");
    } finally {
      if (isCommission) {
        isSendingBulkCommissionEmail = false;
      } else {
        isSendingBulkRentEmail = false;
      }
      update();
    }
  }
  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo BULK DRIVER RENT functionality

  ///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER COMMISSION PAY functionality

  /// RxBool variable
  // final creditValue = ValueNotifier<bool>(false);
  // final debitValue = ValueNotifier<bool>(false);

  /// TextEditingControllers
  final commissionDueController = TextEditingController();
  final amountController = TextEditingController();
  final currentBalanceController = TextEditingController();
  final descriptionController = TextEditingController();


  /// create ledger
  int? selectedDriverId;
  String? selectedType;
  bool isLoadingLedger = false;

  createDriverLedger({String? invoiceType}) async {
    if (selectedDriverId == null) {
      BotToast.showText(text: "PLEASE SELECT A DRIVER FIRST");
      return;
    }

    if (selectedType == null) {
      BotToast.showText(text: "PLEASE SELECT CREDIT OR DEBIT");
      return;
    }

    if (amountController.text.isEmpty) {
      BotToast.showText(text: "PLEASE ENTER AN AMOUNT");
      return;
    }

    double currentBalance = double.tryParse(currentBalanceController.text) ?? 0.0;
    double enteredAmount = double.tryParse(amountController.text) ?? 0.0;
    double updatedBalance = currentBalance;

    if (selectedType == "CREDIT") {
      updatedBalance = currentBalance + enteredAmount;
    } else if (selectedType == "DEBIT") {
      updatedBalance = currentBalance - enteredAmount;
    }

    isLoadingLedger = true;
    update();

    var formData = {
      "driver_id": selectedDriverId,
      "date": DateTime.now().toIso8601String().split(".").first,
      "amount": enteredAmount,
      "current_balance": updatedBalance,
      "type": selectedType,
      "invoice_type": invoiceType,
      "description": descriptionController.text.trim().toUpperCase(),
    };

    var response = await Api().post(formData, "driver-pay/create-ledger", sendCompanyId: true, auth: true);
    if (response.statusCode == 200) {
      BotToast.showText(text: "LEDGER SAVED SUCCESSFULLY");

      currentBalanceController.text = updatedBalance.toStringAsFixed(2);
      getAllDriverPay(invoiceType: invoiceType);
      clearLedgerOnSave();
    }
    isLoadingLedger = false;
    update();
  }

  void clearLedgerOnSave() {
    amountController.clear();
    descriptionController.clear();
  }
  void clearLedgerForm() {
    driverSelectionController.clear();
    commissionDueController.clear();
    amountController.clear();
    currentBalanceController.clear();
    descriptionController.clear();
    selectedDriverId = null;
    selectedType = null;
    getAllDriverPayModel = null;
    update();
  }

  /// Get Driver Ledger

  GetAllDriverPayModel? getAllDriverPayModel;
  bool isLoadingDriverPay = false;
  getAllDriverPay({String? invoiceType}) async {
    isLoadingDriverPay = true;
    update();

    var response = await Api().get("driver-pay/get-all-ledgers",
        queryParameters: {
          "invoice_type": invoiceType,
          "driver_id": selectedDriverId,
        }
    );
    if (response.statusCode == 200) {
      getAllDriverPayModel = GetAllDriverPayModel.fromJson(response.data);
      isLoadingDriverPay = false;
      update();
    }
  }

  /// Delete Drivers Ledger
  deleteDriverLedger(int? id) async {
    var response = await Api().delete("driver-pay/delete-ledger/$id");
    if (response.statusCode == 200) {
      getAllDriverPay();
      BotToast.showText(text:"LEDGER DELETED SUCCESSFULLY!");
    }
  }

///>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>> todo DRIVER COMMISSION PAY functionality

}

// class DriverBindings implements Bindings {
//   @override
//   void dependencies() {
//     Get.lazyPut<DriverController>(() => DriverController());
//   }
// }
