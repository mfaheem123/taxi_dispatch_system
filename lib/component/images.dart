import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Images {
  static get fowardIcon => 'assets/forward.png';
  static get loginBackground => 'assets/LoginBackground.png';
  static get cabFlowLogo => 'assets/cabflow_logo.png';
  static get logo => 'assets/logo.jpeg';

  static String getDriverStatusAsset(String? status) {
    // print("status of all driver: $status");
    switch (status?.trim()) {
      case "Accepted":
        return "assets/Orange-svg.svg";
      case "Arrived":
        return "assets/Purple-svg.svg";
      case "On Route":
        return "assets/Red-svg.svg";
      case "STC":
        return "assets/Blue-svg.svg";
      case "POB":
        return "assets/Red-svg.svg";
      case "On Break":
        return "assets/Amber-svg.svg";
      case "SinBin":
        return "assets/Black-svg.svg";
      default:
        return "assets/Green-svg.svg";
    }
  }

  static Widget renderAssetImage(
      String path, {
        double? width,
        double? height,
        BoxFit fit = BoxFit.contain,
      }) {
    if (path.toLowerCase().endsWith('.svg')) {
      return SvgPicture.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        placeholderBuilder: (context) => SizedBox(
          width: width,
          height: height,
        ),
      );
    } else {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return SizedBox(
            width: width,
            height: height,
          );
        },
      );
    }
  }

  static Widget buildDriverCarIcon(
      String? status, {
        double width = 40,
        double height = 40,
      }) {
    final asset = getDriverStatusAsset(status);
    return renderAssetImage(asset, width: width, height: height);
  }
}