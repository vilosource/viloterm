import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/xterm.dart';
import 'package:viloterm/core/terminal/simulated_input_handler.dart';

void main() {
  group('SimulatedTerminalInputHandler', () {
    late Terminal terminal;
    late SimulatedTerminalInputHandler handler;
    late List<String> executedCommands;
    
    setUp(() {
      terminal = Terminal();
      executedCommands = [];
      handler = SimulatedTerminalInputHandler(
        terminal: terminal,
        onCommand: (command) {
          executedCommands.add(command);
        },
      );
    });
    
    test('should handle regular character input', () {
      // Type 'hello'
      final h = TerminalKeyboardEvent(
        key: TerminalKey.keyH,
        shift: false,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      final result = handler.call(h);
      expect(result, equals('h'));
      expect(handler.getCurrentCommand(), equals('h'));
    });
    
    test('should handle enter key and execute command', () {
      // Type 'echo test'
      for (final char in 'echo test'.split('')) {
        final key = _getKeyForChar(char);
        if (key != null) {
          final event = TerminalKeyboardEvent(
            key: key.$1,
            shift: key.$2,
            ctrl: false,
            alt: false,
            state: terminal,
            altBuffer: false,
            platform: TerminalTargetPlatform.linux,
          );
          handler.call(event);
        }
      }
      
      expect(handler.getCurrentCommand(), equals('echo test'));
      
      // Press enter
      final enter = TerminalKeyboardEvent(
        key: TerminalKey.enter,
        shift: false,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      final result = handler.call(enter);
      expect(result, equals('\r\n'));
      expect(executedCommands, contains('echo test'));
      expect(handler.getCurrentCommand(), isEmpty);
    });
    
    test('should handle backspace', () {
      // Type 'test'
      for (final char in 'test'.split('')) {
        final key = _getKeyForChar(char);
        if (key != null) {
          final event = TerminalKeyboardEvent(
            key: key.$1,
            shift: key.$2,
            ctrl: false,
            alt: false,
            state: terminal,
            altBuffer: false,
            platform: TerminalTargetPlatform.linux,
          );
          handler.call(event);
        }
      }
      
      expect(handler.getCurrentCommand(), equals('test'));
      
      // Press backspace
      final backspace = TerminalKeyboardEvent(
        key: TerminalKey.backspace,
        shift: false,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      final result = handler.call(backspace);
      expect(result, equals('\b \b'));
      expect(handler.getCurrentCommand(), equals('tes'));
    });
    
    test('should handle Ctrl+C', () {
      // Type something
      handler.call(TerminalKeyboardEvent(
        key: TerminalKey.keyT,
        shift: false,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      ));
      
      expect(handler.getCurrentCommand(), equals('t'));
      
      // Press Ctrl+C
      final ctrlC = TerminalKeyboardEvent(
        key: TerminalKey.keyC,
        shift: false,
        ctrl: true,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      final result = handler.call(ctrlC);
      expect(result, equals('^C\r\n'));
      expect(handler.getCurrentCommand(), isEmpty);
    });
    
    test('should handle numbers and shift for symbols', () {
      // Type '1'
      var event = TerminalKeyboardEvent(
        key: TerminalKey.digit1,
        shift: false,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      var result = handler.call(event);
      expect(result, equals('1'));
      
      handler.clearCommandBuffer();
      
      // Type '!' (shift+1)
      event = TerminalKeyboardEvent(
        key: TerminalKey.digit1,
        shift: true,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      result = handler.call(event);
      expect(result, equals('!'));
    });
    
    test('should handle special characters', () {
      // Test period
      var event = TerminalKeyboardEvent(
        key: TerminalKey.period,
        shift: false,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      var result = handler.call(event);
      expect(result, equals('.'));
      
      // Test shift+period for '>'
      event = TerminalKeyboardEvent(
        key: TerminalKey.period,
        shift: true,
        ctrl: false,
        alt: false,
        state: terminal,
        altBuffer: false,
        platform: TerminalTargetPlatform.linux,
      );
      
      result = handler.call(event);
      expect(result, equals('>'));
    });
  });
}

// Helper function to get TerminalKey for a character
(TerminalKey, bool)? _getKeyForChar(String char) {
  switch (char.toLowerCase()) {
    case 'a': return (TerminalKey.keyA, char != char.toLowerCase());
    case 'b': return (TerminalKey.keyB, char != char.toLowerCase());
    case 'c': return (TerminalKey.keyC, char != char.toLowerCase());
    case 'd': return (TerminalKey.keyD, char != char.toLowerCase());
    case 'e': return (TerminalKey.keyE, char != char.toLowerCase());
    case 'f': return (TerminalKey.keyF, char != char.toLowerCase());
    case 'g': return (TerminalKey.keyG, char != char.toLowerCase());
    case 'h': return (TerminalKey.keyH, char != char.toLowerCase());
    case 'i': return (TerminalKey.keyI, char != char.toLowerCase());
    case 'j': return (TerminalKey.keyJ, char != char.toLowerCase());
    case 'k': return (TerminalKey.keyK, char != char.toLowerCase());
    case 'l': return (TerminalKey.keyL, char != char.toLowerCase());
    case 'm': return (TerminalKey.keyM, char != char.toLowerCase());
    case 'n': return (TerminalKey.keyN, char != char.toLowerCase());
    case 'o': return (TerminalKey.keyO, char != char.toLowerCase());
    case 'p': return (TerminalKey.keyP, char != char.toLowerCase());
    case 'q': return (TerminalKey.keyQ, char != char.toLowerCase());
    case 'r': return (TerminalKey.keyR, char != char.toLowerCase());
    case 's': return (TerminalKey.keyS, char != char.toLowerCase());
    case 't': return (TerminalKey.keyT, char != char.toLowerCase());
    case 'u': return (TerminalKey.keyU, char != char.toLowerCase());
    case 'v': return (TerminalKey.keyV, char != char.toLowerCase());
    case 'w': return (TerminalKey.keyW, char != char.toLowerCase());
    case 'x': return (TerminalKey.keyX, char != char.toLowerCase());
    case 'y': return (TerminalKey.keyY, char != char.toLowerCase());
    case 'z': return (TerminalKey.keyZ, char != char.toLowerCase());
    case ' ': return (TerminalKey.space, false);
    case '0': return (TerminalKey.digit0, false);
    case '1': return (TerminalKey.digit1, false);
    case '2': return (TerminalKey.digit2, false);
    case '3': return (TerminalKey.digit3, false);
    case '4': return (TerminalKey.digit4, false);
    case '5': return (TerminalKey.digit5, false);
    case '6': return (TerminalKey.digit6, false);
    case '7': return (TerminalKey.digit7, false);
    case '8': return (TerminalKey.digit8, false);
    case '9': return (TerminalKey.digit9, false);
    default: return null;
  }
}