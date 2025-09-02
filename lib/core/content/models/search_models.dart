/// Search scope for content search
enum SearchScope {
  currentFile,
  openFiles,
  workspace,
}

/// Options for searching content
class SearchOptions {
  final bool caseSensitive;
  final bool wholeWord;
  final bool useRegex;
  final SearchScope scope;

  const SearchOptions({
    this.caseSensitive = false,
    this.wholeWord = false,
    this.useRegex = false,
    this.scope = SearchScope.currentFile,
  });
}

/// Result of a search operation
class SearchResult {
  final String filePath;
  final int line;
  final int column;
  final String matchedText;
  final String lineContent;

  const SearchResult({
    required this.filePath,
    required this.line,
    required this.column,
    required this.matchedText,
    required this.lineContent,
  });
}

/// Options for replacing content
class ReplaceOptions {
  final bool all;
  final bool preserveCase;
  final SearchScope scope;

  const ReplaceOptions({
    this.all = false,
    this.preserveCase = false,
    this.scope = SearchScope.currentFile,
  });
}