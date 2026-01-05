import 'package:flutter/material.dart';

PreferredSizeWidget buildCustomAppBar({
  required String title,
  required Color backgroundColor,
  required Color textColor,
  VoidCallback? onPreview,
  VoidCallback? onExport,
}) {
  return AppBar(
    backgroundColor: backgroundColor,
    foregroundColor: textColor,
    elevation: 0.5,
    centerTitle: false,
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: textColor,
        fontWeight: FontWeight.w600,
      ),
    ),
    actions: [
      IconButton(
        tooltip: "Preview",
        onPressed: onPreview,
        icon: const Icon(Icons.remove_red_eye_outlined),
      ),
      Padding(
        padding: const EdgeInsets.only(right: 12),
        child: ElevatedButton.icon(
          onPressed: onExport,
          icon: const Icon(Icons.download_outlined, size: 18),
          label: const Text("Export"),
          style: ElevatedButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: textColor,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ),
    ],
  );
}
