import 'package:flutter/material.dart';
import 'package:viloterm/core/plugins/plugin.dart';
import 'package:viloterm/core/content/content_capabilities.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:viloterm/core/models/tab_model.dart';

/// Base class for all content providers
abstract class ContentProvider extends Plugin {
  /// Provider identification
  String get providerId;
  String get displayName;
  IconData get icon;

  /// File associations
  List<String> get supportedFileExtensions;
  List<String> get supportedMimeTypes;

  /// Capabilities
  ContentCapabilities get capabilities;

  /// Content lifecycle
  Widget buildContent(BuildContext context, TabModel tab);
  Future<void> saveContent(TabModel tab);
  Future<void> reloadContent(TabModel tab);

  /// State management
  Future<Map<String, dynamic>> serializeState(TabModel tab);
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state);

  /// File handling
  bool canHandle(String filePath);
  Future<TabModel> createTabForFile(String filePath);

  /// Search support
  bool get supportsSearch => capabilities.searchable;
  Future<List<SearchResult>> search(TabModel tab, String query, SearchOptions options);
  Future<void> replace(TabModel tab, String search, String replace, ReplaceOptions options);
}