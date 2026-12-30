import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dashboard_new1/component/color.dart';
import 'package:dashboard_new1/component/customButton.dart';
import 'package:dashboard_new1/component/textStyle.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:nested_menu_bar/nested_menu_bar.dart';
import '../../alert/cancel_booking_alert.dart';
import '../../alert/complete_alert.dart';
import '../../alert/customer_call_alert.dart';
import '../../alert/delete_permission_alert.dart';
import '../../alert/dispatch_booking.dart';
import '../../alert/edit_booking_fare.dart';
import '../../alert/fob_alert.dart';
import '../../alert/future_booking_alert.dart';
import '../../component/networks/api.dart';
import '../../component/pagination.dart';
import '../../component/text_field.dart';
import '../../routes/app_pages.dart';
import '../../utils/open_edit_booking_tab.dart';
import '../../utils/open_new_window.dart';
import 'Controller/dashboard_controller.dart';
import 'dashboard/F3_alert.dart';

class BookingTable extends StatefulWidget {
  @override
  State<BookingTable> createState() => _BookingTableState();
}

class _BookingTableState extends State<BookingTable> {

  late final DashboardController controller;

  int selectedRowIndex = 0; // currently selected row
  int totalRows = 10; // total rows (dynamic list ke hisaab se change hoga)

  /// Set to true whenever the user navigates to a new page; cleared once
  /// the first row's checkbox has received keyboard focus.
  bool _pendingFocusFirstRow = false;

  // skipTraversal: this node only exists to catch arrow keys for row navigation
  // and it covers the whole table, so landing on it via Tab highlights nothing
  // and reads as "Tab did nothing". It stays focusable, so autofocus and the
  // arrow-key handler are unaffected, and the first Tab press now steps from
  // here onto the first tab-strip button instead of onto an invisible node.
  final FocusNode _tableFocusNode = FocusNode(skipTraversal: true);

  /// FocusNode for the first tab button in the tab strip.
  /// When the user Tabs into the table, this receives focus so the user can
  /// select a tab before tabbing into the search fields and rows.
  final FocusNode _firstTabFocusNode = FocusNode();

  /// One FocusNode per table row — keeps keyboard focus in sync with selectedRowIndex.
  List<FocusNode> _rowFocusNodes = [];

  List permissions = [];

  // ────────── Excel-style resizable columns
  /// One width per table column (checkbox, TYPE, REF #, ... Action). Built on
  /// first layout from the screen width, then only changed by dragging a
  /// header's right edge.
  List<double>? _colWidths;

  /// True once the starting widths have been stretched to the available width.
  double? _fittedWidth;

  /// Once the user drags a column edge, stop re-fitting automatically.
  bool _userResized = false;

