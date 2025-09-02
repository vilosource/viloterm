import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/layout_model.dart';

/// Split direction for panes
enum SplitDirection {
  horizontal,
  vertical,
}

/// Event types for layout changes
enum LayoutEventType {
  paneSplit,
  paneClosed,
  paneResized,
  paneFocused,
  layoutLoaded,
  layoutSaved,
}

/// Event emitted when layout changes
class LayoutEvent {
  final LayoutEventType type;
  final String? paneId;
  final Map<String, dynamic>? metadata;
  
  const LayoutEvent({
    required this.type,
    this.paneId,
    this.metadata,
  });
}

/// Interface for layout management service
abstract class ILayoutService {
  /// Stream of layout events
  Stream<LayoutEvent> get layoutEvents;
  
  /// Current layout model
  LayoutModel get currentLayout;
  
  /// Split a pane in the specified direction
  Future<void> splitPane({
    required String paneId,
    required SplitDirection direction,
    double? ratio,
  });
  
  /// Close a pane
  Future<void> closePane(String paneId);
  
  /// Focus a pane
  Future<void> focusPane(String paneId);
  
  /// Resize a pane
  Future<void> resizePane(String paneId, Size newSize);
  
  /// Save current layout with a name
  Future<void> saveLayout(String name);
  
  /// Load a saved layout
  Future<void> loadLayout(String name);
  
  /// Get list of saved layout names
  List<String> getSavedLayouts();
}