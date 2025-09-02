# Phase 1 Fix Task List

## Current Status
- **Compilation Errors**: 43+ errors
- **Test Failures**: Multiple tests cannot run due to missing mocks
- **Build Status**: Application fails to build
- **Tasks with Issues**: 8/12 tasks have problems

## Priority 1: Critical Infrastructure Fixes (Must fix first)

### 1.1 Create Missing Mock Files
**Files to create:**
- `test/unit/helpers/mocks/mock_content_providers.dart`
- `test/helpers/mocks/mock_services.dart`

**Classes needed:**
- `MockServiceLocator`
- `MockBuildContext`
- `TestService`
- `MockInitializableService`
- `MockDisposableService`

### 1.2 Fix Event System
**Issues:**
- Events don't extend base `Event` class properly
- AppInitializedEvent, NewFileRequestedEvent, etc. need to extend Event

**Files to fix:**
- `lib/core/services/app_initializer.dart` - Make events extend Event class
- `lib/core/events/event.dart` - Ensure base Event class is properly defined

### 1.3 Fix HTML Content Provider Syntax
**Issues:**
- Missing closing brace for class (line 13)
- Missing Plugin interface implementations

**Files to fix:**
- `lib/providers/html_content_provider.dart`

## Priority 2: Core Service Fixes

### 2.1 Fix AppInitializer Dependencies
**Issues:**
- CommandRegistry constructor needs EventBus parameter
- CommandExecutor constructor needs 3 parameters
- PluginManager missing initialize() method
- registerCommand() method signature mismatch

**Files to fix:**
- `lib/core/services/app_initializer.dart`
- `lib/core/plugins/plugin_manager.dart` - Add initialize() method

### 2.2 Fix Command System Integration
**Issues:**
- CommandRegistry needs EventBus in constructor
- CommandExecutor needs registry, eventBus, undoManager parameters
- registerCommand method signature doesn't match

**Files to fix:**
- `lib/core/commands/command_registry.dart`
- `lib/core/commands/command_executor.dart`

## Priority 3: Content Provider Fixes

### 3.1 Terminal Content Provider
**Issues:**
- Missing Plugin interface implementations (activate, deactivate, dependencies, metadata)
- Terminal class missing clear() method
- TerminalTheme missing searchHitBackground parameter
- String interpolation errors in test (lines 223, 225, 227)

**Files to fix:**
- `lib/providers/terminal_content_provider.dart`
- `test/unit/providers/terminal_content_provider_test.dart`

### 3.2 Welcome Content Provider
**Issues:**
- Missing Plugin interface implementations
- Test compilation errors due to missing mocks

**Files to fix:**
- `lib/providers/welcome_content_provider.dart`

### 3.3 HTML Content Provider Methods
**Issues:**
- Missing methods: loadHtmlString, loadLocalFile, navigateToUrl, etc.
- Missing Plugin interface implementations

**Files to fix:**
- `lib/providers/html_content_provider.dart`

## Priority 4: Test Infrastructure

### 4.1 Create Command System Test
**Missing file:**
- `test/unit/core/commands/command_system_test.dart`

### 4.2 Fix Test Compilation Issues
**Issues:**
- Missing mock imports
- Incorrect string interpolation in terminal tests
- Missing helper methods

## Priority 5: Minor Fixes

### 5.1 Clean Up Warnings
- Remove unused imports in `lib/core/keyboard/key_binding.dart`
- Remove unused import in `lib/core/keyboard/key_sequence.dart`
- Fix unused field `_serviceLocator` in `lib/core/plugins/plugin_manager.dart`

### 5.2 Add const constructors where recommended

## Task Execution Order

1. **Create mock files** (1.1) - Without these, no tests can run
2. **Fix Event system** (1.2) - Core infrastructure needed by everything
3. **Fix HTML provider syntax** (1.3) - Simple syntax fix
4. **Fix AppInitializer** (2.1) - Central initialization
5. **Fix Command system** (2.2) - Used by AppInitializer
6. **Add Plugin interfaces to providers** (3.1, 3.2, 3.3)
7. **Create missing tests** (4.1)
8. **Fix test issues** (4.2)
9. **Clean up warnings** (5.1, 5.2)

## Verification After Each Step

After completing each priority level, run:
```bash
# Check compilation
/home/kuja/flutter/bin/flutter analyze lib/

# Run specific test suite
/home/kuja/flutter/bin/flutter test test/unit/[component]/

# Try to build
/home/kuja/flutter/bin/flutter build linux --debug -t lib/main_v2.dart
```

## Success Criteria

Phase 1 is complete when:
- [ ] All files compile without errors
- [ ] All tests pass
- [ ] Application builds successfully
- [ ] validate_phase1_v2.sh shows 100% completion
- [ ] Can run: `flutter run -d linux -t lib/main_v2.dart`

## Estimated Time
- Priority 1: 30 minutes
- Priority 2: 20 minutes
- Priority 3: 30 minutes
- Priority 4: 20 minutes
- Priority 5: 10 minutes
- **Total: ~2 hours**