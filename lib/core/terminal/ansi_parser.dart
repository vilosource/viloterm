import 'package:flutter/material.dart';

/// ANSI escape sequence parser for terminal emulation
/// 
/// Handles parsing and interpretation of ANSI/VT100 escape sequences
/// including colors, cursor movement, and text formatting.
class ANSIParser {
  static const String escapeChar = '\x1B';
  static const String csi = '$escapeChar[';
  
  // ANSI color codes (standard 16 colors)
  static const Map<int, Color> ansiColors = {
    30: Colors.black,          // Black
    31: Color(0xFFCD3131),     // Red
    32: Color(0xFF0DBC79),     // Green
    33: Color(0xFFE5E510),     // Yellow
    34: Color(0xFF2472C8),     // Blue
    35: Color(0xFFBC3FBC),     // Magenta
    36: Color(0xFF11A8CD),     // Cyan
    37: Color(0xFFE5E5E5),     // White
    90: Color(0xFF666666),     // Bright Black
    91: Color(0xFFF14C4C),     // Bright Red
    92: Color(0xFF23D18B),     // Bright Green
    93: Color(0xFFF5F543),     // Bright Yellow
    94: Color(0xFF3B8EEA),     // Bright Blue
    95: Color(0xFFD670D6),     // Bright Magenta
    96: Color(0xFF29B8DB),     // Bright Cyan
    97: Color(0xFFFFFFFF),     // Bright White
  };
  
  // 256 color palette
  static final List<Color> _256ColorPalette = _generate256ColorPalette();
  
  /// Parses text containing ANSI escape sequences
  static List<ANSISegment> parse(String text) {
    final segments = <ANSISegment>[];
    final regex = RegExp(r'\x1B\[[^m]*m');
    
    int lastEnd = 0;
    ANSIStyle currentStyle = ANSIStyle();
    
    for (final match in regex.allMatches(text)) {
      // Add text before the escape sequence
      if (match.start > lastEnd) {
        segments.add(ANSISegment(
          text: text.substring(lastEnd, match.start),
          style: currentStyle,
        ));
      }
      
      // Parse the escape sequence
      final sequence = match.group(0)!;
      currentStyle = _parseEscapeSequence(sequence, currentStyle);
      
      lastEnd = match.end;
    }
    
    // Add remaining text
    if (lastEnd < text.length) {
      segments.add(ANSISegment(
        text: text.substring(lastEnd),
        style: currentStyle,
      ));
    }
    
    return segments;
  }
  
  /// Strips ANSI escape sequences from text
  static String stripANSI(String text) {
    return text.replaceAll(RegExp(r'\x1B\[[^m]*m'), '');
  }
  
