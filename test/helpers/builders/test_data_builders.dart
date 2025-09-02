// Test data builders
// This file provides builder pattern implementations for creating test data

import '../mocks/mock_services.dart';
import '../mocks/mock_plugins.dart';

/// Builder for creating test services with fluent API
class TestServiceBuilder {
  bool _shouldInitialize = true;
  bool _shouldDispose = true;
  String _value = 'test-value';
  
  TestServiceBuilder withInitialization(bool shouldInitialize) {
    _shouldInitialize = shouldInitialize;
    return this;
  }
  
  TestServiceBuilder withDisposal(bool shouldDispose) {
    _shouldDispose = shouldDispose;
    return this;
  }
  
  TestServiceBuilder withValue(String value) {
    _value = value;
    return this;
  }
  
  TestService build() {
    final service = TestService();
    if (_shouldInitialize) {
      service.initialize();
    }
    return service;
  }
}

/// Builder for creating mock plugins with fluent API
class MockPluginBuilder {
  String _id = 'test-plugin';
  String _name = 'Test Plugin';
  String _version = '1.0.0';
  List<String> _dependencies = [];
  PluginMetadata? _metadata;
  bool _failOnInitialize = false;
  bool _failOnActivate = false;
  
  MockPluginBuilder withId(String id) {
    _id = id;
    return this;
  }
  
  MockPluginBuilder withName(String name) {
    _name = name;
    return this;
  }
  
  MockPluginBuilder withVersion(String version) {
    _version = version;
    return this;
  }
  
  MockPluginBuilder withDependencies(List<String> dependencies) {
    _dependencies = dependencies;
    return this;
  }
  
  MockPluginBuilder withMetadata(PluginMetadata metadata) {
    _metadata = metadata;
    return this;
  }
  
  MockPluginBuilder thatFailsOnInitialize() {
    _failOnInitialize = true;
    return this;
  }
  
  MockPluginBuilder thatFailsOnActivate() {
    _failOnActivate = true;
    return this;
  }
  
  MockPlugin build() {
    if (_failOnInitialize || _failOnActivate) {
      return MockFailingPlugin(
        id: _id,
        failOnInitialize: _failOnInitialize,
        failOnActivate: _failOnActivate,
      );
    }
    
    return MockPlugin(
      id: _id,
      name: _name,
      version: _version,
      dependencies: _dependencies,
      metadata: _metadata,
    );
  }
  
  MockDependentPlugin buildWithDependencies() {
    return MockDependentPlugin(
      id: _id,
      dependencies: _dependencies,
    );
  }
}

/// Builder for creating mock content providers
class MockContentProviderBuilder {
  String _id = 'test-provider';
  String _providerId = 'test-provider';
  String _displayName = 'Test Provider';
  List<String> _extensions = ['.test'];
  
  MockContentProviderBuilder withId(String id) {
    _id = id;
    return this;
  }
  
  MockContentProviderBuilder withProviderId(String providerId) {
    _providerId = providerId;
    return this;
  }
  
  MockContentProviderBuilder withDisplayName(String displayName) {
    _displayName = displayName;
    return this;
  }
  
  MockContentProviderBuilder withSupportedExtensions(List<String> extensions) {
    _extensions = extensions;
    return this;
  }
  
  MockContentProvider build() {
    return MockContentProvider(
      id: _id,
      providerId: _providerId,
      displayName: _displayName,
      supportedFileExtensions: _extensions,
    );
  }
}

/// Convenience methods for common test data scenarios
class TestDataBuilders {
  /// Creates a simple test service
  static TestService simpleService() => TestServiceBuilder().build();
  
  /// Creates a test service that fails initialization
  static TestService serviceWithFailedInitialization() => 
      TestServiceBuilder().withInitialization(false).build();
  
  /// Creates a simple mock plugin
  static MockPlugin simplePlugin([String? id]) => 
      MockPluginBuilder().withId(id ?? 'simple-plugin').build();
  
  /// Creates a plugin with dependencies
  static MockPlugin pluginWithDependencies(String id, List<String> deps) =>
      MockPluginBuilder()
          .withId(id)
          .withDependencies(deps)
          .buildWithDependencies();
  
  /// Creates a plugin that fails on initialization
  static MockPlugin failingPlugin(String id) =>
      MockPluginBuilder()
          .withId(id)
          .thatFailsOnInitialize()
          .build();
  
  /// Creates a mock content provider
  static MockContentProvider contentProvider([String? id]) =>
      MockContentProviderBuilder()
          .withId(id ?? 'test-content-provider')
          .build();
  
  /// Creates a content provider for specific file types
  static MockContentProvider contentProviderFor(List<String> extensions) =>
      MockContentProviderBuilder()
          .withSupportedExtensions(extensions)
          .build();
}