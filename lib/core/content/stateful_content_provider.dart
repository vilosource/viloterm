import 'package:flutter/material.dart';
import 'package:viloterm/core/content/content_provider.dart';
import 'package:viloterm/core/content/content_controller.dart';
import 'package:viloterm/core/models/tab_model.dart';

/// Base class for content providers that manage state through controllers
abstract class StatefulContentProvider<T, C extends ContentController<T>> 
    extends ContentProvider {
  
  final Map<String, C> controllers = {};

  /// Controller management
  C createController(TabModel tab);
  
  C? getController(String tabId) => controllers[tabId];

  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    final controller = controllers.putIfAbsent(
      tab.id,
      () => createController(tab),
    );
    
    return buildContentWithController(context, tab, controller);
  }

  /// Build content with a controller
  Widget buildContentWithController(
    BuildContext context,
    TabModel tab,
    C controller,
  );

  @override
  Future<void> saveContent(TabModel tab) async {
    final controller = getController(tab.id);
    if (controller != null && controller.canSave) {
      await controller.save();
    }
  }

  @override
  Future<void> reloadContent(TabModel tab) async {
    final controller = getController(tab.id);
    if (controller != null) {
      await controller.reload();
    }
  }

  /// Dispose a controller for a specific tab
  Future<void> disposeController(String tabId) async {
    final controller = controllers.remove(tabId);
    if (controller != null) {
      await controller.dispose();
    }
  }

  @override
  Future<void> dispose() async {
    for (final controller in controllers.values) {
      await controller.dispose();
    }
    controllers.clear();
  }
}