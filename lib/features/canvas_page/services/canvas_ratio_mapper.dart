import 'package:parallex/features/home_page/models/canvas_ratio.dart';

class CanvasRatioMapper {
  static double toAspectRatio(int code) {
    // Use `firstWhere` with `orElse` to avoid throwing `Bad state: No element`
    // when an unknown code is provided. Fall back to a sensible default.
    final ratioEnum = CanvasRatio.values.firstWhere(
      (e) => e.code == code,
      orElse: () => CanvasRatio.square1x1,
    );

    switch (ratioEnum) {
      case CanvasRatio.landscape16x9:
        return 16 / 9;
      case CanvasRatio.square1x1:
        return 1 / 1;
      case CanvasRatio.portrait9x16:
        return 9 / 16;
      case CanvasRatio.landscape4x3:
        return 4 / 3;
      case CanvasRatio.landscape3x2:
        return 3 / 2;
      case CanvasRatio.portrait2x3:
        return 2 / 3;
    }
  }
}
