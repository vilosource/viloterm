import 'dart:collection';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';

/// Manages terminal buffer with efficient memory usage and virtual scrolling
/// 
/// Provides circular buffer implementation with configurable size limits,
/// efficient search, and rendering optimizations for large outputs.
class TerminalBufferManager {
  final int maxLines;
  final int maxLineLength;
  final bool enableVirtualScrolling;
  
  // Circular buffer for efficient memory usage
  late final CircularBuffer<TerminalLine> _buffer;
  
  // Search cache for performance
  final Map<String, List<BufferMatch>> _searchCache = {};
  static const int _maxSearchCacheSize = 10;
  
  // Viewport tracking for virtual scrolling
  int _viewportStart = 0;
  int _viewportSize = 50; // Default visible lines
  
  // Statistics
  int _totalLinesAdded = 0;
  int _totalBytesProcessed = 0;
  
  TerminalBufferManager({
    this.maxLines = 10000,
    this.maxLineLength = 4096,
    this.enableVirtualScrolling = true,
  }) {
    _buffer = CircularBuffer<TerminalLine>(maxLines);
  }
  
  /// Adds a line to the buffer
  void addLine(String text, {LineAttributes? attributes}) {
    // Truncate if line is too long
    final truncatedText = text.length > maxLineLength 
        ? text.substring(0, maxLineLength)
        : text;
    
    final line = TerminalLine(
      text: truncatedText,
      attributes: attributes ?? LineAttributes.normal(),
      timestamp: DateTime.now(),
      lineNumber: _totalLinesAdded++,
    );
    
    _buffer.add(line);
    _totalBytesProcessed += truncatedText.length;
    
    // Clear search cache when buffer changes
    _searchCache.clear();
    
    // Auto-scroll to bottom if at bottom
    if (_viewportStart + _viewportSize >= _buffer.length - 1) {
      _viewportStart = math.max(0, _buffer.length - _viewportSize);
    }
  }
  
  /// Adds text that may contain multiple lines
  void addText(String text, {LineAttributes? attributes}) {
    final lines = text.split('\n');
    for (final line in lines) {
      if (line.isNotEmpty || lines.length > 1) {
        addLine(line, attributes: attributes);
      }
    }
  }
  
  /// Gets lines for current viewport (virtual scrolling)
  List<TerminalLine> getViewportLines() {
    if (!enableVirtualScrolling) {
      return _buffer.toList();
    }
    
    final start = _viewportStart.clamp(0, _buffer.length);
    final end = (start + _viewportSize).clamp(0, _buffer.length);
    
    return _buffer.getRange(start, end).toList();
  }
  
  /// Gets all lines (use with caution for large buffers)
  List<TerminalLine> getAllLines() {
    return _buffer.toList();
  }
  
  /// Scrolls the viewport
  void scrollViewport(int delta) {
    if (!enableVirtualScrolling) return;
    
    _viewportStart = (_viewportStart + delta).clamp(
      0,
      math.max(0, _buffer.length - _viewportSize),
    );
  }
  
  /// Sets viewport size (number of visible lines)
  void setViewportSize(int size) {
    _viewportSize = size.clamp(10, 200);
    _viewportStart = _viewportStart.clamp(
      0,
      math.max(0, _buffer.length - _viewportSize),
    );
  }
  
  /// Scrolls to a specific line
  void scrollToLine(int lineNumber) {
    if (!enableVirtualScrolling) return;
    
    // Find line in buffer
    final index = _buffer.toList().indexWhere(
      (line) => line.lineNumber == lineNumber,
    );
    
    if (index != -1) {
      _viewportStart = (index - _viewportSize ~/ 2).clamp(
        0,
        math.max(0, _buffer.length - _viewportSize),
      );
    }
  }
  
  /// Searches for text in buffer
  List<BufferMatch> search(String query, {bool caseSensitive = false}) {
    if (query.isEmpty) return [];
    
    // Check cache first
    final cacheKey = '${query}_$caseSensitive';
    if (_searchCache.containsKey(cacheKey)) {
      return _searchCache[cacheKey]!;
    }
    
    final matches = <BufferMatch>[];
    final searchQuery = caseSensitive ? query : query.toLowerCase();
    final lines = _buffer.toList();
    
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineText = caseSensitive ? line.text : line.text.toLowerCase();
      
      int index = 0;
      while (index < lineText.length) {
        final matchIndex = lineText.indexOf(searchQuery, index);
        if (matchIndex == -1) break;
        
        matches.add(BufferMatch(
          lineIndex: i,
          lineNumber: line.lineNumber,
          columnStart: matchIndex,
          columnEnd: matchIndex + query.length,
          matchedText: line.text.substring(matchIndex, matchIndex + query.length),
          lineContent: line.text,
        ));
        
        index = matchIndex + 1;
      }
    }
    
    // Cache result (with size limit)
    if (_searchCache.length >= _maxSearchCacheSize) {
      _searchCache.remove(_searchCache.keys.first);
    }
    _searchCache[cacheKey] = matches;
    
