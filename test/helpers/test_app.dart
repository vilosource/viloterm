import 'package:flutter/material.dart';
import 'package:viloterm/core/services/service_locator.dart';

/// Test app wrapper that provides service locator context
class TestApp extends StatelessWidget {
  final ServiceLocator serviceLocator;
  final Widget home;
  final ThemeData? theme;

  const TestApp({
    super.key,
    required this.serviceLocator,
    required this.home,
    this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return ServiceLocatorProvider(
      serviceLocator: serviceLocator,
      child: MaterialApp(
        theme: theme ?? ThemeData.light(),
        home: home,
      ),
    );
  }
}

/// Provider widget for service locator
class ServiceLocatorProvider extends InheritedWidget {
  final ServiceLocator serviceLocator;

  const ServiceLocatorProvider({
    super.key,
    required this.serviceLocator,
    required super.child,
  });

  static ServiceLocator of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<ServiceLocatorProvider>();
    if (provider == null) {
      throw FlutterError('ServiceLocatorProvider not found in widget tree');
    }
    return provider.serviceLocator;
  }

  @override
  bool updateShouldNotify(ServiceLocatorProvider oldWidget) {
    return oldWidget.serviceLocator != serviceLocator;
  }
}