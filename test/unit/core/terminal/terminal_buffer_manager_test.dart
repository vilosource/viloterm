import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/terminal/terminal_buffer_manager.dart';

void main() {
  group('TerminalBufferManager', () {
    late TerminalBufferManager bufferManager;

    setUp(() {
      bufferManager = TerminalBufferManager(
        maxLines: 100,
        maxLineLength: 80,
      );
    });

    group('Basic Operations', () {
      test('should add lines to buffer', () {
        bufferManager.addLine('Line 1');
        bufferManager.addLine('Line 2');
        bufferManager.addLine('Line 3');

        expect(bufferManager.length, 3);
        expect(bufferManager.getAllLines()[0].text, 'Line 1');
        expect(bufferManager.getAllLines()[1].text, 'Line 2');
        expect(bufferManager.getAllLines()[2].text, 'Line 3');
      });

      test('should handle multi-line text', () {
        bufferManager.addText('Line 1\nLine 2\nLine 3');

        expect(bufferManager.length, 3);
        expect(bufferManager.getAllLines()[0].text, 'Line 1');
        expect(bufferManager.getAllLines()[1].text, 'Line 2');
        expect(bufferManager.getAllLines()[2].text, 'Line 3');
      });

      test('should truncate long lines', () {
        final longLine = 'a' * 100;
        bufferManager.addLine(longLine);

        expect(bufferManager.getAllLines()[0].text.length, 80);
      });

      test('should clear buffer', () {
        bufferManager.addLine('Line 1');
        bufferManager.addLine('Line 2');
        bufferManager.clear();

        expect(bufferManager.isEmpty, true);
        expect(bufferManager.length, 0);
      });
    });

    group('Circular Buffer', () {
      test('should maintain max lines limit', () {
        for (int i = 0; i < 150; i++) {
          bufferManager.addLine('Line $i');
        }

        expect(bufferManager.length, 100);
        // First 50 lines should be dropped
        expect(bufferManager.getAllLines()[0].text, 'Line 50');
        expect(bufferManager.getAllLines()[99].text, 'Line 149');
      });

      test('should preserve line numbers', () {
        for (int i = 0; i < 150; i++) {
          bufferManager.addLine('Line $i');
        }

        final lines = bufferManager.getAllLines();
        expect(lines[0].lineNumber, 50);
        expect(lines[99].lineNumber, 149);
      });
    });

    group('Virtual Scrolling', () {
      setUp(() {
        for (int i = 0; i < 100; i++) {
          bufferManager.addLine('Line $i');
        }
        bufferManager.setViewportSize(20);
      });

      test('should return viewport lines', () {
        final viewport = bufferManager.getViewportLines();
        
        expect(viewport.length, 20);
        expect(viewport[0].text, 'Line 0');
        expect(viewport[19].text, 'Line 19');
      });

      test('should scroll viewport', () {
        bufferManager.scrollViewport(10);
        final viewport = bufferManager.getViewportLines();
        
        expect(viewport[0].text, 'Line 10');
        expect(viewport[19].text, 'Line 29');
      });

      test('should scroll to specific line', () {
        bufferManager.scrollToLine(50);
        final viewport = bufferManager.getViewportLines();
        
        // Line 50 should be centered in viewport
        expect(viewport.any((line) => line.lineNumber == 50), true);
      });

      test('should track scroll position', () {
        expect(bufferManager.scrollPosition, 0.0);
        
        bufferManager.scrollViewport(50);
        expect(bufferManager.scrollPosition, 0.5);
        
        bufferManager.scrollViewport(30);
        expect(bufferManager.scrollPosition, 0.8);
      });

      test('should detect if at bottom', () {
        expect(bufferManager.isAtBottom, false);
        
        bufferManager.scrollViewport(80);
        expect(bufferManager.isAtBottom, true);
      });
    });

    group('Search', () {
      setUp(() {
        bufferManager.addLine('Hello world');
        bufferManager.addLine('This is a test');
        bufferManager.addLine('Hello again');
        bufferManager.addLine('Another test line');
        bufferManager.addLine('HELLO in caps');
      });

      test('should find matches case-insensitive', () {
        final matches = bufferManager.search('hello', caseSensitive: false);
        
        expect(matches.length, 3);
        expect(matches[0].lineNumber, 0);
        expect(matches[1].lineNumber, 2);
        expect(matches[2].lineNumber, 4);
      });

      test('should find matches case-sensitive', () {
        final matches = bufferManager.search('Hello', caseSensitive: true);
        
        expect(matches.length, 2);
        expect(matches[0].lineNumber, 0);
        expect(matches[1].lineNumber, 2);
      });

      test('should find multiple matches in same line', () {
        bufferManager.clear();
        bufferManager.addLine('test test test');
        
        final matches = bufferManager.search('test');
        
        expect(matches.length, 3);
        expect(matches[0].columnStart, 0);
        expect(matches[1].columnStart, 5);
        expect(matches[2].columnStart, 10);
      });

      test('should cache search results', () {
        // First search
        final matches1 = bufferManager.search('test');
        expect(matches1.length, 2);
        
        // Second search (should use cache)
        final matches2 = bufferManager.search('test');
        expect(matches2, matches1);
        
        // Check cache statistics
        final stats = bufferManager.getStatistics();
        expect(stats.cacheSize, 1);
      });

      test('should clear cache when buffer changes', () {
        bufferManager.search('test');
        expect(bufferManager.getStatistics().cacheSize, 1);
        
        bufferManager.addLine('New line');
        expect(bufferManager.getStatistics().cacheSize, 0);
      });
    });

    group('Line Attributes', () {
      test('should apply normal attributes', () {
        bufferManager.addLine('Normal line', 
          attributes: LineAttributes.normal());
        
        final line = bufferManager.getAllLines()[0];
        expect(line.attributes.bold, false);
        expect(line.attributes.foregroundColor, null);
      });

      test('should apply error attributes', () {
        bufferManager.addLine('Error line', 
          attributes: LineAttributes.error());
        
        final line = bufferManager.getAllLines()[0];
        expect(line.attributes.bold, true);
        expect(line.attributes.foregroundColor, 196); // Red
      });

      test('should convert to ANSI', () {
        bufferManager.addLine('Colored line',
          attributes: const LineAttributes(
            bold: true,
            foregroundColor: 31,
          ));
        
        final line = bufferManager.getAllLines()[0];
        final ansi = line.toANSI();
        
        expect(ansi, contains('\x1B['));
        expect(ansi, contains('m'));
        expect(ansi, contains('Colored line'));
      });
    });

    group('Statistics', () {
      test('should track total lines added', () {
        for (int i = 0; i < 150; i++) {
          bufferManager.addLine('Line $i');
        }
        
        final stats = bufferManager.getStatistics();
        expect(stats.totalLinesAdded, 150);
        expect(stats.currentLines, 100);
      });

      test('should track bytes processed', () {
        bufferManager.addLine('12345'); // 5 bytes
        bufferManager.addLine('1234567890'); // 10 bytes
        
        final stats = bufferManager.getStatistics();
        expect(stats.totalBytesProcessed, 15);
      });

      test('should format bytes correctly', () {
        bufferManager.addLine('a' * 1000); // 1000 bytes
        
        var stats = bufferManager.getStatistics();
        expect(stats.formattedBytes, contains('B'));
        
        for (int i = 0; i < 100; i++) {
          bufferManager.addLine('a' * 1000); // 100KB total
        }
        
        stats = bufferManager.getStatistics();
        expect(stats.formattedBytes, contains('KB'));
      });

      test('should calculate memory usage percent', () {
        for (int i = 0; i < 50; i++) {
          bufferManager.addLine('Line $i');
        }
        
        final stats = bufferManager.getStatistics();
        expect(stats.memoryUsagePercent, 50.0);
      });
    });

    group('Export', () {
      setUp(() {
        bufferManager.addLine('Line 1');
        bufferManager.addLine('Line 2');
        bufferManager.addLine('Line 3');
      });

      test('should export as plain text', () {
        final text = bufferManager.exportAsText();
        
        expect(text, 'Line 1\nLine 2\nLine 3');
      });

      test('should export with ANSI codes', () {
        bufferManager.clear();
        bufferManager.addLine('Error',
          attributes: LineAttributes.error());
        bufferManager.addLine('Normal',
          attributes: LineAttributes.normal());
        
        final ansi = bufferManager.exportWithANSI();
        
        expect(ansi, contains('\x1B['));
        expect(ansi, contains('Error'));
        expect(ansi, contains('Normal'));
      });
    });
  });

  group('CircularBuffer', () {
    test('should handle capacity correctly', () {
      final buffer = CircularBuffer<int>(5);
      
      for (int i = 0; i < 10; i++) {
        buffer.add(i);
      }
      
      expect(buffer.length, 5);
      expect(buffer[0], 5);
      expect(buffer[4], 9);
    });

    test('should convert to list correctly', () {
      final buffer = CircularBuffer<String>(3);
      
      buffer.add('a');
      buffer.add('b');
      buffer.add('c');
      buffer.add('d');
      
      final list = buffer.toList();
      expect(list, ['b', 'c', 'd']);
    });

    test('should handle range operations', () {
      final buffer = CircularBuffer<int>(5);
      
      for (int i = 0; i < 5; i++) {
        buffer.add(i);
      }
      
      final range = buffer.getRange(1, 4);
      expect(range.toList(), [1, 2, 3]);
    });

    test('should throw on invalid index', () {
      final buffer = CircularBuffer<int>(5);
      buffer.add(1);
      
      expect(() => buffer[-1], throwsRangeError);
      expect(() => buffer[5], throwsRangeError);
    });
  });
}