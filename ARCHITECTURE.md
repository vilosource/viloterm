# ViloTerm Architecture

## Overview

ViloTerm follows a **plugin-based, extensible architecture** inspired by Visual Studio Code, implementing clean architecture principles with SOLID design patterns. The system is designed to support dynamic content providers, extensible UI components, and modular feature development while maintaining performance and user experience.

## Architectural Philosophy

### Core Principles
1. **Extensibility First**: Every major component can be extended or replaced
2. **Separation of Concerns**: Clear boundaries between business logic, UI, and data layers  
3. **Plugin Architecture**: Content types are implemented as pluggable providers
4. **Event-Driven**: Decoupled communication through events and commands
5. **Performance Oriented**: Lazy loading and efficient state management

### Design Patterns Used
- **Plugin Architecture**: For extensible content providers
- **Command Pattern**: For user actions and keyboard shortcuts
- **Observer Pattern**: For reactive UI and event handling
- **Strategy Pattern**: For different implementations (terminals, renderers, themes)
- **Repository Pattern**: For data access abstraction
- **Service Locator**: For dependency injection and service management

## System Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    UI Layer                             │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐ │
│  │  App Shell  │ │   Panels    │ │    Tab System       │ │
│  │  & Layout   │ │  & Sidebar  │ │  & Content Views    │ │
│  └─────────────┘ └─────────────┘ └─────────────────────┘ │
└─────────────────────────────────────────────────────────┘
                            │
┌─────────────────────────────────────────────────────────┐
│                 State Management                        │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐ │
│  │  App State  │ │ Layout State│ │   Content State     │ │
│  │   (Global)  │ │  (Panels)   │ │  (Tabs & Providers) │ │
│  └─────────────┘ └─────────────┘ └─────────────────────┘ │
└─────────────────────────────────────────────────────────┘
                            │
┌─────────────────────────────────────────────────────────┐
│                Core Services Layer                      │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐ │
│  │   Plugin    │ │   Command   │ │     Event Bus       │ │
│  │  Manager    │ │   System    │ │   & Services        │ │
│  └─────────────┘ └─────────────┘ └─────────────────────┘ │
└─────────────────────────────────────────────────────────┘
                            │
┌─────────────────────────────────────────────────────────┐
│               Content Providers                         │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐ │
│  │  Terminal   │ │  Markdown   │ │     HTML & Web      │ │
│  │  Provider   │ │  Provider   │ │     Provider        │ │
│  └─────────────┘ └─────────────┘ └─────────────────────┘ │
└─────────────────────────────────────────────────────────┘
                            │
