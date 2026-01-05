import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/db/models/projects_model.dart';
import '../services/project_service.dart';

class ProjectListViewModel extends ChangeNotifier {
  final List<ProjectModel> projects = [];
  final ScrollController scrollController = ScrollController();
  StreamSubscription<void>? _projectsSubscription;
  final Set<int> selectedIds = {};
  bool _isHandlingDbChange = false;

  int _page = 0;
  final int _pageSize = 20;
  bool isLoading = false;
  bool hasMore = true;
  String _searchQuery = '';


  ProjectListViewModel() {
    loadNextPage();
    scrollController.addListener(_onScroll);
    // Listen to DB changes so the UI updates live when other parts of the app
    // create/delete/update projects (keeps MVVM separation).
    _projectsSubscription = NewProjectRepository.watch().listen((_) {
      _handleExternalDbChange();
    });
  }

  Future<void> refresh() async {
    projects.clear();
    _page = 0;
    hasMore = true;
    notifyListeners();
    await loadNextPage();
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim();
    // Debug: log search changes
    // ignore: avoid_print
    print('ProjectListViewModel.setSearchQuery: "$_searchQuery"');
    refresh();
  }

  /// Toggle selection state for a project id.
  void toggleSelection(int id) {
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
    } else {
      selectedIds.add(id);
    }
    notifyListeners();
  }

  /// Clear all selections.
  void clearSelection() {
    if (selectedIds.isEmpty) return;
    selectedIds.clear();
    notifyListeners();
  }

  /// Whether any project is currently selected.
  bool get isSelectionActive => selectedIds.isNotEmpty;

  /// Delete all selected projects.
  Future<void> deleteSelected() async {
    if (selectedIds.isEmpty) return;
    isLoading = true;
    notifyListeners();
    // Delete in parallel.
    try {
      await Future.wait(selectedIds.map((id) => NewProjectRepository.delete(id)));
    } finally {
      selectedIds.clear();
      isLoading = false;
      // Refresh the list after deletions and wait for it to complete.
      await refresh();
    }
  }


  Future<void> deleteProject(int id) async {
    await NewProjectRepository.delete(id);
    await refresh();
  }

  /// Called when the underlying DB collection changes.
  Future<void> _handleExternalDbChange() async {
    // Prevent overlapping DB-change handlers which can cause duplicate inserts.
    if (_isHandlingDbChange) return;
    _isHandlingDbChange = true;
    try {
      // If user is searching, re-run the search and show results immediately.
      if (_searchQuery.isNotEmpty) {
        isLoading = true;
        notifyListeners();
        final searchResults = await NewProjectRepository.search(_searchQuery);
        projects
          ..clear()
          ..addAll(searchResults.reversed.toList());
        isLoading = false;
        hasMore = false;
        notifyListeners();
        return;
      }

      // No active search: perform a full refresh to avoid duplicate/partial updates.
      await refresh();
    } finally {
      _isHandlingDbChange = false;
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients || isLoading || !hasMore) return;
    if (scrollController.position.extentAfter < 200) {
      loadNextPage();
    }
  }

  Future<void> loadNextPage() async {
    if (isLoading || !hasMore) return;

    // If a search query is active, perform a search (no pagination).
    if (_searchQuery.isNotEmpty) {
      isLoading = true;
      notifyListeners();

      final searchResults = await NewProjectRepository.search(_searchQuery);

      projects.addAll(searchResults.reversed.toList());
      isLoading = false;
      // For searches we show all matching results at once (no more pages).
      hasMore = false;
      notifyListeners();
      return;
    }

    // Normal (non-search) paginated load.
    isLoading = true;
    notifyListeners();

    final items = await NewProjectRepository.getAll(
      page: _page,
      pageSize: _pageSize,
    );

    projects.addAll(items);
    isLoading = false;

    if (items.length < _pageSize) {
      hasMore = false;
    } else {
      _page++;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _projectsSubscription?.cancel();
    scrollController.dispose();
    super.dispose();
  }
}
