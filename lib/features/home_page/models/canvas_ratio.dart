enum CanvasRatio {
  // Keep original codes to preserve DB compatibility:
  landscape16x9(0),
  square1x1(1),
  portrait9x16(2),

  // New presets (codes start at 3 to avoid colliding with existing values)
  landscape4x3(3),
  landscape3x2(4),
  portrait2x3(5);

  final int code;
  const CanvasRatio(this.code);
}