┌─────────────────────────────────────────────────────────┐
│                 Data Layer                              │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────┐ │
│  │ File System │ │  Settings   │ │    Workspace        │ │
│  │ Repository  │ │ Repository  │ │    Repository       │ │
│  └─────────────┘ └─────────────┘ └─────────────────────┘ │
└─────────────────────────────────────────────────────────┘
```

## Directory Structure

```
lib/
├── main.dart                           # Application entry point
├── app/
│   ├── app.dart                        # Main app configuration
│   └── app_constants.dart              # Global constants
│
├── core/                               # Core system components
│   ├── plugins/
│   │   ├── plugin_manager.dart         # Central plugin registry
│   │   ├── plugin_interface.dart       # Base plugin contract
│   │   ├── content_provider.dart       # Tab content provider interface
│   │   └── extension_host.dart         # Extension lifecycle management
│   ├── services/
│   │   ├── service_locator.dart        # Dependency injection container
│   │   ├── event_bus.dart              # Global event communication
│   │   ├── command_palette.dart        # Command execution system
│   │   ├── keyboard_shortcuts.dart     # Hotkey management
│   │   └── logger_service.dart         # Application logging
│   ├── interfaces/
│   │   ├── workspace_service.dart      # File system abstraction
│   │   ├── terminal_service.dart       # Terminal operations interface
│   │   ├── theme_service.dart          # Theme management interface
│   │   └── settings_service.dart       # Settings persistence interface
│   └── errors/
│       ├── app_exceptions.dart         # Custom exception classes
│       └── error_handler.dart          # Global error handling
│
├── state/                              # State management
│   ├── providers/
│   │   ├── app_state_provider.dart     # Global application state
│   │   ├── workspace_provider.dart     # Workspace/project state
│   │   ├── layout_provider.dart        # UI layout state
│   │   ├── tabs_provider.dart          # Tab management state
│   │   └── settings_provider.dart      # User preferences state
│   └── models/
│       ├── app_state.dart              # App state model
│       ├── workspace_model.dart        # Workspace data model
│       ├── tab_model.dart              # Tab data model
│       └── settings_model.dart         # Settings data model
│
├── content_providers/                  # Pluggable content implementations
│   ├── base/
│   │   ├── base_content_provider.dart  # Abstract base class
│   │   └── content_provider_registry.dart
│   ├── terminal/
│   │   ├── terminal_provider.dart      # Terminal content provider
│   │   ├── terminal_types/
│   │   │   ├── ssh_terminal.dart       # SSH terminal implementation
│   │   │   ├── local_terminal.dart     # Local shell implementation
│   │   │   └── wsl_terminal.dart       # Windows Subsystem for Linux
│   │   ├── terminal_theme.dart         # Terminal styling
│   │   └── terminal_settings.dart      # Terminal configuration
│   ├── markdown/
│   │   ├── markdown_provider.dart      # Markdown content provider
│   │   ├── markdown_renderer.dart      # Custom markdown renderer
│   │   ├── markdown_preview.dart       # Live preview widget
│   │   ├── syntax_highlighter.dart     # Code block highlighting
│   │   └── markdown_settings.dart      # Markdown configuration
│   ├── html/
│   │   ├── html_provider.dart          # HTML viewer provider
│   │   ├── web_view_wrapper.dart       # WebView abstraction
│   │   └── html_settings.dart          # HTML viewer settings
│   ├── text_editor/
│   │   ├── text_editor_provider.dart   # Future code editor provider
│   │   ├── syntax_highlighting.dart    # Code syntax support
│   │   └── editor_settings.dart        # Editor configuration
│   └── welcome/
│       └── welcome_provider.dart       # Welcome screen provider
│
├── ui/                                 # User interface components
│   ├── layout/
│   │   ├── app_shell.dart              # Main application shell
│   │   ├── panel_system.dart           # Extensible panel management
│   │   ├── split_view_manager.dart     # Advanced split management
│   │   └── responsive_layout.dart      # Responsive design utilities
│   ├── components/
│   │   ├── tab_system/
│   │   │   ├── tab_manager.dart        # Tab lifecycle management
│   │   │   ├── draggable_tab.dart      # Drag & drop tabs
│   │   │   ├── tab_context_menu.dart   # Tab right-click menu
│   │   │   └── tab_bar_widget.dart     # Custom tab bar
│   │   ├── sidebar/
│   │   │   ├── activity_bar.dart       # VSCode-style activity bar
│   │   │   ├── sidebar_panel.dart      # Extensible sidebar panels
│   │   │   ├── tree_view.dart          # File explorer tree component
│   │   │   └── search_panel.dart       # Search and replace panel
│   │   ├── panels/
│   │   │   ├── bottom_panel.dart       # Terminal, output, problems
│   │   │   ├── right_panel.dart        # Outline, properties
│   │   │   └── panel_header.dart       # Reusable panel header
│   │   ├── status_bar/
│   │   │   ├── status_bar.dart         # Bottom status bar
│   │   │   ├── status_item.dart        # Individual status items
│   │   │   └── progress_indicator.dart # Progress display
│   │   ├── dialogs/
│   │   │   ├── command_palette.dart    # Quick command access
│   │   │   ├── settings_dialog.dart    # Settings/preferences UI
│   │   │   ├── about_dialog.dart       # Application info
│   │   │   └── ssh_connection_dialog.dart
│   │   └── common/
│   │       ├── loading_indicator.dart  # Loading states
│   │       ├── error_display.dart      # Error messages
│   │       ├── context_menu.dart       # Reusable context menus
│   │       └── icon_button_group.dart  # Button collections
│   └── themes/
│       ├── theme_manager.dart          # Theme system management
│       ├── app_themes.dart             # Built-in theme definitions
│       ├── color_schemes.dart          # Color palette definitions
│       └── custom_themes/
│           ├── theme_builder.dart      # Custom theme creation
│           └── theme_importer.dart     # VSCode theme import
│
├── commands/                           # Command system
│   ├── command_registry.dart           # Command registration system
│   ├── keybind_manager.dart           # Keyboard shortcut management
│   ├── command_context.dart           # Command execution context
│   └── commands/
│       ├── file_commands.dart         # File operations (open, save, etc)
│       ├── edit_commands.dart         # Edit operations (copy, paste, etc)
│       ├── view_commands.dart         # View management (split, zoom, etc)
│       ├── terminal_commands.dart     # Terminal specific commands
│       └── workspace_commands.dart    # Workspace operations
│
├── events/                            # Event system
│   ├── event_bus.dart                 # Central event dispatcher
│   ├── app_events.dart                # Application-wide events
│   ├── file_events.dart              # File system events
│   ├── ui_events.dart                # UI interaction events
│   └── content_events.dart           # Content provider events
│
├── data/                              # Data layer
│   ├── repositories/
│   │   ├── file_repository.dart       # File system operations
│   │   ├── settings_repository.dart   # Settings persistence
│   │   ├── workspace_repository.dart  # Project/workspace management
│   │   └── recent_files_repository.dart # Recent files tracking
│   ├── models/
│   │   ├── file_model.dart           # File system entities
│   │   ├── workspace_model.dart      # Workspace structure
│   │   ├── settings_model.dart       # Configuration models
│   │   └── session_model.dart        # Session persistence
│   └── storage/
│       ├── local_storage.dart        # Local file storage
│       ├── preferences_storage.dart  # User preferences storage
│       └── cache_manager.dart        # Application cache
│
└── utils/                             # Utility functions
    ├── extensions/
    │   ├── string_extensions.dart     # String utility extensions
    │   ├── widget_extensions.dart     # Widget utility extensions
    │   └── color_extensions.dart      # Color manipulation
    ├── helpers/
    │   ├── file_utils.dart           # File operation helpers
    │   ├── platform_utils.dart      # Platform-specific utilities
    │   ├── validation_utils.dart    # Input validation
    │   └── formatting_utils.dart    # Text and data formatting
    └── constants/
        ├── app_constants.dart        # Application constants
        ├── theme_constants.dart      # Theme-related constants
        └── keyboard_shortcuts.dart   # Default keyboard shortcuts
```

## Key Components Deep Dive

### 1. Plugin System

#### Plugin Manager
```dart
abstract class PluginInterface {
  String get id;
  String get name;
  String get version;
  List<String> get dependencies;
  
  Future<void> initialize();
  Future<void> dispose();
}

class PluginManager {
  static final Map<String, PluginInterface> _plugins = {};
  
  static void register<T extends PluginInterface>(T plugin) {
    _plugins[plugin.id] = plugin;
  }
  
  static T? get<T extends PluginInterface>(String id) {
    return _plugins[id] as T?;
  }
}
```

#### Content Provider Interface
```dart
abstract class ContentProvider {
  String get providerId;
  String get displayName;
  IconData get icon;
  List<String> get supportedFileExtensions;
  
  Widget buildContent(BuildContext context, TabModel tab);
  bool canHandle(String filePath);
  Future<void> saveContent(TabModel tab);
  void dispose(TabModel tab);
}
```

### 2. Command System

#### Command Pattern Implementation
```dart
abstract class Command {
  String get id;
  String get title;
  String? get description;
  List<KeyBinding>? get keyBindings;
  bool get enabled;
  
  Future<void> execute(CommandContext context);
}

class CommandRegistry {
  static final Map<String, Command> _commands = {};
  
  static void register(Command command) {
    _commands[command.id] = command;
  }
  
  static Future<void> execute(String commandId, [CommandContext? context]) {
    final command = _commands[commandId];
    if (command?.enabled ?? false) {
      await command!.execute(context ?? CommandContext.empty());
    }
  }
}
```

### 3. Event System

#### Event Bus Implementation
```dart
class EventBus {
  static final StreamController<AppEvent> _controller = 
      StreamController<AppEvent>.broadcast();
  
  static Stream<T> on<T extends AppEvent>() {
    return _controller.stream.where((event) => event is T).cast<T>();
  }
  
  static void fire(AppEvent event) {
    _controller.add(event);
  }
}

abstract class AppEvent {
  final DateTime timestamp = DateTime.now();
}

class TabCreatedEvent extends AppEvent {
  final TabModel tab;
  TabCreatedEvent(this.tab);
}
```

### 4. State Management

#### Riverpod Providers Structure
```dart
// Global app state
final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>(
  (ref) => AppStateNotifier(ref),
);

// Layout state for UI panels
final layoutProvider = StateNotifierProvider<LayoutNotifier, LayoutState>(
  (ref) => LayoutNotifier(),
);

// Tab management state
final tabsProvider = StateNotifierProvider<TabsNotifier, TabsState>(
  (ref) => TabsNotifier(ref),
);

// Content provider registry
final contentProviderRegistry = Provider<ContentProviderRegistry>(
  (ref) => ContentProviderRegistry(),
);
```

## Implementation Phases

### Phase 1: Core Architecture Foundation
**Duration**: 1-2 weeks
**Focus**: Establish architectural foundations

#### Deliverables:
1. **Service Locator & DI Container**
   - Implement dependency injection system
   - Create service registration and resolution
   - Add lifecycle management for services

2. **Plugin System Core**
   - Create plugin interface and manager
   - Implement content provider abstraction
   - Add plugin registration and discovery

3. **Event System**
   - Build event bus for decoupled communication
   - Define core event types
   - Integrate with existing state management

4. **Command System Foundation**
   - Create command interface and registry
   - Implement basic command execution
   - Add keyboard shortcut binding

#### Migration Tasks:
- Refactor existing tabs to use content provider pattern
- Move state management to new provider structure
- Integrate existing components with service locator

### Phase 2: Terminal Enhancement
**Duration**: 2-3 weeks  
**Focus**: Robust terminal functionality

#### Deliverables:
1. **Terminal Service Architecture**
   - Abstract terminal interface for multiple backends
   - SSH terminal with key-based authentication
   - Local terminal with proper shell integration
   - WSL terminal support (Windows)

2. **Terminal Content Provider**
   - Implement terminal as pluggable content provider
   - Add terminal theming and customization
   - Multi-session management
   - Terminal history and search

3. **Advanced Terminal Features**
   - Split terminal support within tabs
   - Terminal profiles and quick switching
   - Copy/paste enhancements
   - Terminal links and clickable paths

### Phase 3: Markdown Provider
**Duration**: 2-3 weeks
**Focus**: Rich markdown editing and preview

#### Deliverables:
1. **Markdown Content Provider**
   - Live markdown preview with sync scrolling
   - Syntax highlighting for code blocks
   - Math equation rendering (KaTeX/MathJax)
   - Mermaid diagram support

2. **Editor Integration**
   - Split view (editor + preview)
   - Real-time collaboration preparation
   - File linking and cross-references
   - Table editing assistance

3. **Advanced Markdown Features**
   - Custom markdown extensions
   - Export to HTML/PDF
   - Image paste and management
   - Outline view integration

### Phase 4: Extensibility & Polish
**Duration**: 2-3 weeks
**Focus**: User customization and workflow optimization

#### Deliverables:
1. **Settings & Preferences System**
   - Comprehensive settings UI
   - Theme customization interface
   - Keyboard shortcut editor
   - Plugin management UI

2. **File Explorer & Workspace**
   - Tree view file explorer
   - Multi-root workspace support
   - File search and filtering
   - Git integration basics

3. **Advanced UI Features**
   - Command palette with fuzzy search
   - Minimap for large files
   - Breadcrumb navigation
   - Advanced panel management

## Performance Considerations

### Memory Management
- **Lazy Loading**: Content providers load only when needed
- **Tab Virtualization**: Render only visible tabs
- **Resource Cleanup**: Proper disposal of resources when tabs close
- **Cache Management**: Intelligent caching of frequently accessed content

### Rendering Optimization
- **Widget Recycling**: Reuse widgets where possible
- **Differential Updates**: Only rebuild changed components
- **Background Processing**: Move heavy operations off UI thread
- **Platform Optimization**: Leverage platform-specific optimizations

### State Management Efficiency
- **Selective Providers**: Granular state providers to minimize rebuilds
- **State Normalization**: Avoid deeply nested state structures
- **Memoization**: Cache expensive computations
- **Debouncing**: Rate limit rapid state updates

## Testing Strategy

### Unit Testing
- **Service Layer**: Test business logic in isolation
- **Content Providers**: Mock external dependencies
- **Command System**: Verify command execution and side effects
- **State Management**: Test state transitions and edge cases

### Integration Testing
- **Plugin System**: Test plugin loading and communication
- **Event System**: Verify event flow and handling
- **File Operations**: Test file system interactions
- **Cross-Platform**: Validate behavior across platforms

### Widget Testing
- **UI Components**: Test widget behavior and interactions
- **Layout System**: Verify responsive design
- **Theme System**: Test theme switching and customization
- **Accessibility**: Ensure proper accessibility support

## Security Considerations

### SSH Security
- **Key Management**: Secure storage of SSH keys
- **Connection Validation**: Verify host keys and certificates
- **Credential Protection**: Encrypt stored credentials
- **Session Isolation**: Isolate SSH sessions from main application

### File System Security
- **Path Validation**: Prevent directory traversal attacks
- **Permission Checks**: Respect file system permissions
- **Sandbox Compliance**: Follow platform security guidelines
- **Sensitive Data**: Avoid logging sensitive information

### Extension Security
- **Plugin Sandboxing**: Limit plugin capabilities
- **Code Signing**: Verify plugin authenticity
- **Permission System**: Control plugin access to resources
- **Security Auditing**: Log security-relevant events

## Conclusion

This architecture provides a solid foundation for building a powerful, extensible desktop application that can evolve with user needs. The plugin system enables community contributions, while the command system provides workflow customization. The clean separation of concerns ensures maintainability, and the event-driven architecture supports complex feature interactions.

The phased implementation approach allows for incremental delivery of value while building toward the full vision of a comprehensive development environment.