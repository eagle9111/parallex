import 'package:flutter/material.dart';
import './app_colors.dart';

class AppDarkColors implements AppColors {
  @override
  Color get textColor => Colors.white;

  @override
  Color get backgroundColor => const Color.fromARGB(255, 18, 18, 18);

  @override
  LinearGradient get mainButtons => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.fromARGB(255, 255, 160, 51), // deep charcoal
      Color.fromARGB(255, 255, 143, 64), // warm orange accent
    ],
  );

  @override
  Color get iconColor => const Color.fromARGB(255, 220, 220, 220);

  @override
  Color get alertText => Colors.redAccent;

  @override
  Color get buttonColor => const Color.fromARGB(255, 38, 38, 38);
}