    return matches;
  }
  
  /// Clears the buffer
  void clear() {
    _buffer.clear();
    _searchCache.clear();
    _viewportStart = 0;
    _totalLinesAdded = 0;
    _totalBytesProcessed = 0;
  }
  
  /// Gets buffer statistics
  BufferStatistics getStatistics() {
    return BufferStatistics(
      currentLines: _buffer.length,
      maxLines: maxLines,
      totalLinesAdded: _totalLinesAdded,
      totalBytesProcessed: _totalBytesProcessed,
      cacheSize: _searchCache.length,
      viewportStart: _viewportStart,
      viewportSize: _viewportSize,
    );
  }
  
  /// Exports buffer content as plain text
  String exportAsText() {
    return _buffer.toList().map((line) => line.text).join('\n');
  }
  
  /// Exports buffer with ANSI codes
  String exportWithANSI() {
    return _buffer.toList().map((line) => line.toANSI()).join('\n');
  }
  
  // Getters
  int get length => _buffer.length;
  bool get isEmpty => _buffer.isEmpty;
  bool get isNotEmpty => _buffer.isNotEmpty;
  bool get isAtBottom => _viewportStart + _viewportSize >= _buffer.length;
  double get scrollPosition {
    if (_buffer.isEmpty) return 0;
    return _viewportStart / _buffer.length;
  }
}

/// Circular buffer implementation for efficient memory usage
class CircularBuffer<T> {
  final int capacity;
  final List<T?> _buffer;
  int _start = 0;
  int _size = 0;
  
  CircularBuffer(this.capacity) : _buffer = List<T?>.filled(capacity, null);
  
  void add(T item) {
    if (_size < capacity) {
      _buffer[_size] = item;
      _size++;
    } else {
      _buffer[_start] = item;
      _start = (_start + 1) % capacity;
    }
  }
  
  T operator [](int index) {
    if (index < 0 || index >= _size) {
      throw RangeError.index(index, this, 'index', null, _size);
    }
    return _buffer[(_start + index) % capacity]!;
  }
  
  List<T> toList() {
    final result = <T>[];
    for (int i = 0; i < _size; i++) {
      result.add(this[i]);
    }
    return result;
  }
  
  Iterable<T> getRange(int start, int end) {
    final result = <T>[];
    for (int i = start; i < end && i < _size; i++) {
      result.add(this[i]);
    }
    return result;
  }
  
  void clear() {
    _buffer.fillRange(0, capacity, null);
    _start = 0;
    _size = 0;
  }
  
  int get length => _size;
  bool get isEmpty => _size == 0;
  bool get isNotEmpty => _size > 0;
}

/// Represents a single line in the terminal buffer
class TerminalLine {
  final String text;
  final LineAttributes attributes;
  final DateTime timestamp;
  final int lineNumber;
  
  const TerminalLine({
    required this.text,
    required this.attributes,
    required this.timestamp,
    required this.lineNumber,
  });
  
  String toANSI() {
    final codes = <String>[];
    
    if (attributes.bold) codes.add('1');
    if (attributes.italic) codes.add('3');
    if (attributes.underline) codes.add('4');
    
    if (attributes.foregroundColor != null) {
      codes.add('38;5;${attributes.foregroundColor}');
    }
    
    if (attributes.backgroundColor != null) {
      codes.add('48;5;${attributes.backgroundColor}');
    }
    
    if (codes.isEmpty) return text;
    
    return '\x1B[${codes.join(';')}m$text\x1B[0m';
  }
}

/// Attributes for a terminal line
class LineAttributes {
  final bool bold;
  final bool italic;
  final bool underline;
  final int? foregroundColor;
  final int? backgroundColor;
  
  const LineAttributes({
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.foregroundColor,
    this.backgroundColor,
  });
  
  factory LineAttributes.normal() => const LineAttributes();
  
  factory LineAttributes.error() => const LineAttributes(
    bold: true,
    foregroundColor: 196, // Red
  );
  
  factory LineAttributes.warning() => const LineAttributes(
    foregroundColor: 226, // Yellow
  );
  
  factory LineAttributes.info() => const LineAttributes(
    foregroundColor: 39, // Blue
  );
  
  factory LineAttributes.success() => const LineAttributes(
    foregroundColor: 46, // Green
  );
}

/// Represents a search match in the buffer
class BufferMatch {
  final int lineIndex;
  final int lineNumber;
  final int columnStart;
  final int columnEnd;
  final String matchedText;
  final String lineContent;
  
  const BufferMatch({
    required this.lineIndex,
    required this.lineNumber,
    required this.columnStart,
    required this.columnEnd,
    required this.matchedText,
    required this.lineContent,
  });
}

/// Buffer statistics
class BufferStatistics {
  final int currentLines;
  final int maxLines;
  final int totalLinesAdded;
  final int totalBytesProcessed;
  final int cacheSize;
  final int viewportStart;
  final int viewportSize;
  
  const BufferStatistics({
    required this.currentLines,
    required this.maxLines,
    required this.totalLinesAdded,
    required this.totalBytesProcessed,
    required this.cacheSize,
    required this.viewportStart,
    required this.viewportSize,
  });
  
  double get memoryUsagePercent => currentLines / maxLines * 100;
  
  String get formattedBytes {
    if (totalBytesProcessed < 1024) {
      return '$totalBytesProcessed B';
    } else if (totalBytesProcessed < 1024 * 1024) {
      return '${(totalBytesProcessed / 1024).toStringAsFixed(2)} KB';
    } else if (totalBytesProcessed < 1024 * 1024 * 1024) {
      return '${(totalBytesProcessed / (1024 * 1024)).toStringAsFixed(2)} MB';
    } else {
      return '${(totalBytesProcessed / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
  }
}