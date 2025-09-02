import 'key_context.dart';

/// Evaluates context expressions for key bindings
class ContextEvaluator {
  /// Evaluate a context expression against a context
  static bool evaluate(String expression, KeyContext context) {
    if (expression.trim().isEmpty) {
      throw ContextEvaluationException('Empty expression');
    }

    try {
      final parser = _ExpressionParser(expression, context);
      return parser.parse();
    } catch (e) {
      throw ContextEvaluationException('Error evaluating expression "$expression": $e');
    }
  }
}

/// Parser for context expressions
class _ExpressionParser {
  final String _expression;
  final KeyContext _context;
  int _position = 0;

  _ExpressionParser(this._expression, this._context);

  bool parse() {
    final result = _parseOrExpression();
    _skipWhitespace();
    
    if (_position < _expression.length) {
      throw ContextEvaluationException('Unexpected characters at end of expression');
    }
    
    return result;
  }

  bool _parseOrExpression() {
    bool left = _parseAndExpression();
    
    while (_position < _expression.length) {
      _skipWhitespace();
      if (_consumeString('||')) {
        _skipWhitespace();
        final right = _parseAndExpression();
        left = left || right;
      } else {
        break;
      }
    }
    
    return left;
  }

  bool _parseAndExpression() {
    bool left = _parseUnaryExpression();
    
    while (_position < _expression.length) {
      _skipWhitespace();
      if (_consumeString('&&')) {
        _skipWhitespace();
        final right = _parseUnaryExpression();
        left = left && right;
      } else {
        break;
      }
    }
    
    return left;
  }

  bool _parseUnaryExpression() {
    _skipWhitespace();
    
    if (_consumeChar('!')) {
      _skipWhitespace();
      return !_parsePrimaryExpression();
    }
    
    return _parsePrimaryExpression();
  }

  bool _parsePrimaryExpression() {
    _skipWhitespace();
    
    if (_consumeChar('(')) {
      final result = _parseOrExpression();
      _skipWhitespace();
      if (!_consumeChar(')')) {
        throw ContextEvaluationException('Missing closing parentheses');
      }
      return result;
    }
    
    return _parseComparison();
  }

  bool _parseComparison() {
    final leftVar = _parseVariable();
    _skipWhitespace();
    
    // Check for comparison operators
    if (_consumeString('==')) {
      _skipWhitespace();
      final rightValue = _parseValue();
      final leftValue = _context.get(leftVar);
      return leftValue?.toString() == rightValue;
    } else if (_consumeString('!=')) {
      _skipWhitespace();
      final rightValue = _parseValue();
      final leftValue = _context.get(leftVar);
      return leftValue?.toString() != rightValue;
    } else if (_consumeString('>=')) {
      _skipWhitespace();
      final rightValue = _parseNumericValue();
      final leftValue = _context.getNumber(leftVar);
      return leftValue >= rightValue;
    } else if (_consumeString('<=')) {
      _skipWhitespace();
      final rightValue = _parseNumericValue();
      final leftValue = _context.getNumber(leftVar);
      return leftValue <= rightValue;
    } else if (_consumeString('>')) {
      _skipWhitespace();
      final rightValue = _parseNumericValue();
      final leftValue = _context.getNumber(leftVar);
      return leftValue > rightValue;
    } else if (_consumeString('<')) {
      _skipWhitespace();
      final rightValue = _parseNumericValue();
      final leftValue = _context.getNumber(leftVar);
      return leftValue < rightValue;
    }
    
    // No comparison operator, treat as boolean variable
    return _context.getBool(leftVar);
  }

  String _parseVariable() {
    final start = _position;
    
    while (_position < _expression.length && 
           _isVariableChar(_expression[_position])) {
      _position++;
    }
    
    if (start == _position) {
      throw ContextEvaluationException('Expected variable name');
    }
    
    return _expression.substring(start, _position);
  }

  bool _isVariableChar(String char) {
    return char.contains(RegExp(r'[a-zA-Z0-9_]'));
  }

  String _parseValue() {
    _skipWhitespace();
    
    if (_peekChar() == '"') {
      return _parseStringLiteral();
    } else {
      // Try to parse as number, then as variable
      final start = _position;
      final numValue = _parseNumericValue();
      if (_position > start) {
        return numValue.toString();
      }
      
      // Not a number, parse as variable
      _position = start;
      final varName = _parseVariable();
      return _context.get(varName)?.toString() ?? '';
    }
  }

  String _parseStringLiteral() {
    if (!_consumeChar('"')) {
      throw ContextEvaluationException('Expected string literal');
    }
    
    final start = _position;
    
    while (_position < _expression.length && _expression[_position] != '"') {
      _position++;
    }
    
    if (_position >= _expression.length) {
      throw ContextEvaluationException('Unclosed string literal');
    }
    
    final result = _expression.substring(start, _position);
    _consumeChar('"'); // Consume closing quote
    
    return result;
  }

  num _parseNumericValue() {
    final start = _position;
    
    // Handle negative numbers
    if (_peekChar() == '-') {
      _position++;
    }
    
    while (_position < _expression.length && 
           _isNumericChar(_expression[_position])) {
      _position++;
    }
    
    if (_isInvalidNumericParse(start)) {
      throw ContextEvaluationException('Expected numeric value');
    }
    
    final numStr = _expression.substring(start, _position);
    final result = num.tryParse(numStr);
    
    if (result == null) {
      throw ContextEvaluationException('Invalid numeric value: $numStr');
    }
    
    return result;
  }

  bool _isNumericChar(String char) {
    return char.contains(RegExp(r'[0-9.]'));
  }

  bool _isInvalidNumericParse(int start) {
    return start == _position || 
           (start + 1 == _position && _expression[start] == '-');
  }

  void _skipWhitespace() {
    while (_position < _expression.length && _expression[_position] == ' ') {
      _position++;
    }
  }

  bool _consumeString(String str) {
    if (_position + str.length <= _expression.length &&
        _expression.substring(_position, _position + str.length) == str) {
      _position += str.length;
      return true;
    }
    return false;
  }

  bool _consumeChar(String char) {
    if (_position < _expression.length && _expression[_position] == char) {
      _position++;
      return true;
    }
    return false;
  }

  String _peekChar() {
    if (_position < _expression.length) {
      return _expression[_position];
    }
    return '';
  }
}

/// Exception thrown when context evaluation fails
class ContextEvaluationException implements Exception {
  final String message;
  
  const ContextEvaluationException(this.message);
  
  @override
  String toString() => 'ContextEvaluationException: $message';
}