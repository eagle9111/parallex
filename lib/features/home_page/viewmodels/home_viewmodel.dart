import 'package:flutter/material.dart';
import 'package:parallex/features/home_page/viewmodels/project_list_viewmodel.dart';

class HomeViewModel extends ChangeNotifier {
  final ProjectListViewModel projectListVM;
  HomeViewModel(this.projectListVM);

  /// Called after bottom sheet closes
  Future<void> onCreateResult(bool? created) async {
    // Project creation is handled by the list VM via DB watch; no explicit reload needed.
    // Keep signature for compatibility.
    return;
  }

  /// Forward search input to list VM
  void onSearchChanged(String query) {
    // Forward the query to the list VM (keeps MVVM separation).
    // Debug: log incoming queries to help trace why search may not update.
    // (Remove or replace with proper logging if desired.)
    // ignore: avoid_print
    print('HomeViewModel.onSearchChanged: "$query"');
    projectListVM.setSearchQuery(query);
  }
}
