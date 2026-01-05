import 'package:flutter/material.dart';
import '../services/project_service.dart';
import '../models/canvas_ratio.dart';

class CreateProjectViewModel extends ChangeNotifier {
  final TextEditingController nameController = TextEditingController();

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  static const int maxNameLength = 50;

  CanvasRatio _selectedRatio = CanvasRatio.square1x1;
  CanvasRatio get selectedRatio => _selectedRatio;

  void setCanvasRatio(CanvasRatio ratio) {
    _selectedRatio = ratio;
    notifyListeners();
  }

  String? get nameError {
    final text = nameController.text;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Project name is required';
    if (text.length > maxNameLength) return 'Maximum $maxNameLength characters allowed';
    return null;
  }

  bool get isValid {
    final text = nameController.text;
    final trimmed = text.trim();
    return trimmed.isNotEmpty && text.length <= maxNameLength;
  }

  /// Called by the UI when the name field changes to update validation state.
  void onNameChanged(String _) {
    notifyListeners();
  }

  Future<bool> createProject() async {
    if (!isValid || _isLoading) return false;

    _isLoading = true;
    notifyListeners();

    try {
      await NewProjectRepository.create(
        name: nameController.text.trim(),
        canvasCode: _selectedRatio.code,
      );
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }
}
