import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import '../core/models/tab_model.dart';

/// Manages SSH connections for terminal sessions
/// 
/// Provides connection pooling, authentication management, and
/// profile storage for SSH connections.
class SSHConnectionService {
  static SSHConnectionService? _instance;
  
  // Connection pool
  final Map<String, SSHConnectionInfo> _connections = {};
  final Map<String, SSHClient> _clients = {};
  final Map<String, SSHSession> _sessions = {};
  
  // Connection profiles
  final List<SSHProfile> _profiles = [];
  final Map<String, DateTime> _recentConnections = {};
  
  // Connection event streams
  final _connectionController = StreamController<SSHConnectionEvent>.broadcast();
  Stream<SSHConnectionEvent> get connectionEvents => _connectionController.stream;
  
  // Configuration
  static const int _maxConnections = 10;
  static const Duration _keepAliveInterval = Duration(seconds: 30);
  static const Duration _connectionTimeout = Duration(seconds: 10);
  
  SSHConnectionService._();
  
  static SSHConnectionService get instance {
    _instance ??= SSHConnectionService._();
    return _instance!;
  }
  
  /// Connects to an SSH server
  Future<SSHConnectionResult> connect({
    required String host,
    required int port,
    required String username,
    String? password,
    String? privateKey,
    String? passphrase,
    Map<String, String>? environment,
    bool useAgent = false,
    String? proxyHost,
    int? proxyPort,
  }) async {
    final connectionId = _generateConnectionId(host, port, username);
    
    // Check if already connected
    if (_connections.containsKey(connectionId)) {
      final existing = _connections[connectionId]!;
      if (existing.status == ConnectionStatus.connected) {
        return SSHConnectionResult(
          success: true,
          connectionId: connectionId,
          message: 'Already connected',
        );
      }
    }
    
    // Check connection limit
    if (_connections.length >= _maxConnections) {
      await _closeOldestConnection();
    }
    
    // Update connection status
    _updateConnectionStatus(connectionId, ConnectionStatus.connecting);
    
    try {
      // Create socket
      final socket = await _createSocket(
        host: host,
        port: port,
        proxyHost: proxyHost,
        proxyPort: proxyPort,
      );
      
      // Create SSH client
      final client = SSHClient(
        socket,
        username: username,
        onPasswordRequest: password != null ? () => password : null,
        identities: privateKey != null
            ? [
                ...(await _parsePrivateKey(privateKey, passphrase)),
              ]
            : [],
        keepAliveInterval: _keepAliveInterval,
      );
      
      // Authenticate
      await client.authenticated.timeout(_connectionTimeout);
      
      // Create session
      final session = await client.execute('');
      
      // Store connection
      _clients[connectionId] = client;
      _sessions[connectionId] = session;
      _connections[connectionId] = SSHConnectionInfo(
        id: connectionId,
        host: host,
        port: port,
        username: username,
        status: ConnectionStatus.connected,
        connectedAt: DateTime.now(),
        environment: environment,
      );
      
      // Update recent connections
      _recentConnections[connectionId] = DateTime.now();
      
      // Set up keep-alive
      _setupKeepAlive(connectionId, client);
      
      // Notify listeners
      _updateConnectionStatus(connectionId, ConnectionStatus.connected);
      
      return SSHConnectionResult(
        success: true,
        connectionId: connectionId,
        message: 'Connected successfully',
      );
    } catch (e) {
      _updateConnectionStatus(connectionId, ConnectionStatus.failed);
      
      String errorMessage = 'Connection failed: ';
      if (e is SocketException) {
        errorMessage += 'Could not connect to $host:$port';
      } else if (e is SSHAuthenticationError) {
        errorMessage += 'Authentication failed';
      } else if (e is TimeoutException) {
        errorMessage += 'Connection timed out';
      } else {
        errorMessage += e.toString();
      }
      
      return SSHConnectionResult(
        success: false,
        connectionId: connectionId,
        message: errorMessage,
        error: e,
      );
    }
  }
  
  /// Disconnects an SSH connection
  Future<void> disconnect(String connectionId) async {
    final client = _clients[connectionId];
    final session = _sessions[connectionId];
    
    // Close session
    session?.close();
    _sessions.remove(connectionId);
    
    // Close client
    client?.close();
    _clients.remove(connectionId);
    
    // Update status
    if (_connections.containsKey(connectionId)) {
      _updateConnectionStatus(connectionId, ConnectionStatus.disconnected);
      _connections.remove(connectionId);
    }
  }
  
