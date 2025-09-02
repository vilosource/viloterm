// Mock plugins for testing
// This file provides mock implementations of plugins for testing the plugin system

import 'package:flutter/material.dart';

// Plugin interfaces (to be implemented in actual plugin system)
abstract class Plugin {
  String get id;
  String get name;
  String get version;
  List<String> get dependencies;
  PluginMetadata get metadata;
  
  Future<void> initialize();
  Future<void> activate();
  Future<void> deactivate();
  Future<void> dispose();
}

class PluginMetadata {
  final String author;
  final String description;
  final String homepage;
  final List<String> keywords;
  final Map<String, dynamic> configuration;
  
  PluginMetadata({
    required this.author,
    required this.description,
    this.homepage = '',
    this.keywords = const [],
    this.configuration = const {},
  });
}

// Mock plugin implementations for testing
class MockPlugin implements Plugin {
  @override
  final String id;
  @override
  final String name;
  @override
  final String version;
  @override
  final List<String> dependencies;
  @override
  final PluginMetadata metadata;
  
  bool isInitialized = false;
  bool isActivated = false;
  bool isDisposed = false;
  
  MockPlugin({
    required this.id,
    required this.name,
    this.version = '1.0.0',
    this.dependencies = const [],
    PluginMetadata? metadata,
  }) : metadata = metadata ?? PluginMetadata(
          author: 'Test Author',
          description: 'Test plugin for unit testing',
        );
  
  @override
  Future<void> initialize() async {
    isInitialized = true;
  }
  
  @override
  Future<void> activate() async {
    if (!isInitialized) {
      throw StateError('Plugin must be initialized before activation');
    }
    isActivated = true;
  }
  
  @override
  Future<void> deactivate() async {
    isActivated = false;
  }
  
  @override
  Future<void> dispose() async {
    isDisposed = true;
    isActivated = false;
  }
}

// Mock content provider for testing
abstract class ContentProvider extends Plugin {
  String get providerId;
  String get displayName;
  IconData get icon;
  List<String> get supportedFileExtensions;
  
  Widget buildContent(BuildContext context, dynamic tab);
  bool canHandle(String filePath);
  Future<void> saveContent(dynamic tab);
}

class MockContentProvider extends MockPlugin implements ContentProvider {
  @override
  final String providerId;
  @override
  final String displayName;
  @override
  final IconData icon;
  @override
  final List<String> supportedFileExtensions;
  
  MockContentProvider({
    required String id,
    required this.providerId,
    required this.displayName,
    this.icon = Icons.description,
    this.supportedFileExtensions = const ['.test'],
  }) : super(id: id, name: displayName);
  
  @override
  Widget buildContent(BuildContext context, dynamic tab) {
    return Text('Mock content for $displayName');
  }
  
  @override
  bool canHandle(String filePath) {
    return supportedFileExtensions.any((ext) => filePath.endsWith(ext));
  }
  
  @override
  Future<void> saveContent(dynamic tab) async {
    // Mock save implementation
  }
}

// Plugin with dependencies for testing dependency resolution
class MockDependentPlugin extends MockPlugin {
  MockDependentPlugin({
    required String id,
    required List<String> dependencies,
  }) : super(
          id: id,
          name: 'Dependent Plugin',
          dependencies: dependencies,
        );
}

// Plugin that throws errors for testing error handling
class MockFailingPlugin extends MockPlugin {
  final bool failOnInitialize;
  final bool failOnActivate;
  
  MockFailingPlugin({
    required String id,
    this.failOnInitialize = false,
    this.failOnActivate = false,
  }) : super(id: id, name: 'Failing Plugin');
  
  @override
  Future<void> initialize() async {
    if (failOnInitialize) {
      throw Exception('Mock initialization failure');
    }
    await super.initialize();
  }
  
  @override
  Future<void> activate() async {
    if (failOnActivate) {
      throw Exception('Mock activation failure');
    }
    await super.activate();
  }
}