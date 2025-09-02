# Content Providers

Content providers are the core extensibility mechanism for ViloTerm, following the plugin architecture pattern established in the core architecture phase. Each provider handles a specific type of content (terminal, HTML, welcome screen, etc.) and integrates seamlessly with the tab management system.

## Available Providers

1. **Welcome Content Provider** - Application welcome screen with quick actions
2. **HTML Content Provider** - HTML and web content viewer with navigation
3. **Terminal Content Provider** - Terminal emulator with SSH support
4. **Editor Content Provider** - Text editor functionality

## Welcome Content Provider

The Welcome Content Provider displays the application's welcome screen with quick actions and recent files.

### Overview

**Provider ID**: `welcome`  
**Content Type**: `welcome`  
**Location**: `lib/providers/welcome_content_provider.dart`  
**Widget**: `lib/widgets/welcome_content_widget.dart`

### Features

- **Quick Actions**: One-click access to common tasks
  - Open new terminal
  - Create SSH connection
  - Open HTML file
  - Browse folders
  
- **Recent Files**: Display and quick access to recently opened files
  - Automatic caching (5-minute TTL)
  - Type-based icons
  - One-click reopening

- **Responsive Design**: Adapts to different screen sizes
  - Scrollable for small screens
  - Constrained max width for large screens
  - Theme-aware (light/dark mode support)

### Architecture

```
WelcomeContentProvider (ContentProvider)
    ├── Plugin Lifecycle
    │   ├── initialize()
    │   ├── activate()
    │   ├── deactivate()
    │   └── dispose()
    │
    ├── Content Management
    │   ├── buildContent() → WelcomeContentWidget
    │   ├── serializeState()
    │   └── restoreState()
    │
    └── Welcome Actions
        ├── createNewTerminal()
        ├── openSshConnection()
        ├── openHtmlFile()
        ├── openFolder()
        └── getRecentFiles()
```

### Usage Example

```dart
// Register the provider with plugin manager
final welcomeProvider = WelcomeContentProvider();
pluginManager.registerPlugin(welcomeProvider);

// Create a welcome tab
final welcomeTab = TabModel(
  id: 'welcome-1',
  title: 'Welcome',
  contentType: 'welcome',
);

// Build the content widget
final widget = welcomeProvider.buildContent(context, welcomeTab);

// Handle quick actions
final terminalTab = await welcomeProvider.createNewTerminal();
final sshTab = await welcomeProvider.openSshConnection('user@server.com');
```

### Recent Files Caching

The provider implements intelligent caching for recent files to improve performance:

```dart
// Cache configuration
static const _cacheTimeout = Duration(minutes: 5);

// Manual cache clearing when needed
welcomeProvider.clearRecentFilesCache();

// Automatic cache invalidation on dispose
await welcomeProvider.dispose();
```

### State Management

The welcome provider supports state serialization for session persistence:

```dart
// Save state
final state = await welcomeProvider.serializeState(tab);
// Returns: {
//   'timestamp': '2024-01-01T12:00:00',
//   'version': '1.0'
// }

// Restore state
await welcomeProvider.restoreState(tab, state);
```

### Integration Points

1. **Plugin Manager**: Registered as a standard plugin
2. **Tab System**: Creates tabs for different content types
3. **Service Locator**: Will integrate with workspace service for recent files
4. **Event Bus**: Can emit events for tab creation

### Testing

Comprehensive test coverage includes:

- **Unit Tests**: Provider logic and state management
- **Widget Tests**: UI rendering and interactions
- **Integration Tests**: Plugin system integration

Test files:
- `test/unit/providers/welcome_content_provider_test.dart`
- `test/unit/widgets/welcome_content_widget_test.dart`
- `test/integration/welcome_provider_integration_test.dart`

### Future Enhancements

- [ ] Integrate with workspace service for real recent files
- [ ] Add file/folder picker dialogs for actions
- [ ] Support customizable quick actions
- [ ] Add telemetry for usage tracking
- [ ] Implement drag-and-drop for recent files
- [ ] Add keyboard shortcuts for quick actions

### Migration Notes

This provider replaces the legacy `WelcomeTab` widget with a proper content provider architecture:

**Before** (Direct widget):
```dart
WelcomeTab() // Standalone widget
```

**After** (Content provider):
```dart
welcomeProvider.buildContent(context, tab) // Provider-managed content
```

Benefits of migration:
- ✅ Plugin-based architecture
- ✅ State management support
- ✅ Lifecycle management
- ✅ Better testability
- ✅ Extensibility for future features

## HTML Content Provider

The HTML Content Provider enables viewing HTML files and web content with full navigation capabilities.

### Overview

**Provider ID**: `html`  
**Content Type**: `html`  
**Location**: `lib/providers/html_content_provider.dart`  
**Widget**: `lib/widgets/html_content_widget.dart`

### Features

- **Web Navigation**: Full browser-like navigation
  - Back/forward history
  - URL bar with protocol detection
  - Reload with throttling
  - Home page

- **File Support**: Local HTML file viewing
  - `.html` and `.htm` extensions
  - File picker integration
  - Error handling for missing files

- **Search**: Full-text search within HTML content
  - Case-sensitive/insensitive options
  - Result highlighting
  - Line/column reporting

- **Performance**: Optimized for responsiveness
  - WebView controller caching
  - Reload throttling (1 second minimum)
  - History size limits (100 entries max)

### Usage