  /// Reconnects a dropped connection
  Future<SSHConnectionResult> reconnect(String connectionId) async {
    final info = _connections[connectionId];
    if (info == null) {
      return SSHConnectionResult(
        success: false,
        connectionId: connectionId,
        message: 'Connection not found',
      );
    }
    
    // Disconnect first
    await disconnect(connectionId);
    
    // Reconnect with saved info
    return connect(
      host: info.host,
      port: info.port,
      username: info.username,
      environment: info.environment,
    );
  }
  
  /// Executes a command on an SSH connection
  Future<String> executeCommand(String connectionId, String command) async {
    final session = _sessions[connectionId];
    if (session == null) {
      throw Exception('No session for connection $connectionId');
    }
    
    final result = StringBuffer();
    
    // Write command
    session.stdin.add(Uint8List.fromList('$command\n'.codeUnits));
    
    // Read output
    await for (final data in session.stdout) {
      result.write(String.fromCharCodes(data));
    }
    
    return result.toString();
  }
  
  /// Gets the terminal stream for a connection
  Stream<Uint8List>? getTerminalStream(String connectionId) {
    return _sessions[connectionId]?.stdout;
  }
  
  /// Writes to the terminal
  void writeToTerminal(String connectionId, String data) {
    final session = _sessions[connectionId];
    if (session != null) {
      session.stdin.add(Uint8List.fromList(data.codeUnits));
    }
  }
  
  /// Resizes the terminal
  void resizeTerminal(String connectionId, int columns, int rows) {
    final session = _sessions[connectionId];
    session?.resizeTerminal(columns, rows);
  }
  
  // Profile management
  
  /// Saves a connection profile
  Future<void> saveProfile(SSHProfile profile) async {
    // Remove existing profile with same name
    _profiles.removeWhere((p) => p.name == profile.name);
    _profiles.add(profile);
    
    // TODO: Persist to storage
  }
  
  /// Gets all saved profiles
  List<SSHProfile> getProfiles() {
    return List.from(_profiles);
  }
  
  /// Deletes a profile
  Future<void> deleteProfile(String profileName) async {
    _profiles.removeWhere((p) => p.name == profileName);
    // TODO: Update storage
  }
  
  /// Connects using a saved profile
  Future<SSHConnectionResult> connectWithProfile(String profileName) async {
    final profile = _profiles.firstWhere(
      (p) => p.name == profileName,
      orElse: () => throw Exception('Profile not found: $profileName'),
    );
    
    return connect(
      host: profile.host,
      port: profile.port,
      username: profile.username,
      password: profile.password,
      privateKey: profile.privateKey,
      passphrase: profile.passphrase,
      environment: profile.environment,
      useAgent: profile.useAgent,
      proxyHost: profile.proxyHost,
      proxyPort: profile.proxyPort,
    );
  }
  
  /// Gets recent connections
  List<RecentConnection> getRecentConnections({int limit = 10}) {
    final sorted = _recentConnections.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sorted
        .take(limit)
        .map((e) => RecentConnection(
              connectionId: e.key,
              lastConnected: e.value,
              info: _connections[e.key],
            ))
        .toList();
  }
  
  /// Gets connection status
  ConnectionStatus? getConnectionStatus(String connectionId) {
    return _connections[connectionId]?.status;
  }
  
  /// Gets all active connections
  List<SSHConnectionInfo> getActiveConnections() {
    return _connections.values
        .where((c) => c.status == ConnectionStatus.connected)
        .toList();
  }
  
  // Private methods
  
  String _generateConnectionId(String host, int port, String username) {
    return '$username@$host:$port';
  }
  
  Future<Socket> _createSocket({
    required String host,
    required int port,
    String? proxyHost,
    int? proxyPort,
  }) async {
    if (proxyHost != null && proxyPort != null) {
      // Connect through proxy
      final proxySocket = await Socket.connect(proxyHost, proxyPort);
      // TODO: Implement SOCKS proxy negotiation
      return proxySocket;
    } else {
      // Direct connection
      return Socket.connect(host, port);
    }
  }
  
  Future<List<SSHKeyPair>> _parsePrivateKey(String key, String? passphrase) async {
    try {
      return SSHKeyPair.fromPem(key, passphrase);
    } catch (e) {
      throw Exception('Failed to parse private key: $e');
    }
  }
  
  void _setupKeepAlive(String connectionId, SSHClient client) {
    Timer.periodic(_keepAliveInterval, (timer) {
      if (!_connections.containsKey(connectionId)) {
        timer.cancel();
        return;
      }
      
      // Send keep-alive
      try {
        client.ping();
      } catch (e) {
        // Connection lost
        _updateConnectionStatus(connectionId, ConnectionStatus.disconnected);
        timer.cancel();
      }
    });
  }
  
