import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/keyboard/key_context.dart';
import 'package:viloterm/core/keyboard/context_evaluator.dart';

void main() {
  group('KeyContext Creation', () {
    test('should create empty context', () {
      final context = KeyContext({});
      
      expect(context.variables, isEmpty);
      expect(context.get('anyKey'), isNull);
    });
    
    test('should create context with variables', () {
      final context = KeyContext({
        'editorFocus': true,
        'languageId': 'dart',
        'readOnlyMode': false,
        'lineCount': 42,
      });
      
      expect(context.variables, hasLength(4));
      expect(context.get('editorFocus'), isTrue);
      expect(context.get('languageId'), equals('dart'));
      expect(context.get('readOnlyMode'), isFalse);
      expect(context.get('lineCount'), equals(42));
    });
  });

  group('KeyContext Variable Access', () {
    late KeyContext context;
    
    setUp(() {
      context = KeyContext({
        'booleanVar': true,
        'stringVar': 'test',
        'numberVar': 42,
        'nullVar': null,
      });
    });
    
    test('should get existing variables', () {
      expect(context.get('booleanVar'), isTrue);
      expect(context.get('stringVar'), equals('test'));
      expect(context.get('numberVar'), equals(42));
      expect(context.get('nullVar'), isNull);
    });
    
    test('should return null for non-existent variables', () {
      expect(context.get('nonExistent'), isNull);
      expect(context.get(''), isNull);
    });
    
    test('should check variable existence', () {
      expect(context.has('booleanVar'), isTrue);
      expect(context.has('stringVar'), isTrue);
      expect(context.has('nullVar'), isTrue); // null is still a set variable
      expect(context.has('nonExistent'), isFalse);
    });
    
    test('should get boolean values with default', () {
      expect(context.getBool('booleanVar'), isTrue);
      expect(context.getBool('nonExistent'), isFalse); // Default false
      expect(context.getBool('stringVar'), isFalse); // Non-boolean returns false
    });
    
    test('should get string values with default', () {
      expect(context.getString('stringVar'), equals('test'));
      expect(context.getString('nonExistent'), isEmpty); // Default empty string
      expect(context.getString('booleanVar'), equals('true')); // Convert to string
    });
    
    test('should get numeric values with default', () {
      expect(context.getNumber('numberVar'), equals(42));
      expect(context.getNumber('nonExistent'), equals(0)); // Default zero
      expect(context.getNumber('stringVar'), equals(0)); // Non-numeric returns zero
    });
  });

  group('KeyContext Modification', () {
    test('should set variables', () {
      final context = KeyContext({});
      
      context.set('newVar', 'newValue');
      context.set('boolVar', true);
      context.set('numVar', 123);
      
      expect(context.get('newVar'), equals('newValue'));
      expect(context.get('boolVar'), isTrue);
      expect(context.get('numVar'), equals(123));
    });
    
    test('should update existing variables', () {
      final context = KeyContext({
        'existingVar': 'oldValue',
      });
      
      context.set('existingVar', 'newValue');
      
      expect(context.get('existingVar'), equals('newValue'));
    });
    
    test('should remove variables', () {
      final context = KeyContext({
        'toRemove': 'value',
        'toKeep': 'value',
      });
      
      context.remove('toRemove');
      
      expect(context.has('toRemove'), isFalse);
      expect(context.has('toKeep'), isTrue);
    });
    
    test('should clear all variables', () {
      final context = KeyContext({
        'var1': 'value1',
        'var2': 'value2',
      });
      
      context.clear();
      
      expect(context.variables, isEmpty);
      expect(context.has('var1'), isFalse);
      expect(context.has('var2'), isFalse);
    });
    
    test('should merge contexts', () {
      final context1 = KeyContext({
        'shared': 'original',
        'unique1': 'value1',
      });
      
      final context2 = KeyContext({
        'shared': 'updated',
        'unique2': 'value2',
      });
      
      context1.merge(context2);
      
      expect(context1.get('shared'), equals('updated')); // Overridden
      expect(context1.get('unique1'), equals('value1')); // Preserved
      expect(context1.get('unique2'), equals('value2')); // Added
    });
  });

  group('ContextEvaluator Simple Expressions', () {
    late KeyContext context;
    
    setUp(() {
      context = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
        'readOnlyMode': false,
        'languageId': 'dart',
        'lineCount': 100,
      });
    });
    
    test('should evaluate simple boolean variables', () {
      expect(ContextEvaluator.evaluate('editorFocus', context), isTrue);
      expect(ContextEvaluator.evaluate('terminalFocus', context), isFalse);
      expect(ContextEvaluator.evaluate('readOnlyMode', context), isFalse);
    });
    
    test('should evaluate negated boolean variables', () {
      expect(ContextEvaluator.evaluate('!editorFocus', context), isFalse);
      expect(ContextEvaluator.evaluate('!terminalFocus', context), isTrue);
      expect(ContextEvaluator.evaluate('!readOnlyMode', context), isTrue);
    });
    
    test('should handle non-existent variables as false', () {
      expect(ContextEvaluator.evaluate('nonExistent', context), isFalse);
      expect(ContextEvaluator.evaluate('!nonExistent', context), isTrue);
    });
    
    test('should evaluate string equality', () {
      expect(ContextEvaluator.evaluate('languageId == "dart"', context), isTrue);
      expect(ContextEvaluator.evaluate('languageId == "java"', context), isFalse);
    });
    
    test('should evaluate string inequality', () {
      expect(ContextEvaluator.evaluate('languageId != "java"', context), isTrue);
      expect(ContextEvaluator.evaluate('languageId != "dart"', context), isFalse);
    });
    
    test('should evaluate numeric comparisons', () {
      expect(ContextEvaluator.evaluate('lineCount > 50', context), isTrue);
      expect(ContextEvaluator.evaluate('lineCount > 150', context), isFalse);
      expect(ContextEvaluator.evaluate('lineCount < 150', context), isTrue);
      expect(ContextEvaluator.evaluate('lineCount < 50', context), isFalse);
      expect(ContextEvaluator.evaluate('lineCount >= 100', context), isTrue);
      expect(ContextEvaluator.evaluate('lineCount <= 100', context), isTrue);
      expect(ContextEvaluator.evaluate('lineCount == 100', context), isTrue);
    });
  });

  group('ContextEvaluator Logical Expressions', () {
    late KeyContext context;
    
    setUp(() {
      context = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
        'readOnlyMode': false,
        'hasSelection': true,
        'languageId': 'dart',
      });
    });
    
    test('should evaluate AND expressions', () {
      expect(ContextEvaluator.evaluate('editorFocus && !readOnlyMode', context), isTrue);
      expect(ContextEvaluator.evaluate('editorFocus && terminalFocus', context), isFalse);
      expect(ContextEvaluator.evaluate('terminalFocus && !readOnlyMode', context), isFalse);
      expect(ContextEvaluator.evaluate('editorFocus && hasSelection', context), isTrue);
    });
    
    test('should evaluate OR expressions', () {
      expect(ContextEvaluator.evaluate('editorFocus || terminalFocus', context), isTrue);
      expect(ContextEvaluator.evaluate('terminalFocus || readOnlyMode', context), isFalse);
      expect(ContextEvaluator.evaluate('editorFocus || hasSelection', context), isTrue);
    });
    
    test('should evaluate mixed logical expressions', () {
      expect(ContextEvaluator.evaluate('editorFocus && !readOnlyMode || terminalFocus', context), isTrue);
      expect(ContextEvaluator.evaluate('terminalFocus && !readOnlyMode || editorFocus', context), isTrue);
      expect(ContextEvaluator.evaluate('terminalFocus && readOnlyMode || !editorFocus', context), isFalse);
    });
    
    test('should handle operator precedence', () {
      // AND has higher precedence than OR
      expect(ContextEvaluator.evaluate('false || true && false', context), isFalse);
      expect(ContextEvaluator.evaluate('true || false && false', context), isTrue);
      expect(ContextEvaluator.evaluate('false && false || true', context), isTrue);
    });
  });

  group('ContextEvaluator Parentheses', () {
    late KeyContext context;
    
    setUp(() {
      context = KeyContext({
        'a': true,
        'b': false,
        'c': true,
        'd': false,
      });
    });
    
    test('should evaluate expressions with parentheses', () {
      expect(ContextEvaluator.evaluate('(a || b) && c', context), isTrue);
      expect(ContextEvaluator.evaluate('(a || b) && d', context), isFalse);
      expect(ContextEvaluator.evaluate('a || (b && c)', context), isTrue);
      expect(ContextEvaluator.evaluate('b || (b && c)', context), isFalse);
    });
    
    test('should handle nested parentheses', () {
      expect(ContextEvaluator.evaluate('((a || b) && c) || d', context), isTrue);
      expect(ContextEvaluator.evaluate('((b || d) && c) || d', context), isFalse);
      expect(ContextEvaluator.evaluate('a && ((b || c) && !d)', context), isTrue);
    });
    
    test('should override operator precedence with parentheses', () {
      expect(ContextEvaluator.evaluate('a || b && c', context), isTrue); // Without parens: a || (b && c)
      expect(ContextEvaluator.evaluate('(a || b) && c', context), isTrue); // With parens: different result
      
      context.set('a', false);
      expect(ContextEvaluator.evaluate('a || b && c', context), isFalse);
      expect(ContextEvaluator.evaluate('(a || b) && c', context), isFalse);
    });
  });

  group('ContextEvaluator Complex Expressions', () {
    late KeyContext context;
    
    setUp(() {
      context = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
        'readOnlyMode': false,
        'languageId': 'dart',
        'hasSelection': true,
        'lineCount': 150,
        'columnCount': 80,
      });
    });
    
    test('should evaluate real-world VSCode-like conditions', () {
      // Editor context with Dart file
      expect(ContextEvaluator.evaluate(
        'editorFocus && languageId == "dart" && !readOnlyMode',
        context,
      ), isTrue);
      
      // Can format if editor is focused and has selection
      expect(ContextEvaluator.evaluate(
        'editorFocus && hasSelection && !readOnlyMode',
        context,
      ), isTrue);
      
      // Terminal or editor commands
      expect(ContextEvaluator.evaluate(
        '(editorFocus || terminalFocus) && !readOnlyMode',
        context,
      ), isTrue);
      
      // Large file with specific language
      expect(ContextEvaluator.evaluate(
        'lineCount > 100 && columnCount > 50 && languageId == "dart"',
        context,
      ), isTrue);
    });
    
    test('should handle whitespace variations', () {
      final expr1 = 'editorFocus&&!readOnlyMode';
      final expr2 = 'editorFocus && !readOnlyMode';
      final expr3 = 'editorFocus &&! readOnlyMode';
      final expr4 = ' editorFocus && ! readOnlyMode ';
      
      expect(ContextEvaluator.evaluate(expr1, context), isTrue);
      expect(ContextEvaluator.evaluate(expr2, context), isTrue);
      expect(ContextEvaluator.evaluate(expr3, context), isTrue);
      expect(ContextEvaluator.evaluate(expr4, context), isTrue);
    });
    
    test('should handle quoted strings with spaces', () {
      context.set('fileType', 'TypeScript React');
      
      expect(ContextEvaluator.evaluate('fileType == "TypeScript React"', context), isTrue);
      expect(ContextEvaluator.evaluate('fileType != "JavaScript"', context), isTrue);
    });
    
    test('should handle multiple string comparisons', () {
      expect(ContextEvaluator.evaluate(
        'languageId == "dart" || languageId == "flutter"',
        context,
      ), isTrue);
      
      expect(ContextEvaluator.evaluate(
        'languageId == "java" || languageId == "kotlin"',
        context,
      ), isFalse);
    });
  });

  group('ContextEvaluator Error Handling', () {
    late KeyContext context;
    
    setUp(() {
      context = KeyContext({'valid': true});
    });
    
    test('should handle malformed expressions', () {
      expect(
        () => ContextEvaluator.evaluate('invalid && &', context),
        throwsA(isA<ContextEvaluationException>()),
      );
      
      expect(
        () => ContextEvaluator.evaluate('(unclosed parentheses', context),
        throwsA(isA<ContextEvaluationException>()),
      );
      
      expect(
        () => ContextEvaluator.evaluate('unclosed string "', context),
        throwsA(isA<ContextEvaluationException>()),
      );
    });
    
    test('should handle empty expressions', () {
      expect(
        () => ContextEvaluator.evaluate('', context),
        throwsA(isA<ContextEvaluationException>()),
      );
      
      expect(
        () => ContextEvaluator.evaluate('   ', context),
        throwsA(isA<ContextEvaluationException>()),
      );
    });
    
    test('should handle invalid operators', () {
      expect(
        () => ContextEvaluator.evaluate('valid & invalid', context),
        throwsA(isA<ContextEvaluationException>()),
      );
      
      expect(
        () => ContextEvaluator.evaluate('valid % invalid', context),
        throwsA(isA<ContextEvaluationException>()),
      );
    });
    
    test('should provide meaningful error messages', () {
      try {
        ContextEvaluator.evaluate('invalid && &', context);
        fail('Expected exception');
      } catch (e) {
        expect(e.toString(), contains('syntax error'));
      }
      
      try {
        ContextEvaluator.evaluate('(unclosed', context);
        fail('Expected exception');
      } catch (e) {
        expect(e.toString(), contains('parentheses'));
      }
    });
  });

  group('KeyContext Performance', () {
    test('should handle large contexts efficiently', () {
      final largeContext = KeyContext(
        Map.fromEntries(
          List.generate(1000, (i) => MapEntry('var$i', i % 2 == 0)),
        ),
      );
      
      final stopwatch = Stopwatch()..start();
      
      for (int i = 0; i < 100; i++) {
        largeContext.get('var${i % 1000}');
      }
      
      stopwatch.stop();
      expect(stopwatch.elapsedMilliseconds, lessThan(100));
    });
    
    test('should evaluate complex expressions efficiently', () {
      final context = KeyContext({
        'a': true, 'b': false, 'c': true, 'd': false, 'e': true,
        'lang': 'dart', 'count': 50,
      });
      
      const complexExpression = 
          '(a || b) && (c && !d) && e && lang == "dart" && count > 25';
      
      final stopwatch = Stopwatch()..start();
      
      for (int i = 0; i < 1000; i++) {
        ContextEvaluator.evaluate(complexExpression, context);
      }
      
      stopwatch.stop();
      expect(stopwatch.elapsedMilliseconds, lessThan(100));
    });
  });
}

// Exception class that should be defined in the implementation
class ContextEvaluationException implements Exception {
  final String message;
  ContextEvaluationException(this.message);
  
  @override
  String toString() => 'ContextEvaluationException: $message';
}