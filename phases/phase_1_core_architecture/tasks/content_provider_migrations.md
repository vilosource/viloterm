# P1T008-P1T010: Content Provider Migrations

## Task Overview

**Task IDs**: P1T008, P1T009, P1T010  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T004 (Content Provider Base Classes)  
**Estimated Hours**: 8h (Welcome) + 10h (HTML) + 12h (Terminal) = 30h total  
**Priority**: High  
**Status**: NEW

## Objective

Migrate the existing Welcome, HTML, and Terminal content providers to use the new plugin-based content provider architecture, ensuring backward compatibility while leveraging the new extensibility features.

## Architecture Alignment

These migrations support the architecture by:
- Demonstrating the content provider pattern
- Validating the base class design
- Providing reference implementations
- Ensuring core functionality works with new architecture

## Individual Task Breakdown

### P1T008: Migrate Welcome Content Provider (8 hours)

**Requirements**:
- Display welcome screen with recent files
- Quick actions and shortcuts
- Extension recommendations
- Getting started guides

**Key Features**:
- Static content rendering
- Action button integration
- Theme-aware styling
- Responsive layout

### P1T009: Migrate HTML Content Provider (10 hours)

**Requirements**:
- WebView integration for HTML content
- JavaScript execution control
- External link handling
- Print support

**Key Features**:
- WebView state management
- Navigation controls
- Security sandboxing
- Content scaling

### P1T010: Migrate Terminal Content Provider (12 hours)

**Requirements**:
- Terminal emulator integration
- SSH connection support
- Multiple terminal sessions
- Command history

**Key Features**:
- PTY process management
- ANSI color support
- Keyboard input handling
- Session persistence

## API Design

### Welcome Content Provider

```dart
// lib/content_providers/welcome/welcome_provider.dart
class WelcomeContentProvider extends StatefulContentProvider<WelcomeState, WelcomeController> {
  @override
  String get providerId => 'viloterm.welcome';
  
  @override
  String get displayName => 'Welcome';
  
  @override
  IconData get icon => Icons.home;
  
  @override
  List<String> get supportedFileExtensions => [];
  
  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
    editable: false,
    searchable: false,
    printable: false,
    saveable: false,
    reloadable: true,
    hasContextMenu: false,
    supportsSplitView: false,
  );
  
  @override
  WelcomeController createController(TabModel tab) {
    return WelcomeController(tab);
  }
  
  @override
  Widget buildContentWithController(
    BuildContext context,
    TabModel tab,
    WelcomeController controller,
  ) {
    return WelcomeView(controller: controller);
  }
  
  @override
  bool canHandle(String filePath) => false;
  
  @override
  Future<TabModel> createTabForFile(String filePath) {
    throw UnsupportedError('Welcome provider does not handle files');
  }
}

// lib/content_providers/welcome/welcome_controller.dart
class WelcomeController extends ContentController<WelcomeState> {
  final _recentFiles = <RecentFile>[];
  final _quickActions = <QuickAction>[];
  
  WelcomeController(TabModel tab) : super(tab) {
    _loadRecentFiles();
    _loadQuickActions();
  }
  
  @override
  WelcomeState get content => WelcomeState(
    recentFiles: _recentFiles,
    quickActions: _quickActions,
    tips: _getDailyTips(),
  );
  
  Future<void> openRecentFile(RecentFile file) async {
    final commandManager = ServiceLocator.get<ICommandService>();
    await commandManager.executeCommand(
      'file.open',
      parameters: {'path': file.path},
    );
  }
  
  Future<void> executeQuickAction(QuickAction action) async {
    final commandManager = ServiceLocator.get<ICommandService>();
    await commandManager.executeCommand(action.commandId);
  }
  
  @override
  Future<void> reload() async {
    await _loadRecentFiles();
    _notifyContentChanged();
  }
}
```

### HTML Content Provider

