import 'package:flutter/material.dart';
import '../../../../Theme/theme_extension.dart';

class ProjectSearch extends StatefulWidget {
  final ValueChanged<String> onSearch;

  const ProjectSearch({super.key, required this.onSearch});

  @override
  State<ProjectSearch> createState() => _ProjectSearchState();
}

class _ProjectSearchState extends State<ProjectSearch> {
  final TextEditingController _controller = TextEditingController();
  late FocusNode _focusNode;
  bool _hasText = false;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    // Ensure the field is not focused automatically after first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_focusNode.hasFocus) {
        _focusNode.unfocus();
      }
    });
  }

  void _handleChanged(String value) {
    final trimmed = value.trim();
    setState(() => _hasText = trimmed.isNotEmpty);
    widget.onSearch(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColorsExtension>()!.colors;

    return Padding(
      padding: const EdgeInsets.all(16),
      child:TextField(
      focusNode: _focusNode,
      autofocus: false,
      controller: _controller,
      onChanged: _handleChanged,
      cursorColor: appColors.iconColor,
      style: TextStyle(color: appColors.textColor),
      decoration: InputDecoration(
        hintText: 'Search projects',

        prefixIcon: Icon(
          Icons.search,
          color: appColors.iconColor.withValues(alpha: 0.7),
        ),

        suffixIcon: _hasText
            ? IconButton(
          icon: Icon(
            Icons.close_rounded,
            color: appColors.iconColor.withValues(alpha: 0.7),
          ),
          onPressed: () {
            _controller.clear();
            _handleChanged('');
          },
        )
            : null,

        // ---- VISUAL STYLE ----
        filled: true,
        fillColor: appColors.iconColor.withValues(alpha: 0.06),

        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: appColors.iconColor.withValues(alpha: 0.15),
            width: 1,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: appColors.iconColor,
            width: 1.6,
          ),
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    );}}