  /// Parses a single escape sequence and updates the style
  static ANSIStyle _parseEscapeSequence(String sequence, ANSIStyle currentStyle) {
    // Extract the codes from the sequence
    final codes = sequence
        .replaceAll('\x1B[', '')
        .replaceAll('m', '')
        .split(';')
        .where((s) => s.isNotEmpty)
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    
    if (codes.isEmpty) return currentStyle;
    
    ANSIStyle newStyle = currentStyle.copyWith();
    
    for (int i = 0; i < codes.length; i++) {
      final code = codes[i];
      
      switch (code) {
        case 0: // Reset
          newStyle = ANSIStyle();
          break;
        case 1: // Bold
          newStyle = newStyle.copyWith(bold: true);
          break;
        case 2: // Dim
          newStyle = newStyle.copyWith(dim: true);
          break;
        case 3: // Italic
          newStyle = newStyle.copyWith(italic: true);
          break;
        case 4: // Underline
          newStyle = newStyle.copyWith(underline: true);
          break;
        case 5: // Blink
          newStyle = newStyle.copyWith(blink: true);
          break;
        case 7: // Reverse
          newStyle = newStyle.copyWith(reverse: true);
          break;
        case 8: // Hidden
          newStyle = newStyle.copyWith(hidden: true);
          break;
        case 9: // Strikethrough
          newStyle = newStyle.copyWith(strikethrough: true);
          break;
        case 21: // Not bold
          newStyle = newStyle.copyWith(bold: false);
          break;
        case 22: // Not dim
          newStyle = newStyle.copyWith(dim: false);
          break;
        case 23: // Not italic
          newStyle = newStyle.copyWith(italic: false);
          break;
        case 24: // Not underlined
          newStyle = newStyle.copyWith(underline: false);
          break;
        case 25: // Not blinking
          newStyle = newStyle.copyWith(blink: false);
          break;
        case 27: // Not reversed
          newStyle = newStyle.copyWith(reverse: false);
          break;
        case 28: // Not hidden
          newStyle = newStyle.copyWith(hidden: false);
          break;
        case 29: // Not strikethrough
          newStyle = newStyle.copyWith(strikethrough: false);
          break;
        case 38: // Set foreground color
          if (i + 1 < codes.length) {
            final colorMode = codes[i + 1];
            if (colorMode == 5 && i + 2 < codes.length) {
              // 256 color mode
              final colorIndex = codes[i + 2];
              newStyle = newStyle.copyWith(
                foregroundColor: _get256Color(colorIndex),
              );
              i += 2;
            } else if (colorMode == 2 && i + 4 < codes.length) {
              // RGB color mode
              final r = codes[i + 2];
              final g = codes[i + 3];
              final b = codes[i + 4];
              newStyle = newStyle.copyWith(
                foregroundColor: Color.fromRGBO(r, g, b, 1),
              );
              i += 4;
            }
          }
          break;
        case 48: // Set background color
          if (i + 1 < codes.length) {
            final colorMode = codes[i + 1];
            if (colorMode == 5 && i + 2 < codes.length) {
              // 256 color mode
              final colorIndex = codes[i + 2];
              newStyle = newStyle.copyWith(
                backgroundColor: _get256Color(colorIndex),
              );
              i += 2;
            } else if (colorMode == 2 && i + 4 < codes.length) {
              // RGB color mode
              final r = codes[i + 2];
              final g = codes[i + 3];
              final b = codes[i + 4];
              newStyle = newStyle.copyWith(
                backgroundColor: Color.fromRGBO(r, g, b, 1),
              );
              i += 4;
            }
          }
          break;
        case 39: // Default foreground color
          newStyle = newStyle.copyWith(foregroundColor: null);
          break;
        case 49: // Default background color
          newStyle = newStyle.copyWith(backgroundColor: null);
          break;
        default:
          // Check for standard colors (30-37, 40-47, 90-97)
          if ((code >= 30 && code <= 37) || (code >= 90 && code <= 97)) {
            // Foreground color
            newStyle = newStyle.copyWith(
              foregroundColor: ansiColors[code],
            );
          } else if ((code >= 40 && code <= 47) || (code >= 100 && code <= 107)) {
            // Background color (subtract 10 to get the color code)
            final colorCode = code >= 100 ? code - 10 : code - 10;
            newStyle = newStyle.copyWith(
              backgroundColor: ansiColors[colorCode],
            );
          }
      }
    }
    
    return newStyle;
  }
  
  /// Gets a color from the 256 color palette
  static Color _get256Color(int index) {
    if (index < 0 || index >= 256) {
      return Colors.white;
    }
    return _256ColorPalette[index];
  }
  
  /// Generates the 256 color palette
  static List<Color> _generate256ColorPalette() {
    final palette = <Color>[];
    
    // Standard colors (0-15)
    palette.addAll([
      const Color(0xFF000000), // Black
      const Color(0xFF800000), // Maroon
      const Color(0xFF008000), // Green
      const Color(0xFF808000), // Olive
      const Color(0xFF000080), // Navy
      const Color(0xFF800080), // Purple
      const Color(0xFF008080), // Teal
      const Color(0xFFC0C0C0), // Silver
      const Color(0xFF808080), // Grey
      const Color(0xFFFF0000), // Red
      const Color(0xFF00FF00), // Lime
      const Color(0xFFFFFF00), // Yellow
      const Color(0xFF0000FF), // Blue
      const Color(0xFFFF00FF), // Fuchsia
      const Color(0xFF00FFFF), // Aqua
      const Color(0xFFFFFFFF), // White
    ]);
    
    // 216 colors (16-231): 6x6x6 RGB cube
    for (int r = 0; r < 6; r++) {
      for (int g = 0; g < 6; g++) {
        for (int b = 0; b < 6; b++) {
          palette.add(Color.fromRGBO(
            r == 0 ? 0 : 55 + r * 40,
            g == 0 ? 0 : 55 + g * 40,
            b == 0 ? 0 : 55 + b * 40,
            1,
          ));
        }
      }
    }
    
    // Grayscale (232-255)
    for (int i = 0; i < 24; i++) {
      final gray = 8 + i * 10;
      palette.add(Color.fromRGBO(gray, gray, gray, 1));
    }
    
    return palette;
  }
  
  /// Creates ANSI escape sequence for a style
  static String createEscapeSequence(ANSIStyle style) {
    final codes = <int>[];
    
    if (style.bold) codes.add(1);
    if (style.dim) codes.add(2);
    if (style.italic) codes.add(3);
    if (style.underline) codes.add(4);
    if (style.blink) codes.add(5);
    if (style.reverse) codes.add(7);
    if (style.hidden) codes.add(8);
    if (style.strikethrough) codes.add(9);
    
    if (style.foregroundColor != null) {
      codes.addAll(_colorToANSI(style.foregroundColor!, true));
    }
    
    if (style.backgroundColor != null) {
      codes.addAll(_colorToANSI(style.backgroundColor!, false));
    }
    
    if (codes.isEmpty) return '';
    
    return '$csi${codes.join(';')}m';
  }
  
