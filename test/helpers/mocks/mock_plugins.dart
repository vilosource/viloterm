// Mock plugins for testing
// This file provides mock implementations of plugins for testing the plugin system

import 'package:flutter/material.dart';
import 'package:viloterm/core/plugins/plugin.dart';
import 'package:viloterm/core/plugins/extension_registry.dart';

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
  DateTime? initializeTime;
  DateTime? disposeTime;
  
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
    initializeTime = DateTime.now();
    await Future.delayed(Duration(milliseconds: 1)); // Ensure time difference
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
    disposeTime = DateTime.now();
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
    String? name,
  }) : super(
          id: id,
          name: name ?? 'Dependent Plugin',
          dependencies: dependencies,
        );
}

// Test command for extension testing
class TestCommand implements Command {
  final String id;
  final String title;
  
  TestCommand({required this.id, required this.title});
}

// Test menu item for extension testing
class TestMenuItem implements MenuItem {
  final String id;
  final String label;
  
  TestMenuItem({required this.id, required this.label});
}

// Base interfaces for extensions
abstract class Command {
  String get id;
  String get title;
}

abstract class MenuItem {
  String get id;
  String get label;
}

// Plugin that throws errors for testing error handling
class MockFailingPlugin extends MockPlugin {
  final bool failOnInitialize;
  final bool failOnActivate;
  final bool failOnDispose;
  
  MockFailingPlugin({
    required String id,
    this.failOnInitialize = false,
    this.failOnActivate = false,
    this.failOnDispose = false,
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
  
  @override
  Future<void> dispose() async {
    if (failOnDispose) {
      throw Exception('Mock disposal failure');
    }
    await super.dispose();
  }
}