  Future<void> _closeOldestConnection() async {
    if (_connections.isEmpty) return;
    
    final oldest = _connections.entries
        .where((e) => e.value.status == ConnectionStatus.connected)
        .reduce((a, b) => a.value.connectedAt.isBefore(b.value.connectedAt) ? a : b);
    
    await disconnect(oldest.key);
  }
  
  void _updateConnectionStatus(String connectionId, ConnectionStatus status) {
    if (_connections.containsKey(connectionId)) {
      _connections[connectionId] = _connections[connectionId]!.copyWith(
        status: status,
      );
    }
    
    _connectionController.add(SSHConnectionEvent(
      connectionId: connectionId,
      status: status,
      timestamp: DateTime.now(),
    ));
  }
  
  void dispose() {
    // Close all connections
    for (final connectionId in _connections.keys.toList()) {
      disconnect(connectionId);
    }
    
    _connectionController.close();
  }
}

/// SSH connection profile
class SSHProfile {
  final String name;
  final String host;
  final int port;
  final String username;
  final String? password;
  final String? privateKey;
  final String? passphrase;
  final Map<String, String>? environment;
  final bool useAgent;
  final String? proxyHost;
  final int? proxyPort;
  final DateTime createdAt;
  final DateTime? lastUsed;
  
  const SSHProfile({
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    this.password,
    this.privateKey,
    this.passphrase,
    this.environment,
    this.useAgent = false,
    this.proxyHost,
    this.proxyPort,
    required this.createdAt,
    this.lastUsed,
  });
  
  Map<String, dynamic> toJson() => {
    'name': name,
    'host': host,
    'port': port,
    'username': username,
    'password': password,
    'privateKey': privateKey,
    'passphrase': passphrase,
    'environment': environment,
    'useAgent': useAgent,
    'proxyHost': proxyHost,
    'proxyPort': proxyPort,
    'createdAt': createdAt.toIso8601String(),
    'lastUsed': lastUsed?.toIso8601String(),
  };
  
  factory SSHProfile.fromJson(Map<String, dynamic> json) => SSHProfile(
    name: json['name'],
    host: json['host'],
    port: json['port'],
    username: json['username'],
    password: json['password'],
    privateKey: json['privateKey'],
    passphrase: json['passphrase'],
    environment: json['environment'] != null
        ? Map<String, String>.from(json['environment'])
        : null,
    useAgent: json['useAgent'] ?? false,
    proxyHost: json['proxyHost'],
    proxyPort: json['proxyPort'],
    createdAt: DateTime.parse(json['createdAt']),
    lastUsed: json['lastUsed'] != null ? DateTime.parse(json['lastUsed']) : null,
  );
}

/// SSH connection information
class SSHConnectionInfo {
  final String id;
  final String host;
  final int port;
  final String username;
  final ConnectionStatus status;
  final DateTime connectedAt;
  final Map<String, String>? environment;
  
  const SSHConnectionInfo({
    required this.id,
    required this.host,
    required this.port,
    required this.username,
    required this.status,
    required this.connectedAt,
    this.environment,
  });
  
  SSHConnectionInfo copyWith({
    ConnectionStatus? status,
  }) {
    return SSHConnectionInfo(
      id: id,
      host: host,
      port: port,
      username: username,
      status: status ?? this.status,
      connectedAt: connectedAt,
      environment: environment,
    );
  }
}

/// Connection status
enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  failed,
}

/// SSH connection result
class SSHConnectionResult {
  final bool success;
  final String connectionId;
  final String message;
  final Object? error;
  
  const SSHConnectionResult({
    required this.success,
    required this.connectionId,
    required this.message,
    this.error,
  });
}

/// SSH connection event
class SSHConnectionEvent {
  final String connectionId;
  final ConnectionStatus status;
  final DateTime timestamp;
  
  const SSHConnectionEvent({
    required this.connectionId,
    required this.status,
    required this.timestamp,
  });
}

/// Recent connection
class RecentConnection {
  final String connectionId;
  final DateTime lastConnected;
  final SSHConnectionInfo? info;
  
  const RecentConnection({
    required this.connectionId,
    required this.lastConnected,
    this.info,
  });
}

/// SSH authentication error
class SSHAuthenticationError extends Error {
  final String message;
  
  SSHAuthenticationError(this.message);
  
  @override
  String toString() => 'SSHAuthenticationError: $message';
}