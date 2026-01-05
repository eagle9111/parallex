import 'package:flutter/material.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/create_project_viewmodel.dart';
import 'buttom_sheet_modal_widget.dart';

Future<bool?> showBottomSheetModal(BuildContext context) {
  return showMaterialModalBottomSheet<bool>(
    context: context,
    builder: (context) => ChangeNotifierProvider(
      create: (_) => CreateProjectViewModel(),
      child: SingleChildScrollView(
        controller: ModalScrollController.of(context),
        child: const BottomSheetContent(),
      ),
    ),
  );
}