```dart
// lib/content_providers/html/html_provider.dart
class HtmlContentProvider extends StatefulContentProvider<HtmlContent, HtmlController> {
  @override
  String get providerId => 'viloterm.html';
  
  @override
  String get displayName => 'HTML Viewer';
  
  @override
  IconData get icon => Icons.language;
  
  @override
  List<String> get supportedFileExtensions => ['.html', '.htm', '.xhtml'];
  
  @override
  List<String> get supportedMimeTypes => ['text/html', 'application/xhtml+xml'];
  
  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
    editable: false,
    searchable: true,
    printable: true,
    saveable: false,
    reloadable: true,
    hasContextMenu: true,
    supportsSplitView: true,
  );
  
  @override
  HtmlController createController(TabModel tab) {
    return HtmlController(tab);
  }
  
  @override
  Widget buildContentWithController(
    BuildContext context,
    TabModel tab,
    HtmlController controller,
  ) {
    return HtmlView(controller: controller);
  }
  
  @override
  bool canHandle(String filePath) {
    return supportedFileExtensions.any((ext) => filePath.endsWith(ext));
  }
}

// lib/content_providers/html/html_controller.dart
class HtmlController extends ContentController<HtmlContent> {
  WebViewController? _webViewController;
  String _currentUrl = '';
  String _htmlContent = '';
  bool _isLoading = true;
  
  HtmlController(TabModel tab) : super(tab) {
    if (tab.metadata['filePath'] != null) {
      _loadFile(tab.metadata['filePath']);
    } else if (tab.metadata['url'] != null) {
      _loadUrl(tab.metadata['url']);
    }
  }
  
  @override
  HtmlContent get content => HtmlContent(
    url: _currentUrl,
    htmlContent: _htmlContent,
    isLoading: _isLoading,
  );
  
  Future<void> _loadFile(String filePath) async {
    setState(ContentState(status: ContentStatus.loading));
    
    try {
      final file = File(filePath);
      _htmlContent = await file.readAsString();
      _currentUrl = 'file://$filePath';
      
      await _webViewController?.loadHtmlString(_htmlContent);
      
      setState(ContentState(status: ContentStatus.ready));
    } catch (e) {
      setState(ContentState(
        status: ContentStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
  
  Future<void> navigateBack() async {
    if (await _webViewController?.canGoBack() ?? false) {
      await _webViewController?.goBack();
    }
  }
  
  Future<void> navigateForward() async {
    if (await _webViewController?.canGoForward() ?? false) {
      await _webViewController?.goForward();
    }
  }
  
  @override
  Future<void> reload() async {
    await _webViewController?.reload();
  }
  
  Future<void> print() async {
    // Implement print functionality
    await _webViewController?.runJavascript('window.print()');
  }
}
```

### Terminal Content Provider

```dart
// lib/content_providers/terminal/terminal_provider.dart
class TerminalContentProvider extends StatefulContentProvider<TerminalSession, TerminalController> {
  @override
  String get providerId => 'viloterm.terminal';
  
  @override
  String get displayName => 'Terminal';
  
  @override
  IconData get icon => Icons.terminal;
  
  @override
  List<String> get supportedFileExtensions => ['.sh', '.bash', '.zsh'];
  
  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
    editable: true,
    searchable: true,
    printable: false,
    saveable: false,
    reloadable: false,
    hasContextMenu: true,
    supportsSplitView: true,
  );
  
  @override
  TerminalController createController(TabModel tab) {
    return TerminalController(tab);
  }
  
  @override
  Widget buildContentWithController(
    BuildContext context,
    TabModel tab,
    TerminalController controller,
  ) {
    return TerminalView(controller: controller);
  }
}

// lib/content_providers/terminal/terminal_controller.dart
class TerminalController extends ContentController<TerminalSession> {
  late final Terminal _terminal;
  PseudoTerminal? _pty;
  SSHClient? _sshClient;
  final _outputBuffer = StringBuffer();
  
  TerminalController(TabModel tab) : super(tab) {
    _terminal = Terminal(
      maxLines: 10000,
      onOutput: _handleOutput,
      onResize: _handleResize,
    );
    
    if (tab.metadata['ssh'] != null) {
      _connectSSH(tab.metadata['ssh']);
    } else {
      _startLocalShell();
    }
  }
  
  @override
  TerminalSession get content => TerminalSession(
    terminal: _terminal,
    isConnected: _pty != null || _sshClient != null,
    sessionType: _sshClient != null ? SessionType.ssh : SessionType.local,
    connectionInfo: _getConnectionInfo(),
  );
  
  Future<void> _startLocalShell() async {
    setState(ContentState(status: ContentStatus.loading));
    
    try {
      _pty = PseudoTerminal.start(
        Platform.environment['SHELL'] ?? '/bin/bash',
        columns: _terminal.viewWidth,
        rows: _terminal.viewHeight,
      );
      
      _pty!.output.listen((data) {
        _terminal.write(data);
      });
      
      setState(ContentState(status: ContentStatus.ready));
    } catch (e) {
      setState(ContentState(
        status: ContentStatus.error,
        errorMessage: 'Failed to start terminal: $e',
      ));
    }
  }
  
  Future<void> _connectSSH(Map<String, dynamic> sshConfig) async {
    setState(ContentState(status: ContentStatus.loading));
    
    try {
      _sshClient = await SSHClient.connect(
        sshConfig['host'],
        port: sshConfig['port'] ?? 22,
        username: sshConfig['username'],
        password: sshConfig['password'],
      );
      
      final session = await _sshClient!.shell(
        pty: SSHPtyConfig(
          width: _terminal.viewWidth,
          height: _terminal.viewHeight,
        ),
      );
      
      session.stdout.listen((data) {
        _terminal.write(utf8.decode(data));
      });
      
      setState(ContentState(status: ContentStatus.ready));
    } catch (e) {
      setState(ContentState(
        status: ContentStatus.error,
        errorMessage: 'SSH connection failed: $e',
      ));
    }
  }
  
  void sendInput(String input) {
    if (_pty != null) {
      _pty!.write(utf8.encode(input));
    } else if (_sshClient != null) {
      // Send to SSH session
    }
  }
  
  @override
  Future<void> dispose() async {
    await _pty?.kill();
    _sshClient?.close();
    await super.dispose();
  }
}
```