```dart
// Initialize provider
final htmlProvider = HtmlContentProvider();
await htmlProvider.initialize();

// Open HTML file
final tab = await htmlProvider.createTabForFile('/path/to/file.html');

// Navigate to URL
await htmlProvider.navigateToUrl(tab, 'https://example.com');

// Load HTML string
await htmlProvider.loadHtmlString(tab, '<html><body>Content</body></html>');

// Navigation controls
if (htmlProvider.canGoBack(tab)) {
  await htmlProvider.goBack(tab);
}
```

### WebView Configuration

- **JavaScript**: Fully enabled (unrestricted mode)
- **Navigation Delegate**: Custom page load handlers
- **Error Handling**: Graceful error recovery with retry

### Testing

Complete test coverage across all layers:
- `test/unit/providers/html_content_provider_test.dart`
- `test/unit/widgets/html_content_widget_test.dart`
- `test/integration/html_provider_integration_test.dart`

### Migration from HtmlViewerTab

The HTML Content Provider replaces the legacy `HtmlViewerTab` widget:

**Before**: `HtmlViewerTab(tabId: id, filePath: path)`  
**After**: `htmlProvider.buildContent(context, tab)`

Benefits:
- ✅ Plugin architecture integration
- ✅ Centralized state management
- ✅ Enhanced error handling
- ✅ Search capabilities
- ✅ Better performance with caching

## Terminal Content Provider

The Terminal Content Provider enables terminal emulation with both local and SSH session support.

### Overview

**Provider ID**: `terminal`  
**Content Type**: `terminal`  
**Location**: `lib/providers/terminal_content_provider.dart`  
**Widget**: `lib/widgets/terminal_content_widget.dart`

### Features

- **Local Terminal**: Built-in terminal emulation
  - Command simulation
  - History navigation
  - Welcome message
  - Basic commands (help, clear, echo, etc.)

- **SSH Support**: Remote connection capability
  - Connection validation
  - Status tracking
  - Disconnect/reconnect
  - Session persistence

- **Command History**: Full history management
  - Up/down navigation
  - 100 command limit
  - Duplicate prevention
  - Per-terminal history

- **Performance**: Optimized for responsiveness
  - Terminal instance caching
  - Buffer size limits (10,000 lines)
  - Inactive terminal cleanup (30 min)
  - Activity tracking

### Usage

```dart
// Initialize provider
final terminalProvider = TerminalContentProvider();
await terminalProvider.initialize();

// Create local terminal
final tab = await terminalProvider.createNewTerminalTab();

// Create SSH connection
final sshTab = await terminalProvider.createSSHTab(
  host: '192.168.1.100',
  port: 22,
  username: 'myuser',
);

// Handle commands
await terminalProvider.handleCommand(tab, 'ls -la');

// Clipboard operations
final content = await terminalProvider.copyTerminalContent(tab);
await terminalProvider.pasteToTerminal(tab, 'text');
```

### Built-in Commands

- `help` - Show available commands
- `clear` - Clear terminal screen
- `echo <text>` - Echo text
- `pwd` - Print working directory
- `ls` - List directory contents
- `date` - Show current date/time
- `whoami` - Display current user
- `exit` - Close terminal

### Testing

Complete test coverage:
- `test/unit/providers/terminal_content_provider_test.dart`
- `test/unit/widgets/terminal_content_widget_test.dart`
- `test/integration/terminal_provider_integration_test.dart`

### Migration from TerminalTab

The Terminal Content Provider replaces the legacy `TerminalTab` widget:

**Before**: `TerminalTab(tabId: id, title: title)`  
**After**: `terminalProvider.buildContent(context, tab)`

Benefits:
- ✅ Plugin architecture integration
- ✅ Terminal instance caching
- ✅ Command history management
- ✅ SSH connection support
- ✅ Automatic cleanup of inactive terminals

## Creating New Content Providers

To create a new content provider, follow the welcome provider pattern:

1. **Extend ContentProvider**: Implement all abstract methods
2. **Define Capabilities**: Set what your provider can do
3. **Handle Lifecycle**: Implement initialize/dispose properly
4. **Build Content**: Create your content widget
5. **Add Tests**: Unit, widget, and integration tests

Example template:

```dart
class MyContentProvider extends ContentProvider {
  @override
  String get providerId => 'my-provider';
  
  @override
  String get displayName => 'My Provider';
  
  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
    editable: true,
    saveable: true,
    searchable: true,
  );
  
  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    return MyContentWidget(tab: tab);
  }
  
  // ... implement other required methods
}
```

## Provider Registry

| Provider | Content Type | Status | Description |
|----------|-------------|---------|-------------|
| WelcomeContentProvider | `welcome` | ✅ Complete | Welcome screen with quick actions |
| HtmlContentProvider | `html` | ✅ Complete | HTML and web content viewer |
| TerminalContentProvider | `terminal` | ✅ Complete | Terminal emulator with SSH support |
| FolderContentProvider | `folder` | 📋 Planned | File browser |

## Best Practices

1. **Caching**: Implement caching for expensive operations
2. **Error Handling**: Graceful degradation on failures
3. **Performance**: Use FutureBuilder for async operations
4. **Testing**: Comprehensive test coverage (unit, widget, integration)
5. **Documentation**: Clear inline documentation and examples
6. **State Management**: Support serialization/deserialization
7. **Lifecycle**: Proper resource cleanup in dispose()

## Architecture Decisions

1. **Plugin Pattern**: All providers are plugins for extensibility
2. **Content Capabilities**: Declare what each provider can do
3. **Tab Integration**: Each provider creates appropriate tab models
4. **Service Locator**: Use for dependency injection
5. **Event-Driven**: Emit events for cross-component communication