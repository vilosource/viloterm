/// Abstract interface for workspace operations
abstract class IWorkspaceService {
  /// Gets the current workspace path
  String? get currentWorkspacePath;
  
  /// Opens a workspace directory
  Future<void> openWorkspace(String path);
  
  /// Closes the current workspace
  Future<void> closeWorkspace();
  
  /// Gets recent workspaces
  Future<List<String>> getRecentWorkspaces();
  
  /// Adds a workspace to recent list
  Future<void> addToRecentWorkspaces(String path);
  
  /// Checks if a path is a valid workspace
  Future<bool> isValidWorkspace(String path);
  
  /// Creates a new workspace
  Future<void> createWorkspace(String path);
  
  /// Gets workspace settings
  Future<Map<String, dynamic>> getWorkspaceSettings();
  
  /// Saves workspace settings
  Future<void> saveWorkspaceSettings(Map<String, dynamic> settings);
}