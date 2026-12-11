import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// The same circular artwork is used throughout the app and PDF reports.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48, this.decorative = true});

  final double size;
  final bool decorative;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.asset(
      appLogoAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
        1,
        1024,
      ),
      excludeFromSemantics: decorative,
      semanticLabel: decorative ? null : appName,
    ),
  );
}
