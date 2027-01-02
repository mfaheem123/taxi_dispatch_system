// import 'package:flutter/material.dart';
// import 'package:number_pagination/number_pagination.dart';
//
//
// class PaginationWidget extends StatelessWidget {
//   final int currentPage;
//   final int totalPages;
//   final Function(int) onPageChange;
//
//   const PaginationWidget({
//     super.key,
//     required this.currentPage,
//     required this.totalPages,
//     required this.onPageChange,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(vertical: 10),
//       child: NumberPagination(
//         onPageChanged: (page) {
//           onPageChange(page);
//         },
//         totalPages: totalPages,
//         currentPage: currentPage,
//         visiblePagesCount: 4,
//       ),
//     );
//   }
// }


import 'package:dashboard_new1/component/color.dart';
import 'package:flutter/material.dart';
import 'package:number_pagination/number_pagination.dart';

class PaginationWidget extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final Function(int) onPageChange;

  const PaginationWidget({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: NumberPagination(
        onPageChanged: (page) {
          onPageChange(page);
        },
        totalPages: totalPages,
        currentPage: currentPage,
        visiblePagesCount: 4,

        buttonElevation: 0,
        controlButtonColor: Colors.white,
        controlButtonSize: const Size(40, 10),
        numberButtonSize: const Size(25, 20),
        fontSize: 10,


        firstPageIcon:  Icon(Icons.first_page, color:  DynamicColors.primaryClr, size: 10),
        lastPageIcon:  Icon(Icons.last_page, color:  DynamicColors.primaryClr, size: 10),

        previousPageIcon:  Center(
          child: Text('Previous',
            style: TextStyle(color: DynamicColors.primaryClr, fontSize: 10, fontWeight: FontWeight.w500),
          ),
        ),
        nextPageIcon:  Center(
          child: Text('Next',
            style: TextStyle(color: DynamicColors.primaryClr, fontSize: 10, fontWeight: FontWeight.w500),
          ),
        ),
            buttonRadius: 7,
        selectedButtonColor:  DynamicColors.primaryClr,
        unSelectedButtonColor: Colors.white,
      ),
    );
  }
}