  /// Converts a color to ANSI codes
  static List<int> _colorToANSI(Color color, bool isForeground) {
    final base = isForeground ? 38 : 48;
    
    // Try to match standard 16 colors first
    for (final entry in ansiColors.entries) {
      if (entry.value.value == color.value) {
        return [entry.key + (isForeground ? 0 : 10)];
      }
    }
    
    // Use RGB mode for other colors
    return [
      base,
      2,
      color.red,
      color.green,
      color.blue,
    ];
  }
}

/// Represents a segment of text with ANSI styling
class ANSISegment {
  final String text;
  final ANSIStyle style;
  
  const ANSISegment({
    required this.text,
    required this.style,
  });
  
  TextStyle toTextStyle({TextStyle? baseStyle}) {
    TextStyle textStyle = baseStyle ?? const TextStyle();
    
    if (style.bold) {
      textStyle = textStyle.copyWith(fontWeight: FontWeight.bold);
    }
    
    if (style.italic) {
      textStyle = textStyle.copyWith(fontStyle: FontStyle.italic);
    }
    
    if (style.underline) {
      textStyle = textStyle.copyWith(decoration: TextDecoration.underline);
    }
    
    if (style.strikethrough) {
      final currentDecoration = textStyle.decoration ?? TextDecoration.none;
      textStyle = textStyle.copyWith(
        decoration: TextDecoration.combine([
          currentDecoration,
          TextDecoration.lineThrough,
        ]),
      );
    }
    
    if (style.foregroundColor != null) {
      textStyle = textStyle.copyWith(color: style.foregroundColor);
    }
    
    if (style.backgroundColor != null) {
      textStyle = textStyle.copyWith(backgroundColor: style.backgroundColor);
    }
    
    if (style.dim) {
      final color = textStyle.color ?? Colors.white;
      textStyle = textStyle.copyWith(
        color: color.withOpacity(0.5),
      );
    }
    
    return textStyle;
  }
}

/// ANSI text style attributes
class ANSIStyle {
  final bool bold;
  final bool dim;
  final bool italic;
  final bool underline;
  final bool blink;
  final bool reverse;
  final bool hidden;
  final bool strikethrough;
  final Color? foregroundColor;
  final Color? backgroundColor;
  
  const ANSIStyle({
    this.bold = false,
    this.dim = false,
    this.italic = false,
    this.underline = false,
    this.blink = false,
    this.reverse = false,
    this.hidden = false,
    this.strikethrough = false,
    this.foregroundColor,
    this.backgroundColor,
  });
  
  ANSIStyle copyWith({
    bool? bold,
    bool? dim,
    bool? italic,
    bool? underline,
    bool? blink,
    bool? reverse,
    bool? hidden,
    bool? strikethrough,
    Color? foregroundColor,
    Color? backgroundColor,
  }) {
    return ANSIStyle(
      bold: bold ?? this.bold,
      dim: dim ?? this.dim,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      blink: blink ?? this.blink,
      reverse: reverse ?? this.reverse,
      hidden: hidden ?? this.hidden,
      strikethrough: strikethrough ?? this.strikethrough,
      foregroundColor: foregroundColor ?? this.foregroundColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
    );
  }
  
  /// Creates a style with reversed colors
  ANSIStyle reversed() {
    return copyWith(
      foregroundColor: backgroundColor,
      backgroundColor: foregroundColor,
    );
  }
}

/// ANSI cursor control sequences
class ANSICursorControl {
  // Cursor movement
  static String moveUp(int n) => '$csi${n}A';
  static String moveDown(int n) => '$csi${n}B';
  static String moveRight(int n) => '$csi${n}C';
  static String moveLeft(int n) => '$csi${n}D';
  static String moveTo(int row, int col) => '$csi${row};${col}H';
  
  // Cursor visibility
  static const String hide = '${csi}?25l';
  static const String show = '${csi}?25h';
  
  // Cursor position
  static const String savePosition = '${escapeChar}7';
  static const String restorePosition = '${escapeChar}8';
  
  // Screen control
  static const String clearScreen = '${csi}2J';
  static const String clearLine = '${csi}2K';
  static const String clearToEndOfLine = '${csi}K';
  static const String clearToStartOfLine = '${csi}1K';
  
  // Scrolling
  static String scrollUp(int n) => '$csi${n}S';
  static String scrollDown(int n) => '$csi${n}T';
}