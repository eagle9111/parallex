import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppLightColors implements AppColors {
  @override
  Color get textColor => Colors.black;

  @override
  Color get backgroundColor => Colors.white;

  @override
  LinearGradient get mainButtons => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color.fromRGBO(247, 175, 153, 1), Color.fromRGBO(250, 179, 74, 1)],
  );

  @override
  Color get iconColor => const Color.fromARGB(255, 29, 29, 29);

  @override
  Color get alertText => Colors.red;

  @override
  Color get buttonColor => const Color.fromARGB(255, 31, 31, 31);
}