  /// One-off: scales the starting widths so the columns fill the whole width
  /// instead of leaving a gap on the right. After this, only dragging changes
  /// the widths.
  void _fitColumnsTo(double available) {
    final w = _colWidths;
    if (w == null || !available.isFinite || available <= 0) return;
    if (_userResized || _fittedWidth == available) return;
    _fittedWidth = available;
    // Checkbox and TYPE are narrow; every other column shares the rest equally.
    const checkboxW = 48.0;
    const typeW = 56.0;
    final each = ((available - checkboxW - typeW) / (w.length - 2))
        .clamp(70.0, _kMaxColWidth);
    w[0] = checkboxW;
    w[1] = typeW;
    for (var i = 2; i < w.length; i++) {
      w[i] = each;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }
  /// Hot reload keeps State, so without this the widths computed by an earlier
  /// version of the code would stick around.
  @override
  void reassemble() {
    super.reassemble();
    _colWidths = null;
    _fittedWidth = null;
    _userResized = false;
  }

  static const double _kMinColWidth = 48;
  static const double _kMaxColWidth = 700;
  static const double _kCellPad = 6;

  void _initColWidths(double screenWidth) {
    if (_colWidths != null) return;
    final b = (screenWidth / 20.5).clamp(90.0, 200.0);
    _colWidths = [
      48, // checkbox
      56, // TYPE
      b, // REF #
      b, // DATETIME
      b, // CUS
      b, // PICKUP
      b, // DROPOFF
      b, // ACC
      b, // DRV
      b, // VEH
      b, // NOTE
      b, // FARE
      b, // STATUS
      b, // J/T
      b, // P/T
      b, // Action
    ];
  }

  void _resizeColumn(int i, double dx) {
    final w = _colWidths;
    if (w == null || i >= w.length) return;
    _userResized = true;
    setState(() => w[i] = (w[i] + dx).clamp(_kMinColWidth, _kMaxColWidth));
  }

  /// Wraps each header label in a fixed-width box with a drag handle on its
  /// right edge — the same grip an Excel column border has.
  List<DataColumn> _resizableColumns(List<DataColumn> cols) {
    final w = _colWidths!;
    return List.generate(cols.length, (i) {
      final l = cols[i].label;
      var inner = l is Expanded ? l.child : l;
      // A Column hands its children loose widths, so the search box would keep
      // its old fixed width; stretch makes it follow the column.
      if (inner is Column) {
        inner = Column(
          mainAxisAlignment: inner.mainAxisAlignment,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: inner.children,
        );
      }
      return DataColumn(
        label: SizedBox(
          width: w[i],
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _kCellPad),
                child: SizedBox(width: w[i] - _kCellPad * 2, child: inner),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeColumn,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) => _resizeColumn(i, d.delta.dx),
                    child: Container(
                      width: 8,
                      alignment: Alignment.centerRight,
                      child: Container(width: 2, color: Colors.grey.shade500),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Header cells (title + search box), built separately so the header can
  /// stay pinned while the body scrolls.
  List<DataColumn> _headerColumns(double widthss) {
    return [
      buildHeaderWithSearch(widget: SizedBox(
        width: 20,
        child: Builder(builder: (_) {
          final rows = controller.dashboardTableModelData?.data ?? [];
          final selected = controller.selectedDeletesItems ?? [];
          final count =
              rows.where((r) => selected.contains(r)).length;
          final all = rows.isNotEmpty && count == rows.length;
          return Checkbox(
            tristate: true,
            value: all ? true : (count == 0 ? false : null),
            onChanged: rows.isEmpty
                ? null
                : (_) {
              setState(() {
                controller.selectedDeletesItems ??= [];
                final sel = controller.selectedDeletesItems!;
                if (all) {
                  sel.removeWhere(rows.contains);
                } else {
                  for (final r in rows) {
                    if (!sel.contains(r)) sel.add(r);
                  }
                }
              });
            },
          );
        }),
      )),
      buildHeaderWithSearch(title: "TYPE"),
      buildHeaderWithSearch(
          widhtss: widthss/20.5,
          title: "REF #", onChanged: (v){
        controller.referenceNumber.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(
          widhtss: widthss/20.5,
          title: "DATETIME", onChanged: (v){
        controller.pickupDate.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(
          widhtss: widthss/20.5,
          title: "CUS", onChanged: (v){
        controller.name.text = v;
        controller.getDashboardTableData(tableId: controller.selectedTabId);
      }),
      buildHeaderWithSearch(
          widhtss: widthss/20.5,
          title: "PICKUP", onChanged: (v){
        controller.pickup.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(
          widhtss: widthss/20.5,
          title: "DROPOFF", onChanged: (v){
        controller.dropOff.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/20.5,title: "ACC", onChanged: (v){
        controller.accountName.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/20.5,title: "DRV", onChanged: (v){
        controller.driverName.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/20.5,title: "VEH", onChanged: (v){
        controller.vehicleTypeName.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/20.5,title: "NOTE", onChanged: (v){
        controller.notes.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/20.5,title: "FARE", onChanged: (v){
        controller.fares.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/17.5,title: "STATUS", onChanged: (v){
        controller.bookingStatus.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/15.5,title: "J/T", onChanged: (v){
        controller.journeyType.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/15.5,title: "P/T", onChanged: (v){
        controller.paymentType.text = v;
        controller.onTableChangeHandler(tableId: controller.selectedTabId.toString(),);
      }),
      buildHeaderWithSearch(widhtss: widthss/30.5,title: "Action"),
    ];
  }

  /// Width-only columns for the scrolling body table (its own heading is
  /// collapsed to zero height; the pinned header table shows the real one).
  List<DataColumn> _blankColumns() => List.generate(
      _colWidths!.length,
          (i) => DataColumn(label: SizedBox(width: _colWidths![i])));

  /// Pinned header + scrolling body, both inside ONE horizontal scroller so
  /// they move sideways together; only the body scrolls vertically.
  /// Header + body ab ek hi column mein hain. Body ka koi apna vertical scroller
  /// nahi hai, isliye poora page (BookingTable wala SingleChildScrollView) scroll hota hai.
  Widget _stickyHeaderTable(double widthss, {required DataTable bodyTable}) {
    return LayoutBuilder(builder: (context, box) {
      _fitColumnsTo(box.maxWidth);
      final total = _colWidths!.fold<double>(0, (a, b) => a + b);
      return _stickyHeaderBody(widthss, bodyTable, total);
    });
  }
  final GlobalKey _tableTopKey = GlobalKey();
  Widget _stickyHeaderBody(double widthss, DataTable bodyTable, double total) {

    return SingleChildScrollView(
      // Columns can be dragged wider than the screen.
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: total,
        child: Column(
          children: [
            KeyedSubtree(
              key: _tableTopKey,
              child: DataTable(
                horizontalMargin: 0,
                columnSpacing: 0,
                headingRowColor: MaterialStateProperty.all(Colors.grey[200]),
                headingTextStyle:
                const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                dataRowMinHeight: 0,
                dataRowMaxHeight: 0,
                border: TableBorder(
                  verticalInside: BorderSide(width: 0.5, color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
                columns: _resizableColumns(_headerColumns(widthss)),
                rows: const [],
              ),
            ),
            // Yahan koi SizedBox(height) ya vertical scroller nahi hai.
            bodyTable,
          ],
        ),
      ),
    );
  }

  /// Forces every cell of a row to its column's width, so the whole column
  /// follows the header while it is being dragged.
  List<DataCell> _sizedCells(List<DataCell> cells) {
    final w = _colWidths!;
    return List.generate(cells.length, (i) {
      final loose = i <= 1; // checkbox + TYPE icon stay centred, not stretched
      Widget child = cells[i].child;
      if (loose) child = Center(child: child);
      // Action: shrink the icon row to the column so every icon stays visible.
      if (i == cells.length - 1) {
        child = FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: child);
      }
      return DataCell(SizedBox(
        width: w[i],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _kCellPad),
          child: ClipRect(child: child),
        ),
      ));
    });
  }

  /// Ensures _rowFocusNodes always matches the current data length.
  void _syncRowFocusNodes(int length) {
    if (_rowFocusNodes.length == length) return;
    // Dispose extras
    for (int i = length; i < _rowFocusNodes.length; i++) {
      _rowFocusNodes[i].dispose();
    }
    _rowFocusNodes = List.generate(length, (i) {
      return i < _rowFocusNodes.length ? _rowFocusNodes[i] : FocusNode();
    });
  }

  @override
  void initState() {
    // Ensure controller is available even if widget is built before route bindings complete.
    controller = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : Get.put(DashboardController());
    permissions = Api().sp.read('all_permissions') ?? [];
    // Let the driver panel Tab into this table (after the last map button).
    controller.focusFirstTableRow = _focusFirstRow;
    setState(() {});
    super.initState();
  }

  /// Moves keyboard focus to the first tab button.
  /// Registered on the controller so the driver panel can hand focus off
  /// when the user Tabs past the last map button. The user can then
  /// Tab through the tabs, search fields, and finally into the rows.
  /// Returns false if there is nothing to focus.
  bool _focusFirstRow() {
    _firstTabFocusNode.requestFocus();
    return true;
  }

  @override
  void dispose() {
    // Only clear the hook if it still points at this instance.
    if (controller.focusFirstTableRow == _focusFirstRow) {
      controller.focusFirstTableRow = null;
    }
    _tableFocusNode.dispose();
    _firstTabFocusNode.dispose();
    for (final fn in _rowFocusNodes) fn.dispose();
    super.dispose();
  }

  /// Scrolls the row at [index] into view after an arrow-key move.
  ///
  /// Row focus is moved with a direct `requestFocus()`, and that — unlike Tab
  /// traversal, where FocusTraversalPolicy calls ensureVisible for you — never
  /// scrolls anything. So on a 50-row page the highlight kept walking past the
  /// bottom of the viewport with nothing on screen following it.
  ///
  /// [Scrollable.ensureVisible] walks up EVERY enclosing scroll view, so it
  /// moves both this table's own scroller and the shell page scroller in
  /// main_appbar.dart that ultimately holds it (inside the shell this table's
  /// scroller gets unbounded height and cannot scroll on its own).
  ///
  /// keepVisibleAtStart / keepVisibleAtEnd, chosen by direction, scroll by the
  /// minimum needed and refuse to move backwards — so a row already on screen
  /// stays put instead of the list jumping to re-centre it on every press.
  void _ensureRowVisible(int index, {required bool movingDown}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || index < 0 || index >= _rowFocusNodes.length) return;

      // First row par upar jaate waqt header bhi dikhna chahiye,
      // isliye header ko target karein.
      final BuildContext? targetCtx =
      (index == 0 && !movingDown)
          ? _tableTopKey.currentContext
          : _rowFocusNodes[index].context;

      if (targetCtx == null || !targetCtx.mounted) return;

      Scrollable.ensureVisible(
        targetCtx,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        alignmentPolicy: movingDown
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  KeyEventResult _handleArrowKeys(FocusNode node, KeyEvent event) {
    // Only react on key-down / repeat, not key-up.
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final data = controller.dashboardTableModelData?.data;
    if (data == null || data.isEmpty) return KeyEventResult.ignored;
    final lastIndex = data.length - 1;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (selectedRowIndex >= lastIndex) {
        final scrollable = Scrollable.maybeOf(context);
        if (scrollable != null) {
          final position = scrollable.position;
          if (position.pixels < position.maxScrollExtent) {
            position.animateTo(
              (position.pixels + 200).clamp(position.minScrollExtent, position.maxScrollExtent),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
            return KeyEventResult.handled;
          }
        }
      }

      final next = selectedRowIndex < 0 ? 0 : (selectedRowIndex + 1).clamp(0, lastIndex);
      setState(() => selectedRowIndex = next);
      // Move actual keyboard focus to the new row's checkbox
      if (next < _rowFocusNodes.length) _rowFocusNodes[next].requestFocus();
      _ensureRowVisible(next, movingDown: true);
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (selectedRowIndex <= 0) {
        final scrollable = Scrollable.maybeOf(context);
        if (scrollable != null) {
          final position = scrollable.position;
          if (position.pixels > position.minScrollExtent) {
            position.animateTo(
              (position.pixels - 200).clamp(position.minScrollExtent, position.maxScrollExtent),
              duration: const Duration(milliseconds: 50),
              curve: Curves.easeOut,
            );
            return KeyEventResult.handled;
          }
        }
      }

      final prev = selectedRowIndex <= 0 ? 0 : (selectedRowIndex - 1).clamp(0, lastIndex);
      setState(() => selectedRowIndex = prev);
      // Move actual keyboard focus to the new row's checkbox
      if (prev < _rowFocusNodes.length) _rowFocusNodes[prev].requestFocus();
      _ensureRowVisible(prev, movingDown: false);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    double widthss = MediaQuery.of(context).size.width;
    _initColWidths(widthss);
    // if(controller.allAddressesData.isNotEmpty){
    //   totalRows = 4;
    // }else{
    //   totalRows = 10;
    // }

    return Focus(
      focusNode: _tableFocusNode,
      autofocus: true,
      onKeyEvent: _handleArrowKeys,
      child: GetBuilder<DashboardController>(
          builder: (controller) {
            // Sync one FocusNode per row so arrow-key navigation keeps real focus in step.
            _syncRowFocusNodes(
                controller.dashboardTableModelData?.data?.length ?? 0);

            // After a page change, focus the first row's checkbox as soon as
            // the new page's widgets are laid out.
            if (_pendingFocusFirstRow && _rowFocusNodes.isNotEmpty) {
              _pendingFocusFirstRow = false;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_rowFocusNodes.isNotEmpty && mounted) {
                  _rowFocusNodes[0].requestFocus();
                  // A new page starts at its first row, so bring the top of the
                  // table back into view instead of leaving the reader wherever
                  // the previous page had been scrolled to.
                  _ensureRowVisible(0, movingDown: false);
                }
              });
            }
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: Get.width,
                    // Bounded height is required: a horizontal viewport constrains its
                    // children in the cross axis, so inside this Column (which offers
                    // unbounded height) an unwrapped horizontal scroller throws
                    // "Horizontal viewport was given unbounded height."
                    child: SizedBox(
                      height: 40,
                      // A Row in a horizontal SingleChildScrollView, not ListView.builder:
                      // the builder only creates the items currently in view, and focus
                      // traversal can only move to nodes that EXIST — so Tab used to run
                      // out at the last built tab. Building every tab up front makes Tab
                      // walk the whole strip, and traversal scrolls each one into view.
                      child: FocusTraversalGroup(
                        // Pins the step order to the list index rather than leaving it to
                        // a geometry tie-break, so Tab / Shift+Tab go strictly
                        // left-to-right through the tabs, one per press.
                        policy: OrderedTraversalPolicy(),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(), // smooth scrolling
                          child: Row(
                            children: List.generate(
                                controller.bookingTabsList!.length, (index) {
                              return FocusTraversalOrder(
                                order: NumericFocusOrder(index.toDouble()),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                  // ONE focus ring for BOTH kinds of tab in this strip, so
                                  // the indicator does not depend on CustomButton's internals.
                                  child: _FocusRing(
                                    child: (controller.bookingTabsList![index].dropDownList?.isEmpty ?? true)? CustomButton(
                                      focusNode: index == 0 ? _firstTabFocusNode : null,
                                      width: widthss/11.5,
                                      verticalPadding: 0,
                                      borderRadius: 4,
                                      // Transparent, not null: a non-null focusBorderColor is
                                      // what suppresses CustomButton's default zoom cue (which
                                      // this 40px strip crops). Transparent suppresses the zoom
                                      // without drawing a second ring inside the one above.
                                      focusBorderColor: Colors.transparent,
                                      style: mozillaTextRegularText(
                                        fontSize: widthss/135,
                                        color: controller.bookingTabsList![index].deletedClr!.value == true?DynamicColors.whiteClr: DynamicColors.textClr,
                                      ),
                                      btnText: controller.bookingTabsList![index].deletedClr!.value == true ?controller.bookingTabsList![index].bookingTabs:
                                      "${controller.bookingTabsList![index].bookingTabs}(${controller.bookingTabsList![index].bookingCount.toString()})",
                                      btnColor: controller.bookingTabsList![index].deletedClr!.value == true ? DynamicColors.redClr:
                                      controller.bookingTabsList![index].selectedClr!.value == true ? DynamicColors.primaryClr.withOpacity(0.4) : DynamicColors.secondaryClr,
                                      onTap: () {
                                        controller.dropDownShow.value = false;
                                        if(controller.bookingTabsList![index].deletedClr!.value == true){
                                          controller.deleteJobs();
                                        }else{
                                          controller.selectionIndex = index;
                                          controller.temSelectedTab = index;
                                          controller.getTableDataStatus(index: index);
                                        }
                                      },
                                    ):

                                    SizedBox(
                                      width: widthss/11.5,
                                      // The ring for this branch comes from the shared observer
                                      // above; this only supplies the tab's background.
                                      child: Container(
                                        color: DynamicColors.secondaryClr,
                                        child: Focus(
                                          focusNode: index == 0 ? _firstTabFocusNode : null,
                                          child: DropdownButton<String>(
                                            value: controller.bookingTabsList![index].selectedDropDownValue,
                                            icon: const Icon(Icons.arrow_drop_down),
                                            isExpanded: true,
                                            hint: Text("JOB DUE BY",
                                              style: mozillaTextRegularText(
                                                  fontSize: widthss/135,
                                                  color: DynamicColors.textClr
                                              ),
                                            ),
                                            underline: const SizedBox(),
                                            items: controller.bookingTabsList![index].dropDownList!.map((item) {
                                              return DropdownMenuItem<String>(
                                                value: item,
                                                child: Text(item,
                                                  style: mozillaTextRegularText(
                                                      fontSize: 13,
                                                      color: DynamicColors.textClr
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (value) {
                                              controller.dropDownShow.value = false;
                                              print(controller.bookingTabsList![index].id);
                                              print(index);
                                              controller.selectionIndex = index;
                                              controller.getTableDataStatus(index: index, value: value);
                                              // });
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // _buildTabs(),


                  const SizedBox(height: 10),


                  if(permissions.contains('read_booking'))
                  // controller.isTableLoading
                  //     ? Container(
                  //         height: 150,
                  //         alignment: Alignment.topCenter,
                  //         padding: const EdgeInsets.only(top: 20),
                  //         child: const CircularProgressIndicator(),
                  //       )
                  //     :
                    controller.dashboardTableModelData == null
                        ? SizedBox()
                        : _stickyHeaderTable(
                      widthss,
                      bodyTable: DataTable(
                        horizontalMargin: 0,
                        headingRowHeight: 0,
                        columnSpacing: 0,
                        dataRowMinHeight: 30,
                        dataRowMaxHeight: 35,

                        headingTextStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                        dataTextStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                        border: TableBorder(
                          horizontalInside: BorderSide(
                            width: 0.5,
                            color: Colors.grey.shade400,
                          ),
                          verticalInside: BorderSide(
                            width: 0.5,
                            color: Colors.grey.shade400, // 👈 vertical lines added
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        // Real header lives in the pinned table above; this one
                        // only carries the column widths.
                        columns: _blankColumns(),
                        rows: List.generate(
                          controller.dashboardTableModelData!.data!.length,
                              (index) {
                            final item = controller.dashboardTableModelData!.data![index];
                            bool isSelected = index == selectedRowIndex;
                            return DataRow(
                              key: ValueKey(item.id),
                              // index: index,
                              selected: isSelected,
                              color: MaterialStateProperty.resolveWith<Color?>(
                                    (states) {
                                  if (isSelected) {
                                    return Colors.blue.withOpacity(0.2);
                                  }
                                  return null;
                                },
                              ),

                              cells: _sizedCells([

                                DataCell(
                                  Builder(
                                    builder: (context) {
                                      return Focus(
                                        focusNode: _rowFocusNodes.length > index
                                            ? _rowFocusNodes[index]
                                            : null,
                                        onKeyEvent: (node, event) {
                                          if (event is KeyDownEvent &&
                                              (event.logicalKey == LogicalKeyboardKey.enter ||
                                                  event.logicalKey == LogicalKeyboardKey.space)) {
                                            final bool isCurrentlySelected =
                                                controller.selectedDeletesItems?.contains(item) ?? false;
                                            final value = !isCurrentlySelected;
                                            setState(() {
                                              controller.selectedDeletesItems ??= [];
                                              if (value) {
                                                controller.selectedDeletesItems!.add(item);
                                                selectedRowIndex = index;
                                              } else {
                                                controller.selectedDeletesItems!.remove(item);
                                                selectedRowIndex = -1;
                                              }
                                            });
                                            return KeyEventResult.handled;
                                          }
                                          return KeyEventResult.ignored;
                                        },
                                        child: Builder(
                                          builder: (context) {
                                            final hasFocus = Focus.of(context).hasFocus;
                                            return Container(
                                              decoration: hasFocus
                                                  ? BoxDecoration(
                                                border: Border.all(color: Colors.blue, width: 2),
                                                borderRadius: BorderRadius.circular(4),
                                              )
                                                  : null,
                                              child: Checkbox(
                                                focusNode: FocusNode(skipTraversal: true),
                                                value: controller.selectedDeletesItems?.contains(item) ?? false,
                                                onChanged: (bool? value) {
                                                  if (value == null) return;
                                                  setState(() {
                                                    controller.selectedDeletesItems ??= [];
                                                    if (value) {
                                                      controller.selectedDeletesItems!.add(item);
                                                      selectedRowIndex = index;
                                                    } else {
                                                      controller.selectedDeletesItems!.remove(item);
                                                      selectedRowIndex = -1;
                                                    }
                                                  });
                                                },
                                              ),
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                /// TYPE ❌
                                DataCell(
                                  Tooltip(
                                    message: "SOURCE: ${item.bookingSource?.toUpperCase() ?? "UNKNOWN"}",
                                    child: Icon(
                                      switch (item.bookingSource) {
                                        'web' => Icons.language,
                                        'app' => Icons.phone_android,
                                        'ivr' => Icons.phone_in_talk,
                                        'dashboard' => Icons.laptop_chromebook,
                                        _ => Icons.help_outline,
                                      },
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),

                                /// REF # ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    onRightClick: () {
                                      print("RIGHT CLICK REF #: ${item.referenceNumber}");
                                    },
                                    child: Tooltip(
                                      message: "REFERENCE: ${item.referenceNumber ?? "-"}",
                                      child: Center(
                                        child: Text((item.referenceNumber ?? "-").toUpperCase(),
                                          style: TextStyle(
                                            fontSize: widthss/140,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// DATETIME ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    onRightClick: () {
                                      print("RIGHT CLICK DATETIME: ${item.pickupDate}");
                                    },
                                    child: Builder(
                                      builder: (context) {
                                        bool isPastOrNear = false;

                                        // Check 1: Tab ID 1 honi chahiye
                                        if (controller.selectedTabId == 1 && item.pickupDate != null && item.pickupTime != null) {
                                          try {
                                            final timeParts = item.pickupTime!.split(':');
                                            int hour = int.parse(timeParts[0]);
                                            int minute = int.parse(timeParts[1].split(' ')[0]);

                                            final pickupDateTime = DateTime(
                                              item.pickupDate!.year,
                                              item.pickupDate!.month,
                                              item.pickupDate!.day,
                                              hour,
                                              minute,
                                            );

                                            final differenceInMinutes = pickupDateTime.difference(DateTime.now()).inMinutes;

                                            // Check 2: Time 15 min se kam ho ya guzar chuka ho
                                            if (differenceInMinutes <= 15) {
                                              isPastOrNear = true;
                                            }
                                          } catch (e) {
                                            print("Error parsing time: $e");
                                          }
                                        }

                                        String dtText = "${item.pickupDate != null ? DateFormat('dd-MM-yyyy').format(item.pickupDate!) : ''} ${item.pickupTime ?? ''}";
                                        return Tooltip(
                                          message: "DATETIME: $dtText",
                                          child: Container(
                                            width: widthss / 20.5,
                                            height: double.infinity,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              // Red tab 1 par aur condition true hone par hi hoga
                                              color: isPastOrNear
                                                  ? Colors.red.withOpacity(0.8)
                                                  : DynamicColors.secondaryClr.withOpacity(0.7),
                                            ),
                                            child: Center(
                                              child: Text(
                                                dtText,
                                                style: TextStyle(
                                                  fontSize: widthss / 140,
                                                  color: isPastOrNear ? Colors.white : Colors.black,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),

                                /// CUSTOMER ✅
                                DataCell(
                                  SizedBox(
                                    width: widthss/20.5,
                                    child: rightClickTextCell(
                                      item: item,
                                      tabIndex: controller.selectionIndex,
                                      onRightClick: () {
                                        print("RIGHT CLICK CUSTOMER: ${item.name}");
                                      },
                                      child: Tooltip(
                                        message: "CUSTOMER: ${item.name?.toUpperCase() ?? "-"}",
                                        child: Center(
                                          child: Text(item.name?.toUpperCase() ?? "-".toUpperCase(),
                                            style: TextStyle(
                                              fontSize: widthss/140,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// PICKUP ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    child: Tooltip(
                                      message: "PICKUP: ${item.pickupDoorNumber ?? ""} ${item.pickup ?? ""}".trim().toUpperCase(),
                                      child: Container(
                                        width: widthss/20.5,
                                        height: double.infinity,
                                        alignment: Alignment.center,
                                        // APPLY YOUR COLOR HERE
                                        decoration: BoxDecoration(
                                          color: item.airport?.pickup?.locationType?.backgroundColor == null
                                              ? Colors.transparent
                                              : Color(int.parse("0xFF${item.airport!.pickup!.locationType!.backgroundColor}")),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            SizedBox.shrink(),
                                            Text(
                                              item.pickup?.toUpperCase() ?? "-".toUpperCase(),
                                              maxLines: 1,overflow: TextOverflow.ellipsis,
                                              style: mozillaTextRegularText(
                                                fontSize: widthss / 140,
                                                color: item.airport?.pickup?.locationType?.foregroundColor == null
                                                    ? DynamicColors.black
                                                    : Color(int.parse("0xFF${item.airport!.pickup!.locationType!.foregroundColor}")),
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                // 1. Separate Box for Pickup Notes (pickup_notes / pickupDoorNumber)
                                                if (item.pickupDoorNumber != null && item.pickupDoorNumber!.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Tooltip(
                                                    message: "NOTES: ${item.pickupDoorNumber}".toUpperCase(),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black87,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    waitDuration: const Duration(milliseconds: 200),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.transparent,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: Colors.transparent, width: 0.8),
                                                      ),
                                                      child:  Icon(Icons.note_sharp, size: 20, color: DynamicColors.primaryClr),
                                                    ),
                                                  ),
                                                ],
                                                // 2. Separate Box for Arriving From / Flight
                                                if ((item.flightNumber != null && item.flightNumber!.isNotEmpty) || (item.arrivingFrom != null && item.arrivingFrom!.isNotEmpty)) ...[
                                                  const SizedBox(height: 2),
                                                  Tooltip(
                                                    message: "FLIGHT: ${item.flightNumber ?? ""}\nARRIVAL: ${item.arrivingFrom ?? ""}".trim().toUpperCase(),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black87,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    waitDuration: const Duration(milliseconds: 200),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: DynamicColors.primaryClr,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: Colors.blue.shade300, width: 0.8),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.flight, size: 15, color: Colors.white),
                                                          const SizedBox(width: 2),
                                                          Text(
                                                            ( item.flightNumber ?? "AIR").toUpperCase(),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              fontSize: widthss / 160,
                                                              fontWeight: FontWeight.bold,
                                                              color: Colors.white,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// DROPOFF ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    child: Tooltip(
                                      message: "DROPOFF ADDRESS: ${item.dropoffDoorNumber ?? ""} ${item.dropoff ?? ""}".trim().toUpperCase(),
                                      child: Container(
                                        width: widthss / 20.5,
                                        height: double.infinity,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Colors.transparent
                                              : ((item.dropoff ?? "").trim().toUpperCase() == "AS DIRECTED"
                                              ? Colors.black
                                              : (item.airport?.dropoff?.locationType?.backgroundColor == null
                                              ? Colors.transparent
                                              : Color(int.parse("0xFF${item.airport!.dropoff!.locationType!.backgroundColor}")))),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            // 1. Dropoff Text
                                            Text(
                                              (item.dropoff ?? "-").toUpperCase(),
                                              style: mozillaTextRegularText(
                                                fontSize: widthss / 140,
                                                color: (item.dropoff ?? "").trim().toUpperCase() == "AS DIRECTED"
                                                    ? Colors.white
                                                    : (item.airport?.dropoff?.locationType?.foregroundColor == null
                                                        ? DynamicColors.black
                                                        : Color(int.parse("0xFF${item.airport!.dropoff!.locationType!.foregroundColor}"))),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Row(
                                              children: [
                                                // 2. Separate Box for Dropoff Notes (dropoffDoorNumber)
                                                if (item.dropoffDoorNumber != null && item.dropoffDoorNumber!.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Tooltip(
                                                    message: "NOTES: ${item.dropoffDoorNumber}".toUpperCase(),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black87,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    waitDuration: const Duration(milliseconds: 200),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.transparent,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: Colors.transparent, width: 0.8),
                                                      ),
                                                      child: Icon(Icons.note_sharp, size: 20, color: DynamicColors.primaryClr),
                                                    ),
                                                  ),
                                                ],
                                                SizedBox(width: 2,),
                                                // 3. Separate Box for VIA Tag with Multi-Address Hover Tooltip
                                                if (item.viapoints != null && item.viapoints!.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Tooltip(
                                                    richMessage: WidgetSpan(
                                                      child: Container(
                                                        padding: const EdgeInsets.all(6),
                                                        constraints: const BoxConstraints(maxWidth: 250),
                                                        child: Column(
                                                          mainAxisSize: MainAxisSize.min,
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: item.viapoints!.asMap().entries.map((entry) {
                                                            int index = entry.key;
                                                            var via = entry.value;
                                                            return Padding(
                                                              padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                              child: Text(
                                                                "${index + 1}. ${via.viapoint ?? 'No address'}",
                                                                style: const TextStyle(
                                                                  color: Colors.white,
                                                                  fontSize: 11,
                                                                ),
                                                              ),
                                                            );
                                                          }).toList(),
                                                        ),
                                                      ),
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black87,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    waitDuration: const Duration(milliseconds: 200),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: DynamicColors.primaryClr,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: Colors.blue.shade300, width: 0.8),
                                                      ),
                                                      child: Text(
                                                        "VIA",
                                                        style: TextStyle(
                                                          fontSize: widthss / 160,
                                                          fontWeight: FontWeight.bold,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// ACCOUNT ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    onRightClick: () {
                                      print("RIGHT CLICK ACCOUNT: ${item.account?.name}");
                                    },
                                    child: Tooltip(
                                      message: "ACCOUNT: ${item.account?.name?.toUpperCase() ?? "-"}""\n""${ item.orderNumber ?.toUpperCase() ?? "".toUpperCase()}",
                                      child: Container(
                                          width: widthss/20.5,
                                          height: double.infinity,
                                          alignment: Alignment.center,

                                          // APPLY YOUR COLOR HERE
                                          decoration: BoxDecoration(
                                            color: item.account!.backgroundColor == null?Colors.transparent: Color(int.parse("0xFF${item.account!.backgroundColor}")),
                                            // Optional: borderRadius: BorderRadius.circular(2),
                                          ),
                                          child: Center(
                                            child: Text(
                                              "${item.account?.name?.toUpperCase() ?? "".toUpperCase()}""\n""${ item.orderNumber ?.toUpperCase() ?? "".toUpperCase()}",
                                              style: mozillaTextRegularText(
                                                fontSize: widthss/140,
                                                color: item.account!.foregroundColor == null?DynamicColors.black: Color(int.parse("0xFF${item.account!.foregroundColor}")),
                                              ),
                                            ),
                                          )),
                                    ),
                                  ),
                                ),

                                /// DRIVER ✅
                                DataCell(
                                  SizedBox(
                                    width: widthss/20.5,
                                    child: rightClickTextCell(
                                      item: item,
                                      tabIndex: controller.selectionIndex,
                                      onRightClick: () {
                                        print("RIGHT CLICK DRIVER: ${item.driver?.name}");
                                      },
                                      child: Tooltip(
                                        message: "DRIVER: ${item.driver?.name?.toUpperCase() ?? "-"}",
                                        child: Center(
                                          child: Text(item.driver?.name?.toUpperCase() ?? "",
                                            style: TextStyle(
                                              fontSize: widthss/140,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// VEHICLE ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    onRightClick: () {
                                      print("RIGHT CLICK VEHICLE: ${item.vehicleType?.name}");
                                    },
                                    child: Tooltip(
                                      message: "VEHICLE: ${item.vehicleType?.name?.toUpperCase() ?? "-"}",
                                      child: Container(
                                        width: widthss/20.5,
                                        height: double.infinity,
                                        alignment: Alignment.center,

                                        // APPLY YOUR COLOR HERE
                                        decoration: BoxDecoration(
                                          color: item.vehicleType?.backgroundColor == null?Colors.transparent: Color(int.parse("0xFF${item.vehicleType!.backgroundColor}")),
                                          // Optional: borderRadius: BorderRadius.circular(2),
                                        ),
                                        child: Center(
                                          child: Text(item.vehicleType?.name?.toUpperCase() ?? "-".toUpperCase(),
                                            style: mozillaTextRegularText(
                                              fontSize: widthss/140,
                                              color: item.vehicleType?.foregroundColor == null?DynamicColors.black: Color(int.parse("0xFF${item.vehicleType!.foregroundColor}")),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// NOTE ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    // onRightClick: () {
                                    //   print("RIGHT CLICK NOTE");
                                    // },
                                    child: SizedBox(
                                      width: widthss/20.5,
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Tooltip(
                                            message: item.notes!.isEmpty ? "" : item.notes![0].note?.toUpperCase() ?? "-",
                                            child: Center(
                                              child: Text(
                                                item.notes!.isEmpty ? "".toUpperCase() : item.notes![0].note?.toUpperCase() ?? "-",
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: widthss/140,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.start,
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (item.childSeat != null && item.childSeat!.isNotEmpty) ...[
                                                SizedBox(
                                                  height: 20,
                                                  width: 20,
                                                  child: PopupMenuButton<String>(
                                                    padding: EdgeInsets.zero,
                                                    constraints: const BoxConstraints(),
                                                    tooltip: "CHILD SEATS",
                                                    icon: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.transparent,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: Colors.transparent, width: 0.8),
                                                      ),
                                                      child:  Icon(Icons.child_friendly_sharp, size: 20, color: DynamicColors.primaryClr),
                                                    ),
                                                    itemBuilder: (context) => [
                                                      PopupMenuItem<String>(
                                                        enabled: false,
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Text("CHILD SEATS", style: mozillaTextRegularText(fontWeight: FontWeight.bold, fontSize: 12)),
                                                            const Divider(height: 8),
                                                            ...item.childSeat!.map((cs) => Padding(
                                                              padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                              child: Text(
                                                                "NO OF CHILD: ${cs.child ?? "-"}\nAGE: ${cs.age ?? "-"}".toUpperCase(),
                                                                style: mozillaTextRegularText(fontSize: 11),
                                                              ),
                                                            )),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                              ],
                                              // if (item.specialInstructions != null && item.specialInstructions!.trim().isNotEmpty) ...[
                                              //   SizedBox(
                                              //     height: 20,
                                              //     width: 20,
                                              //     child: PopupMenuButton<String>(
                                              //       padding: EdgeInsets.zero,
                                              //       constraints: const BoxConstraints(),
                                              //       tooltip: "SPECIAL INSTRUCTIONS",
                                              //       icon: Container(
                                              //         padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                              //         decoration: BoxDecoration(
                                              //           color: DynamicColors.primaryClr,
                                              //           borderRadius: BorderRadius.circular(4),
                                              //           border: Border.all(color: Colors.blue.shade300, width: 0.8),
                                              //         ),
                                              //         child: const Icon(Icons.info, size: 10, color: Colors.white),
                                              //       ),
                                              //       itemBuilder: (context) => [
                                              //         PopupMenuItem<String>(
                                              //           enabled: false,
                                              //           child: Column(
                                              //             crossAxisAlignment: CrossAxisAlignment.start,
                                              //             mainAxisSize: MainAxisSize.min,
                                              //             children: [
                                              //               const Text("SPECIAL INSTRUCTIONS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                              //               const Divider(height: 8),
                                              //               Padding(
                                              //                 padding: const EdgeInsets.symmetric(vertical: 2.0),
                                              //                 child: Text(
                                              //                   item.specialInstructions!.toUpperCase(),
                                              //                   style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              //                 ),
                                              //               ),
                                              //             ],
                                              //           ),
                                              //         ),
                                              //       ],
                                              //     ),
                                              //   ),
                                              //   const SizedBox(width: 4),
                                              // ],
                                              if (item.notes != null && item.notes!.isNotEmpty) ...[
                                                SizedBox(
                                                  height: 20,
                                                  width: 20,
                                                  child: PopupMenuButton<String>(
                                                    padding: EdgeInsets.zero,
                                                    constraints: const BoxConstraints(),
                                                    tooltip: "NOTES",
                                                    icon: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.transparent,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: Colors.transparent, width: 0.8),
                                                      ),
                                                      child:  Icon(Icons.note_sharp, size: 20, color: DynamicColors.primaryClr),
                                                    ),
                                                    itemBuilder: (context) => [
                                                      PopupMenuItem<String>(
                                                        enabled: false,
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Text("NOTES", style: mozillaTextRegularText(fontWeight: FontWeight.bold, fontSize: 12)),
                                                            const Divider(height: 8),
                                                            ...item.notes!.map((e) => Padding(
                                                              padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                              child: Column(
                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                children: [
                                                                  Text(
                                                                    (e.note ?? "").toUpperCase(),
                                                                    style: mozillaTextRegularText(fontSize: 11, fontWeight: FontWeight.w600),
                                                                  ),
                                                                  if ((e.createdBy != null && e.createdBy!.isNotEmpty) || (e.createdAt != null && e.createdAt!.isNotEmpty))
                                                                    Text(
                                                                      "${e.createdBy ?? ""} ${e.createdAt ?? ""}".trim().toUpperCase(),
                                                                      style: mozillaTextRegularText(fontSize: 10, color: Colors.grey),
                                                                    ),
                                                                ],
                                                              ),
                                                            )),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                              ],

                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                /// FARE ✅
                                DataCell(
                                  SizedBox(
                                    width: widthss/20.5,
                                    child: rightClickTextCell(
                                      item: item,
                                      tabIndex: controller.selectionIndex,
                                      child: Tooltip(
                                        message: "FARE: £ ${item.fares ?? "0.00"}",
                                        child: Center(
                                          child: Text("£ ${item.fares ?? "0.00"}",
                                            style: TextStyle(
                                              fontSize: widthss/140,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// STATUS ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    child: Tooltip(
                                      message: "STATUS: ${item.bookingStatus?.bookingStatus?.toUpperCase() ?? ""}",
                                      child: Container(
                                        width: widthss/20.5,
                                        height: double.infinity,
                                        alignment: Alignment.center,

                                        // APPLY YOUR COLOR HERE
                                        decoration: BoxDecoration(
                                          color: DynamicColors.statusColor,
                                          // Optional: borderRadius: BorderRadius.circular(2),
                                        ),
                                        child: Center(
                                          child: Text(
                                            "${item.bookingStatus?.bookingStatus}".toUpperCase(),
                                            style: TextStyle(color: DynamicColors.whiteClr,
                                              fontSize: widthss/140,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// J/T ✅
                                DataCell(
                                  SizedBox(
                                    width: widthss/20.5,
                                    child: rightClickTextCell(
                                      item: item,
                                      tabIndex: controller.selectionIndex,
                                      onRightClick: () {
                                        print("RIGHT CLICK JOURNEY TYPE");
                                      },
                                      child: Tooltip(
                                        message: "JOURNEY TYPE: ${item.journeyType?.journeyType?.toUpperCase() ?? "-"}",
                                        child: Center(
                                          child: Text(item.journeyType?.journeyType?.toUpperCase() ?? "-",
                                            style: TextStyle(
                                              fontSize: widthss/140,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                /// P/T ✅
                                DataCell(
                                  rightClickTextCell(
                                    item: item,
                                    tabIndex: controller.selectionIndex,
                                    onRightClick: () {

                                      print("RIGHT CLICK PAYMENT TYPE");
                                    },
                                    child: Tooltip(
                                      message: "PAYMENT TYPE: ${item.paymentType?.name?.toUpperCase() ?? "-"}",
                                      child: Container(
                                          width: widthss/19.5,
                                          height: double.infinity,
                                          alignment: Alignment.center,

                                          // APPLY YOUR COLOR HERE
                                          decoration: BoxDecoration(
                                            color: DynamicColors.primaryClr,
                                            // Optional: borderRadius: BorderRadius.circular(2),
                                          ),
                                          child: Center(
                                            child: Text(item.paymentType?.name?.toUpperCase() ?? "-",
                                              style: TextStyle(
                                                color: DynamicColors.whiteClr,
                                                fontSize: widthss/140,
                                              ),
                                            ),
                                          )),
                                    ),
                                  ),
                                ),

                                /// ACTIONS ❌
                                DataCell(
                                  Row(
crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      if (item.quotation == true || item.bookingStatusId == 16) ...[
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(Icons.check, color: Colors.green, size: 16),
                                          tooltip: "Confirm Booking",
                                          onPressed: () {
                                            showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const
                                                Text("Confirm Booking"),
                                                content: const
                                                Text("Are you sure you want to confirm the booking?"),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(context),
                                                    child: const
                                                    Text("Cancel"),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () {
                                                      Navigator.pop(context);
                                                      controller.confirmBooking(item.id);
                                                    },
                                                    child: const Text("OK"),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ] else ...[
                                        IconButton(

                                          padding: EdgeInsets.zero,
                                          constraints: const
                                          BoxConstraints(minWidth: 22, minHeight: 22),
                                          visualDensity:
                                          VisualDensity.compact,
                                          icon: const
                                          Icon(Icons.arrow_forward, color: Colors.green, size: 16),
                                          onPressed: () {
                                            showDialog(
                                              context: context,
                                              builder:
                                                  (context) => DispatchBooking(bookingItem: item),
                                            );
                                          },
                                        ),
                                        Text("|"),
                                        if(permissions.contains('update_booking')) IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                                          visualDensity: VisualDensity.compact,
                                          icon:  Icon(Icons.more_horiz, color: Colors.green, size: 16),
                                          // onPressed: (){
                                          //   controller.dashBoardDataBinding(id: item.id!);
                                          // },
                                          onPressed: () {
                                            setState(() => openEditBookingTab(item.id));
                                          },
                                        ),
                                      ],
                                      Text("|"),
                                      if(permissions.contains('delete_booking'))  IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                                        visualDensity: VisualDensity.compact,
                                        icon:  Icon(Icons.delete_forever, color: Colors.red, size: 16),
                                        onPressed: () {
                                          // showShortcutDialog(
                                          //   context,
                                          //   title: "Delete",
                                          //   contentWidget: const Text("Are you sure?"),
                                          // );
                                          showDialog(
                                            context: context,
                                            builder: (_) =>
                                                DeletePermissionAlert(
                                                  deleteFunctionName: (){
                                                    controller.deleteBooking(item.id);
                                                  },
                                                ),
                                          );
                                        },
                                      ),

                                      Text("|"),
                                      if (item.id != null) ...[
                                        SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: PopupMenuButton<String>(
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            tooltip: "INFORMATION",
                                            icon: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                                              child:  Icon(Icons.info_outline_rounded,  color: DynamicColors.greenClr, size: 15,),
                                            ),
                                            itemBuilder: (context) => [
                                              PopupMenuItem<String>(
                                                enabled: false,
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      padding: EdgeInsets.zero,
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            "${"REF#:"} ${item.referenceNumber ?? ""}".trim().toUpperCase(),
                                                            style: mozillaTextRegularText(
                                                              fontWeight: FontWeight.bold,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                          Spacer(),
                                                          IconButton(
                                                            onPressed: () {
                                                              Get.back();
                                                            },
                                                            icon: Icon(
                                                              Icons.close,
                                                              size: 15,
                                                              color: Colors.red,
                                                            ),
                                                            padding: EdgeInsets.zero,
                                                            constraints: BoxConstraints(
                                                              minWidth: 25,
                                                              minHeight: 25,
                                                            ),
                                                            visualDensity: VisualDensity.compact,
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const Divider(height: 8),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Divider(thickness: 1,),
                                                          if ((item.id != null && item.id!.isNotEmpty) )

                                                            Text(
                                                              "${"DATE/TIME:"} ${item.pickupDate ?? ""}".trim().toUpperCase(),
                                                              style: mozillaTextRegularText(fontWeight: FontWeight.normal, fontSize: 12),
                                                            ),
                                                          Divider(thickness: 1,),
                                                          Text(
                                                            "${"CUSTOMER:"} ${item.name ?? ""}".trim().toUpperCase(),
                                                            style: mozillaTextRegularText(fontWeight: FontWeight.normal, fontSize: 12),
                                                          ),
                                                          Divider(thickness: 1,),
                                                          Text(
                                                            "${"PICKUP:"} ${item.pickup ?? ""}".trim().toUpperCase(),
                                                            style: mozillaTextRegularText(fontWeight: FontWeight.normal, fontSize: 12),
                                                          ),    Divider(thickness: 1,),
                                                          Text(
                                                            "${"DROPOFF:"} ${item.dropoff ?? ""}".trim().toUpperCase(),
                                                            style: mozillaTextRegularText(fontWeight: FontWeight.normal, fontSize: 12),
                                                          ),
                                                          Divider(thickness: 1,),
                                                          Text(
                                                            "${"ACCOUNT:"} ${item.account?.name ?? ""}".trim().toUpperCase(),
                                                            style: mozillaTextRegularText(fontWeight: FontWeight.normal, fontSize: 12),
                                                          ),
                                                          Divider(thickness: 1,),
                                                          Text(
                                                            "${"INSTRUCTION:"} ${item.specialInstructions ?? ""}".trim().toUpperCase(),
                                                            style: mozillaTextRegularText(fontWeight: FontWeight.normal, fontSize: 12),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                      ],

                                    ],
                                  ),
                                ),
                              ]),
                            );
                          },
                        ),
                      ),
                    ),
                  PaginationWidget(
                      currentPage: controller.dashboardTableCurrentPage.value,
                      totalPages: controller.dashboardTableTotalPages.value,
                      onPageChange: (page) {
                        // Mark that we need to focus the first row once the
                        // new page data has loaded and the widget rebuilds.
                        _pendingFocusFirstRow = true;
                        selectedRowIndex = 0;
                        controller.dashboardTablePageChange(page);
                      }),
                ],
              ),
            );
          }
      ),
    );
  }






  // 1. Right Click Wrapper
  Widget rightClickTextCell({
    required Widget child,
    required dynamic item,
    required tabIndex,
    VoidCallback? onRightClick,

  }) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (event.kind == PointerDeviceKind.mouse &&
            event.buttons == kSecondaryMouseButton) {

          if (onRightClick != null) onRightClick();

          final overlayState = Overlay.maybeOf(context);
          final overlayObject = overlayState?.context.findRenderObject();
          if (overlayObject is! RenderBox) {
            return;
          }
          final RenderBox overlay = overlayObject;
          final RelativeRect position = RelativeRect.fromRect(
            Rect.fromPoints(event.position, event.position),
            Offset.zero & overlay.size,
          );

          showRowContextMenu(
              context: context,
              position: position,
              globalPosition: event.position,
              item: item,
              tabIndex: tabIndex
          );
        }
      },
      child: child,
    );
  }

  List<NestedMenuItem> _makeMenus(BuildContext context) {
    return [
      NestedMenuItem(title: "CUSTOMERS", children: [
        NestedMenuItem(
          title: "ADD CUSTOMER",
          onTap: () {

          },
        ),
      ]),
    ];
  }

// 1. Pehle context menu dikhane wala main function
  void showRowContextMenu({
    required BuildContext context,
    required RelativeRect position,
    required Offset globalPosition,
    required dynamic item,
    required tabIndex
  }) async {
    print("--- Context Menu Debug ---");
    print("TabIndex Value: $tabIndex");
    print("TabIndex Type: ${tabIndex.runtimeType}");
    print("--------------------------");
    print("DEBUG: tabIndex is $tabIndex and type is ${tabIndex.runtimeType}");


    _hideSubMenu();

    // Humne width fix rakhi hai taake submenu ki calculation asaan ho
    const double menuWidth = 200.0;

    await showMenu<String>(
      context: context,
      position: position,
      color: Colors.white,
      constraints: const BoxConstraints(minWidth: menuWidth, maxWidth: menuWidth),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      items: [
        if (tabIndex != 2 && tabIndex != 3 && tabIndex != 4)
          PopupMenuItem<String>(
            padding: EdgeInsets.zero,
            child: Builder(
                builder: (innerContext) {
                  return MouseRegion(
                    onEnter: (_) {
                      // Yahan hum innerContext use kar rahe hain jo menu item ki location dega
                      _showSubMenu(innerContext, [
                        if (tabIndex != 1) {'title': 'DISPATCH', 'icon': Icons.near_me},
                        if (tabIndex != 1) {'title': 'FOLLOW ON', 'icon': Icons.sync},
                        if (tabIndex != 1) {'title': 'SMS', 'icon': Icons.chat_bubble},
                        if(tabIndex == 1) {'title': 'FUTURE', 'icon': Icons.timelapse},
                      ], item);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: _buildMenuRow(Icons.local_shipping, "DISPATCH", true),
                    ),
                  );
                }
            ),
          ),
        PopupMenuItem<String>(
          padding: EdgeInsets.zero,
          child: Builder(
              builder: (innerContext) {
                return MouseRegion(
                  onEnter: (_){
                    _showSubMenu(innerContext, [
                      if (tabIndex == 4) {'title': 'ACCEPT', 'icon':Icons.thumb_up_alt_rounded},
                      if (tabIndex == 4) {'title': 'DECLINE', 'icon':Icons.thumb_down},
                      if(tabIndex != 3) {'title': 'COMPLETE', 'icon': Icons.task_alt},
                      {'title': 'COPY', 'icon': Icons.copy},
                      {'title': 'AUDIT REPORT', 'icon': Icons.description},
                      {'title': 'UPDATE', 'icon': Icons.update},
                      if (tabIndex != 2) {'title': 'CANCEL', 'icon': Icons.block},
                      if (tabIndex != 2) {'title': 'ALLOCATE', 'icon': Icons.manage_accounts},
                      if(tabIndex !=3) {'title': 'EDIT FARE', 'icon': Icons.edit_note},
                      if (tabIndex == 0 || tabIndex == 1 || tabIndex == 2) {'title': 'RECOVER', 'icon': Icons.settings_backup_restore},
                      {'title': 'CALL CUSTOMER', 'icon': Icons.phone},
                    ], item);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _buildMenuRow(
                        Icons.build_circle_outlined, "ACTIONS", true),
                  ),
                );
              }
          ),
        ),
        if (tabIndex != 4)
          PopupMenuItem<String>(
            padding: EdgeInsets.zero,
            child: Builder(
                builder: (innerContext) {
                  return MouseRegion(
                    onEnter: (_) {
                      _showSubMenu(innerContext, [
                        if (tabIndex == 2) {'title': 'RESEND DISPATCH SMS', 'icon': Icons.send},
                        if (tabIndex != 2) {'title': 'EMAIL', 'icon': Icons.email},
                        if (tabIndex != 2) {'title': 'SMS', 'icon': Icons.sms},
                      ], item);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: _buildMenuRow(Icons.share, "SEND", true),
                    ),
                  );
                }
            ),
          ),
      ],
    );
    _hideSubMenu();
  }



  OverlayEntry? _subMenuEntry;

  void _hideSubMenu() {
    _subMenuEntry?.remove();
    _subMenuEntry = null;
  }

// 2. Submenu function jo RenderBox use karega (Dor jane wala masla khatam)
  void _showSubMenu(BuildContext itemContext, List<Map<String, dynamic>> subItems, dynamic item) {
    _hideSubMenu();

    // Ye main menu item ki position nikaal raha hai
    final renderObject = itemContext.findRenderObject();
    if (renderObject is! RenderBox) {
      return;
    }
    final RenderBox renderBox = renderObject;
    final Offset offset = renderBox.localToGlobal(Offset.zero);
    final Size size = renderBox.size;

    final screenWidth = MediaQuery.of(itemContext).size.width;
    final screenHeight = MediaQuery.of(itemContext).size.height;
    const double subMenuWidth = 200.0;

    final double subMenuHeight = (subItems.length * 38.0) + 12.0;

    // Logic: Menu ke right side par space check karein
    double xPos = offset.dx + size.width - 5; // 5px overlap for smooth feel

    // Agar right side pe jagah nahi hai (Table ke end columns mein), to left side pe dikhayen
    if (xPos + subMenuWidth > screenWidth) {
      xPos = offset.dx - subMenuWidth + 5;
    }


    double yPos = offset.dy - 5;

    // Check: Agar niche jagah kam hai aur list screen se niche ja rahi hai
    if (yPos + subMenuHeight > screenHeight) {
      // To menu ko upar ki taraf khol do (Bottom alignment with item)
      yPos = (offset.dy + size.height) - subMenuHeight + 5;
    }

    _subMenuEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: xPos,
        top: yPos, // Menu item ke barabar alignment
        child: MouseRegion(
          onExit: (_) => _hideSubMenu(),
          child: Material(
            elevation: 10,
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
            child: Container(
              width: subMenuWidth,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
                color: Colors.white,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: subItems.map((sub) => InkWell(
                  onTap: () {
                    _hideSubMenu();
                    Navigator.pop(itemContext); // Main menu band karein
                    _handleSubMenuAction(itemContext, sub['title'], item);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Icon(sub['icon'], size: 18, color: Colors.blueGrey.shade800),
                        const SizedBox(width: 12),
                        Text(sub['title'],
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)
                        ),
                      ],
                    ),
                  ),
                )).toList(),
              ),
            ),
          ),
        ),
      ),
    );

    final overlayState = Overlay.maybeOf(itemContext);
    if (overlayState == null) {
      return;
    }
    overlayState.insert(_subMenuEntry!);
  }


  void _handleSubMenuAction(BuildContext context, String title, dynamic item) {
    if (title == "DISPATCH") {
      showDialog(
        context: context,
        builder: (context) => DispatchBooking(bookingItem: item), // Aapki existing class
      );
    } else if (title == "FUTURE") {
      showFutureBookingAlert(item);
    } else if (title == "SMS") {
      // SMS wala Alert
      showShortcutDialog(
        context,
        title: "Send SMS",
        contentWidget: const Text("Do you want to send a notification?"),
      );
    } else if (title == "FOLLOW ON") {
      // Follow on logic
      showDialog(
        context: context,
        builder: (context) => DispatchFobAlert(bookingItem: item),
      );
    }
    else if (title == "COMPLETE") {
      showDialog(
        context: context,
        builder: (context) => CompleteBookingAlert(bookingId: item.id,
            bookingItem: item),
      );
    }
    else if (title == "CANCEL") {
      showDialog(
        context: context,
        builder: (context) => CancelBookingRequest(bookingId: item.id,
            bookingItem: item),
      );
    }
    else if (title == "EDIT FARE") {
      showDialog(
        context: context,
        builder: (context) => EditBookingFare(bookingId: item.id,
            bookingItem: item),
      );
    }
    else if(title == "RECOVER"){
      controller.recoverBooking(item.id);
    }
    else if (title == "UPDATE") {
      openEditBookingTab(item.id);
    }
    else if (title == "AUDIT REPORT" || title == "AUDIT REPORT") {
      print("Audit work");
      _openAuditReport(context, item);
    }
    else if (title == "CALL CUSTOMER") {
      showCustomerCallExtensionDialog(context, bookingItem: item);
    }
  }

  void _openAuditReport(BuildContext context, dynamic item) {
    final int? bookingId = int.tryParse(item.id?.toString() ?? '');
    if (bookingId == null) return;

    if (kIsWeb) {
      openInNewWindow(
        '${Uri.base.origin}/#${Routes.bookingAuditReport}?booking_id=$bookingId',
        width: 1300,
        height: 860,
      );
    } else {
      Get.toNamed('${Routes.bookingAuditReport}?booking_id=$bookingId');
    }
  }





// 3. Helper for Menu UI
  Widget _buildMenuRow(IconData icon, String title, bool hasArrow) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.blueGrey.shade800),
          const SizedBox(width: 12),
          Expanded(
              child: Text(title,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black)
              )
          ),
          if (hasArrow) const Icon(Icons.arrow_right, size: 20, color: Colors.grey),
        ],
      ),
    );
  }
}

DataColumn buildHeaderWithSearch({String? title,removeSearching = false, Widget? widget, textFieldHeight, double? fontSize, Widget? customWidget, Function(String)? onChanged,
  TextEditingController? controller,
  FocusNode? focusNode,
  double? widhtss
}) {
  return DataColumn(
    label: Expanded(
      child: widget?? Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title!, style: TextStyle(fontWeight: FontWeight.bold,
              fontSize: fontSize ?? 13
          )),
          SizedBox(height: 4),
          title == "TYPE" || removeSearching == true
              ? SizedBox.shrink()
              : customWidget
              ?? SizedBox(
                width: widhtss??100,
                height: textFieldHeight??28,
                child: TextField(
                  focusNode: focusNode,
                  controller: controller,
                  onChanged: onChanged,
                  inputFormatters: [UpperCaseTextFormatter()],
                  onTap: () {
                    shortCutKeyValue.value = "tableSelected";
                  },
                  style: mozillaTextRegularText(
                      fontWeight: FontWeight.w800, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: "SEARCH",
                    hintStyle: mozillaTextRegularText(
                        fontWeight: FontWeight.w800,
                        color: DynamicColors.textClr.withOpacity(0.8),
                        fontSize: 12),
                    contentPadding:
                    EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(color: Colors.grey),
                    ),
                  ),
                ),
              ),
        ],
      ),
    ),
  );

}
/// Draws a bold ring around whatever it wraps while that subtree holds keyboard
/// focus. Used by the booking-tab strip so the indicator works for both the
/// CustomButton tabs and the "JOB DUE BY" DropdownButton, without depending on
/// either widget's internals.
///
/// Two details are load-bearing, both verified against the framework:
///
/// 1. Focus is read via [Focus.onFocusChange] and kept in local state, NOT via
///    `Focus.of(context).hasFocus` in a Builder. _FocusState._handleFocusChanged
///    only calls setState when hasPrimaryFocus / canRequestFocus /
///    descendantsAre*able change — never for a plain hasFocus change. Because
///    this wrapper sets canRequestFocus: false it can never hold primary focus,
///    so the inherited scope would never rebuild and the ring would go stale.
///    onFocusChange, by contrast, is invoked unconditionally with hasFocus.
///
/// 2. foregroundDecoration is ALWAYS non-null and only its colour changes.
///    Toggling it between null and a decoration adds/removes a DecoratedBox,
///    which remounts the child subtree — that destroys the wrapped button's
///    FocusNode mid-traversal and drops focus back to an ancestor, so Tab
///    appears to stick instead of advancing.
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.child, this.width = 3, this.radius = 4});

  final Widget child;
  final double width;
  final double radius;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      // Observer only: the button or dropdown inside stays the single Tab stop.
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) {
        if (hasFocus != _focused) setState(() => _focused = hasFocus);
      },
      child: Container(
        foregroundDecoration: BoxDecoration(
          border: Border.all(
            color: _focused ? DynamicColors.primaryClr : Colors.transparent,
            width: widget.width,
          ),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
        child: widget.child,
      ),
    );
  }
}