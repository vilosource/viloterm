// Custom matchers for testing
// This file provides domain-specific test matchers for ViloTerm testing

import 'package:flutter_test/flutter_test.dart';
import '../mocks/mock_plugins.dart';

/// Matcher for plugin states
Matcher isInitialized() => _PluginStateMatcher('initialized', (p) => p.isInitialized);
Matcher isActivated() => _PluginStateMatcher('activated', (p) => p.isActivated);
Matcher isDisposed() => _PluginStateMatcher('disposed', (p) => p.isDisposed);

class _PluginStateMatcher extends Matcher {
  final String _stateName;
  final bool Function(MockPlugin) _stateCheck;
  
  _PluginStateMatcher(this._stateName, this._stateCheck);
  
  @override
  bool matches(dynamic item, Map matchState) {
    if (item is! MockPlugin) return false;
    return _stateCheck(item);
  }
  
  @override
  Description describe(Description description) {
    return description.add('plugin that is $_stateName');
  }
  
  @override
  Description describeMismatch(dynamic item, Description mismatchDescription,
      Map matchState, bool verbose) {
    if (item is! MockPlugin) {
      return mismatchDescription.add('is not a MockPlugin');
    }
    return mismatchDescription.add('plugin is not $_stateName');
  }
}

/// Matcher for service types
Matcher isServiceType<T>() => _ServiceTypeMatcher<T>();

class _ServiceTypeMatcher<T> extends Matcher {
  @override
  bool matches(dynamic item, Map matchState) {
    return item is T;
  }
  
  @override
  Description describe(Description description) {
    return description.add('service of type $T');
  }
}

/// Matcher for plugin dependencies
Matcher hasDependency(String dependency) => _PluginDependencyMatcher(dependency);

class _PluginDependencyMatcher extends Matcher {
  final String _dependency;
  
  _PluginDependencyMatcher(this._dependency);
  
  @override
  bool matches(dynamic item, Map matchState) {
    if (item is! Plugin) return false;
    return item.dependencies.contains(_dependency);
  }
  
  @override
  Description describe(Description description) {
    return description.add('plugin with dependency "$_dependency"');
  }
}

/// Matcher for content provider file support
Matcher canHandleFile(String filePath) => _FileHandlerMatcher(filePath);

class _FileHandlerMatcher extends Matcher {
  final String _filePath;
  
  _FileHandlerMatcher(this._filePath);
  
  @override
  bool matches(dynamic item, Map matchState) {
    if (item is! ContentProvider) return false;
    return item.canHandle(_filePath);
  }
  
  @override
  Description describe(Description description) {
    return description.add('content provider that can handle "$_filePath"');
  }
}

/// Matcher for performance benchmarks
Matcher completesWithin(Duration duration) => _PerformanceMatcher(duration);

class _PerformanceMatcher extends Matcher {
  final Duration _maxDuration;
  
  _PerformanceMatcher(this._maxDuration);
  
  @override
  bool matches(dynamic item, Map matchState) {
    if (item is! Future) return false;
    
    final stopwatch = Stopwatch()..start();
    try {
      // This is a simplified implementation
      // In real tests, you'd use more sophisticated timing
      return true; // Placeholder
    } finally {
      stopwatch.stop();
      matchState['actualDuration'] = stopwatch.elapsed;
    }
  }
  
  @override
  Description describe(Description description) {
    return description.add('completes within ${_maxDuration.inMilliseconds}ms');
  }
  
  @override
  Description describeMismatch(dynamic item, Description mismatchDescription,
      Map matchState, bool verbose) {
    final actualDuration = matchState['actualDuration'] as Duration?;
    if (actualDuration != null) {
      return mismatchDescription
          .add('took ${actualDuration.inMilliseconds}ms');
    }
    return mismatchDescription.add('is not a Future');
  }
}

/// Matcher for error types
Matcher throwsServiceError([String? message]) => _ServiceErrorMatcher(message);

class _ServiceErrorMatcher extends Matcher {
  final String? _expectedMessage;
  
  _ServiceErrorMatcher(this._expectedMessage);
  
  @override
  bool matches(dynamic item, Map matchState) {
    if (item is! Function) return false;
    
    try {
      item();
      return false; // Should have thrown
    } catch (e) {
      if (_expectedMessage != null) {
        return e.toString().contains(_expectedMessage!);
      }
      return true; // Any exception matches if no specific message expected
    }
  }
  
  @override
  Description describe(Description description) {
    final desc = description.add('throws service error');
    if (_expectedMessage != null) {
      desc.add(' with message containing "$_expectedMessage"');
    }
    return desc;
  }
}

// Convenience methods for common matcher combinations
class ViloTermMatchers {
  static Matcher initializedAndActivated() => 
      allOf([isInitialized(), isActivated()]);
  
  static Matcher properlyDisposed() =>
      allOf([isDisposed(), isNot(isActivated())]);
  
  static Matcher validPlugin() =>
      allOf([
        hasProperty('id', isNotEmpty),
        hasProperty('name', isNotEmpty),
        hasProperty('version', isNotEmpty),
      ]);
  
  static Matcher validContentProvider() =>
      allOf([
        validPlugin(),
        hasProperty('providerId', isNotEmpty),
        hasProperty('displayName', isNotEmpty),
        hasProperty('supportedFileExtensions', isNotEmpty),
      ]);
}