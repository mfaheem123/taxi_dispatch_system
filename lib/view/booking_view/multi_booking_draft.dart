import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../dashboard_view/Controller/dashboard_controller.dart';

/// What the operator has entered on MULTI BOOKING | UPDATE
/// (edit_multi_booking.dart) for one multi booking.
///
/// Kept outside the screen so that leaving it and coming back shows the same
/// data. Separate from the dashboard form, which has its own controller.
/// Emptied by a successful save, and deleted on logout by [clearAll].
class MultiBookingDraft {
  MultiBookingDraft._() : formTag = DashboardController.newEditFormTag(null) {
    // Permanent: otherwise GetX deletes it along with the current route.
    form = Get.put(DashboardController(formTag: formTag),
        tag: formTag, permanent: true);
  }

  static final Map<String, MultiBookingDraft> _drafts = {};

  /// The draft of [multiBookingId], created on the first visit.
  static MultiBookingDraft of(String? multiBookingId) =>
      _drafts.putIfAbsent(multiBookingId ?? '', MultiBookingDraft._);

  /// Deletes every draft. Only call it once the signed-in screens are gone:
  /// their fields use these controllers until then.
  static void clearAll() {
    for (final draft in _drafts.values) {
      Get.delete<DashboardController>(tag: draft.formTag, force: true);
      draft.timeController.dispose();
      draft.leadController.dispose();
    }
    _drafts.clear();
  }

  /// Tag [form] is registered under.
  final String formTag;
  late final DashboardController form;

  final TextEditingController timeController = TextEditingController();
  final TextEditingController leadController = TextEditingController();

  /// Ids of the ticked bookings. Ids, not row numbers: the table is reloaded
  /// on every visit and its rows can move.
  final Set<String> tickedIds = {};
}