## TDD Development Phases

### Phase Breakdown per Provider

#### Welcome Provider (P1T008 - 8 hours)

1. **Analysis & Design** (1 hour)
2. **Test Design** (1.5 hours)
3. **TDD Implementation** (4 hours)
4. **Integration Testing** (1 hour)
5. **Documentation** (0.5 hours)

#### HTML Provider (P1T009 - 10 hours)

1. **Analysis & Design** (1.5 hours)
2. **Test Design** (2 hours)
3. **TDD Implementation** (5 hours)
4. **Integration Testing** (1 hour)
5. **Documentation** (0.5 hours)

#### Terminal Provider (P1T010 - 12 hours)

1. **Analysis & Design** (2 hours)
2. **Test Design** (2.5 hours)
3. **TDD Implementation** (6 hours)
4. **Integration Testing** (1 hour)
5. **Documentation** (0.5 hours)

## TDD Testing Strategy

### Test-First Development Approach

**Welcome Provider Tests** (RED Phase):

```dart
// test/unit/content_providers/welcome_provider_test.dart

group('WelcomeContentProvider', () {
  late WelcomeContentProvider provider;
  late TabModel tab;
  
  setUp(() {
    provider = WelcomeContentProvider();
    tab = TabModel(
      id: 'welcome-tab',
      title: 'Welcome',
      contentType: 'viloterm.welcome',
    );
  });
  
  test('should provide correct metadata', () {
    expect(provider.providerId, equals('viloterm.welcome'));
    expect(provider.displayName, equals('Welcome'));
    expect(provider.icon, equals(Icons.home));
    expect(provider.supportedFileExtensions, isEmpty);
  });
  
  test('should create controller for tab', () {
    final controller = provider.createController(tab);
    
    expect(controller, isA<WelcomeController>());
    expect(controller.tab, equals(tab));
  });
  
  test('should load recent files on initialization', () async {
    final controller = provider.createController(tab);
    await controller.initialize();
    
    final content = controller.content;
    expect(content.recentFiles, isNotEmpty);
  });
  
  test('should execute quick actions', () async {
    final controller = provider.createController(tab);
    final commandManager = MockCommandManager();
    ServiceLocator.registerSingleton<ICommandService>(commandManager);
    
    await controller.executeQuickAction(QuickAction(
      title: 'New File',
      commandId: 'file.new',
    ));
    
    expect(commandManager.lastExecutedCommand, equals('file.new'));
  });
});
```

**HTML Provider Tests** (RED Phase):

```dart
// test/unit/content_providers/html_provider_test.dart

group('HtmlContentProvider', () {
  late HtmlContentProvider provider;
  late TabModel tab;
  
  setUp(() {
    provider = HtmlContentProvider();
    tab = TabModel(
      id: 'html-tab',
      title: 'test.html',
      contentType: 'viloterm.html',
      metadata: {'filePath': '/test/test.html'},
    );
  });
  
  test('should identify supported file types', () {
    expect(provider.canHandle('test.html'), isTrue);
    expect(provider.canHandle('test.htm'), isTrue);
    expect(provider.canHandle('test.xhtml'), isTrue);
    expect(provider.canHandle('test.txt'), isFalse);
  });
  
  test('should load HTML content from file', () async {
    final controller = provider.createController(tab);
    final mockFile = MockFile();
    when(mockFile.readAsString()).thenAnswer(
      (_) async => '<html><body>Test</body></html>',
    );
    
    await controller.initialize();
    
    expect(controller.content.htmlContent, contains('Test'));
    expect(controller.state.status, equals(ContentStatus.ready));
  });
  
  test('should handle navigation', () async {
    final controller = provider.createController(tab);
    final mockWebView = MockWebViewController();
    controller.setWebViewController(mockWebView);
    
    when(mockWebView.canGoBack()).thenAnswer((_) async => true);
    await controller.navigateBack();
    verify(mockWebView.goBack()).called(1);
    
    when(mockWebView.canGoForward()).thenAnswer((_) async => true);
    await controller.navigateForward();
    verify(mockWebView.goForward()).called(1);
  });
});
```

