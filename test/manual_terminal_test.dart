import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/xterm.dart';
import 'package:viloterm/core/terminal/simulated_input_handler.dart';
import 'package:viloterm/providers/terminal_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';

void main() async {
  print('Testing terminal creation...');
  
  // Test 1: Create terminal provider
  final provider = TerminalContentProvider();
  print('Provider created: ${provider.isInitialized}');
  
  // Test 2: Initialize provider
  await provider.initialize();
  print('Provider initialized: ${provider.isInitialized}');
  
  // Test 3: Create a tab model
  final tab = TabModel(
    id: 'test-terminal',
    title: 'Test Terminal',
    contentType: 'terminal',
    metadata: {
      'type': 'local',
    },
  );
  print('Tab created: ${tab.id}');
  
  // Test 4: Get or create terminal
  try {
    final terminal = await provider.getOrCreateTerminal(tab);
    print('Terminal created successfully');
    print('Terminal has input handler: ${terminal.inputHandler != null}');
  } catch (e) {
    print('Error creating terminal: $e');
    print('Stack trace: ${StackTrace.current}');
  }
  
  // Test 5: Test the input handler directly
  try {
    final terminal = Terminal();
    final handler = SimulatedTerminalInputHandler(
      terminal: terminal,
      onCommand: (cmd) => print('Command: $cmd'),
    );
    terminal.inputHandler = handler;
    print('Input handler set successfully');
  } catch (e) {
    print('Error setting input handler: $e');
  }
}