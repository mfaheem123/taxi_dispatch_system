import 'dart:convert';
import 'package:get/get.dart';
import '../../../Model/live_calls_model.dart';
import '../../../component/networks/api.dart';

class LiveCallsController extends GetxController {
  var isLoading = false.obs;
  var liveCalls = <LiveCallItem>[].obs;

  Future<void> fetchLiveCalls(String extensionNumber) async {
    isLoading.value = true;
    try {
      final response = await Api().get(
        "calls/live",
        sendCompanyId: true,
        queryParameters: {
          "extension": extensionNumber,
        },
      );
      if (response.statusCode == 200) {
        final data = response.data;
        LiveCallsResponseModel model;
        if (data is String) {
          model = liveCallsResponseModelFromJson(data);
        } else if (data is Map<String, dynamic>) {
          model = LiveCallsResponseModel.fromJson(data);
        } else {
          model = LiveCallsResponseModel.fromJson(jsonDecode(jsonEncode(data)));
        }
        liveCalls.value = model.liveCalls ?? [];
      }
    } catch (e) {
      print("Error fetching live calls: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