**Terminal Provider Tests** (RED Phase):

```dart
// test/unit/content_providers/terminal_provider_test.dart

group('TerminalContentProvider', () {
  late TerminalContentProvider provider;
  late TabModel tab;
  
  setUp(() {
    provider = TerminalContentProvider();
    tab = TabModel(
      id: 'terminal-tab',
      title: 'Terminal',
      contentType: 'viloterm.terminal',
    );
  });
  
  test('should start local shell', () async {
    final controller = provider.createController(tab);
    final mockPty = MockPseudoTerminal();
    
    await controller.initialize();
    
    expect(controller.content.isConnected, isTrue);
    expect(controller.content.sessionType, equals(SessionType.local));
  });
  
  test('should connect via SSH', () async {
    final sshTab = TabModel(
      id: 'ssh-tab',
      title: 'SSH',
      contentType: 'viloterm.terminal',
      metadata: {
        'ssh': {
          'host': 'example.com',
          'username': 'user',
          'password': 'pass',
        },
      },
    );
    
    final controller = provider.createController(sshTab);
    final mockSSH = MockSSHClient();
    
    await controller.initialize();
    
    expect(controller.content.sessionType, equals(SessionType.ssh));
    expect(controller.content.connectionInfo, contains('example.com'));
  });
  
  test('should handle terminal input/output', () async {
    final controller = provider.createController(tab);
    await controller.initialize();
    
    final outputEvents = <String>[];
    controller.content.terminal.onOutput.listen(outputEvents.add);
    
    controller.sendInput('echo test\n');
    
    await Future.delayed(Duration(milliseconds: 100));
    
    expect(outputEvents.join(), contains('test'));
  });
  
  test('should cleanup on disposal', () async {
    final controller = provider.createController(tab);
    await controller.initialize();
    
    await controller.dispose();
    
    expect(controller.isDisposed, isTrue);
    expect(controller.content.isConnected, isFalse);
  });
});
```

## Acceptance Criteria

### Functional Acceptance Criteria (All Providers)

- [ ] **FAC001**: Successfully migrated to new architecture
- [ ] **FAC002**: All existing functionality preserved
- [ ] **FAC003**: Proper lifecycle management
- [ ] **FAC004**: State persistence and restoration
- [ ] **FAC005**: Error handling and recovery

### Provider-Specific Criteria

#### Welcome Provider
- [ ] Recent files list functional
- [ ] Quick actions execute correctly
- [ ] Tips and guides display

#### HTML Provider
- [ ] WebView renders HTML correctly
- [ ] Navigation controls work
- [ ] Security sandboxing active
- [ ] Print functionality works

#### Terminal Provider
- [ ] Local shell execution works
- [ ] SSH connections functional
- [ ] Input/output handling correct
- [ ] ANSI colors rendered

### Quality Acceptance Criteria

- [ ] **QAC001**: >85% test coverage per provider
- [ ] **QAC002**: No regression in performance
- [ ] **QAC003**: Memory leaks prevented
- [ ] **QAC004**: Documentation complete
- [ ] **QAC005**: Examples for extending

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| WebView compatibility issues | High | Medium | Platform-specific testing |
| Terminal emulation bugs | High | Low | Comprehensive testing |
| SSH connection failures | Medium | Medium | Error handling, retry logic |
| Performance regression | Medium | Low | Benchmarking before/after |

## Dependencies

### Technical Dependencies
- P1T004: Content Provider Base Classes
- Flutter WebView plugin
- xterm.dart for terminal
- dartssh2 for SSH

### Knowledge Dependencies
- Content provider architecture
- WebView integration
- Terminal emulation
- SSH protocol

## Estimated Effort Breakdown

| Provider | Hours | Confidence |
|----------|-------|------------|
| Welcome (P1T008) | 8h | High |
| HTML (P1T009) | 10h | Medium |
| Terminal (P1T010) | 12h | Medium |
| **Total** | **30h** | **Medium** |

## Success Metrics

- All providers successfully migrated
- Zero functionality regression
- <100ms tab switching time
- No memory leaks detected
- Used as reference implementations

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft