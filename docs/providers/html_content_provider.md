# HTML Content Provider

## Overview

The HTML Content Provider enables viewing HTML files and web content within ViloTerm using Flutter's WebView component. It provides a browser-like experience with navigation controls, URL bar, and error handling.

## Features

- **HTML File Viewing**: Open and display local HTML files
- **Web Navigation**: Browse web URLs with full JavaScript support
- **Navigation History**: Back/forward navigation with history management
- **Search Functionality**: Search within HTML content
- **State Persistence**: Save and restore navigation state
- **Error Handling**: Graceful error recovery with retry options
- **Performance Optimization**: Controller caching and reload throttling

## Architecture

### Provider Class: `HtmlContentProvider`

The main provider class extends `ContentProvider` and implements the plugin interface:

```dart
class HtmlContentProvider extends ContentProvider {
  // WebView controller management
  final Map<String, WebViewController> _controllers = {};
  
  // Throttling for reload operations
  final Map<String, DateTime> _lastReloadTimes = {};
  static const Duration _reloadThrottle = Duration(seconds: 1);
}
```

### Widget Class: `HtmlContentWidget`

The UI component that displays HTML content with navigation controls:

```dart
class HtmlContentWidget extends StatefulWidget {
  final TabModel tab;
  final HtmlContentProvider provider;
  // Optional callbacks for custom behavior
}
```

## Usage

### Basic Usage

```dart
// Create provider instance
final htmlProvider = HtmlContentProvider();

// Initialize provider
await htmlProvider.initialize();

// Create a tab for an HTML file
final tab = await htmlProvider.createTabForFile('/path/to/file.html');

// Build the content widget
final widget = htmlProvider.buildContent(context, tab);
```

### Navigation

```dart
// Navigate to a URL
await htmlProvider.navigateToUrl(tab, 'https://example.com');

// Load HTML string directly
await htmlProvider.loadHtmlString(tab, '<html><body>Content</body></html>');

// Load local file
await htmlProvider.loadLocalFile(tab, '/path/to/file.html');

// Navigation controls
if (htmlProvider.canGoBack(tab)) {
  await htmlProvider.goBack(tab);
}

if (htmlProvider.canGoForward(tab)) {
  await htmlProvider.goForward(tab);
}

// Reload current page
await htmlProvider.reload(tab);
```

### Search

```dart
// Search within HTML content
final results = await htmlProvider.search(
  tab,
  'search query',
  SearchOptions(
    caseSensitive: false,
    wholeWord: false,
  ),
);

for (final result in results) {
  print('Found at line ${result.line}: ${result.matchedText}');
}
```

### State Management

```dart
// Serialize state for persistence
final state = await htmlProvider.serializeState(tab);

// Restore state later
await htmlProvider.restoreState(newTab, state);
```

## File Associations

The provider handles the following file types:
- `.html` - Standard HTML files
- `.htm` - Alternative HTML extension

MIME types supported:
- `text/html`
- `application/xhtml+xml`

## Capabilities

The HTML Content Provider has the following capabilities:

| Capability | Supported | Description |
|------------|-----------|-------------|
| Editable | ❌ | HTML content is read-only |
| Saveable | ❌ | Cannot save modifications |
| Reloadable | ✅ | Can reload current content |
| Searchable | ✅ | Full text search support |
| Printable | ✅ | Can print HTML content |
| Context Menu | ✅ | Supports context menu actions |

## Performance Considerations

### Controller Caching

WebView controllers are cached per tab to avoid recreation overhead:
- Controllers persist for the lifetime of the tab
- Disposed when tab is closed or provider is disposed
- Reused when switching between tabs

### Reload Throttling

Reload operations are throttled to prevent excessive reloading:
- Minimum 1 second between reload requests
- Prevents UI freezing from rapid reload attempts
- Maintains smooth user experience

### History Management

Navigation history is managed with size limits:
- Maximum 100 entries per tab
- Oldest entries removed when limit exceeded
- Prevents memory issues with long browsing sessions

## Error Handling

The provider includes comprehensive error handling:

### Invalid URLs
- Automatically adds `https://` protocol if missing
- Validates URL format before navigation
- Shows error message for malformed URLs

### File Loading Errors
- Graceful handling of missing files
- Clear error messages with retry option
- Fallback to welcome page on critical errors

### WebView Errors
- Captures and displays WebResourceError details
- Provides retry mechanism for failed loads
- Maintains navigation state during errors

## Testing

### Unit Tests

Located in `test/unit/providers/html_content_provider_test.dart`:
- Provider identification and metadata
- File association handling
- Navigation functionality
- Search implementation
- State serialization/restoration
- Controller management

### Widget Tests

Located in `test/unit/widgets/html_content_widget_test.dart`:
- UI component rendering
- Navigation button interactions
- URL bar functionality
- Error state display
- Loading indicators
- Theme compatibility

### Integration Tests

Located in `test/integration/html_provider_integration_test.dart`:
- Plugin registration and discovery
- Full navigation workflow
- File loading integration
- State persistence across sessions
- Performance benchmarks
- Multi-tab handling

## Configuration

### WebView Settings

The provider configures WebView with:
- **JavaScript Mode**: Unrestricted (full JavaScript support)
- **Navigation Delegate**: Custom handlers for page events
- **Platform**: Auto-initialized on first use

### Welcome Page

A default welcome page is shown for new tabs:
- Dark theme compatible
- Lists available features
- Provides usage instructions
- Responsive design

## Migration from Legacy Implementation

The HTML Content Provider replaces the previous `HtmlViewerTab` widget with a plugin-based architecture:

### Key Changes

1. **Plugin Architecture**: Now implements the ContentProvider interface
2. **State Management**: Centralized state in TabModel metadata
3. **Controller Caching**: Improved performance with controller reuse
4. **Error Handling**: Enhanced error recovery mechanisms
5. **Search Support**: Added full-text search capabilities
6. **Navigation History**: Proper history stack management

### Migration Steps

1. Remove old `HtmlViewerTab` imports
2. Register `HtmlContentProvider` with PluginManager
3. Update tab creation to use provider methods
4. Replace direct WebView usage with provider widget

## API Reference

### HtmlContentProvider

#### Properties
- `providerId`: Returns 'html'
- `displayName`: Returns 'HTML Viewer'
- `icon`: Returns Icons.html
- `capabilities`: Returns content capabilities
- `isInitialized`: Check initialization status
- `isDisposed`: Check disposal status

#### Methods
- `initialize()`: Initialize the provider
- `dispose()`: Clean up resources
- `canHandle(path)`: Check if file is supported
- `createTabForFile(path)`: Create tab for HTML file
- `buildContent(context, tab)`: Build content widget
- `navigateToUrl(tab, url)`: Navigate to URL
- `loadHtmlString(tab, html)`: Load HTML string
- `loadLocalFile(tab, path)`: Load local file
- `goBack(tab)`: Navigate back
- `goForward(tab)`: Navigate forward
- `reload(tab)`: Reload current page
- `search(tab, query, options)`: Search content
- `serializeState(tab)`: Serialize tab state
- `restoreState(tab, state)`: Restore tab state

### HtmlContentWidget

#### Properties
- `tab`: The TabModel to display
- `provider`: The HtmlContentProvider instance
- `onNavigateBack`: Optional back navigation callback
- `onNavigateForward`: Optional forward navigation callback
- `onRefresh`: Optional refresh callback
- `onHome`: Optional home callback
- `onOpenFile`: Optional file open callback
- `onRetry`: Optional retry callback
- `onUrlSubmitted`: Optional URL submission callback

## Future Enhancements

Planned improvements for the HTML Content Provider:

1. **Developer Tools**: Integration with Chrome DevTools
2. **Download Manager**: Handle file downloads from web pages
3. **Custom Themes**: User-defined color schemes for web content
4. **Bookmarks**: Save and manage favorite URLs
5. **Print Preview**: Enhanced print functionality with preview
6. **PDF Export**: Export HTML content to PDF format
7. **Find in Page**: In-page search with highlighting
8. **Zoom Controls**: Page zoom functionality
9. **Cookie Management**: Control and clear cookies
10. **Cache Management**: Clear WebView cache on demand