/// ============================================================
/// Pagination Helper - For lazy loading data
/// ============================================================
class PaginationHelper {
  static const int defaultPageSize = 20;

  int _currentPage = 1;
  int _pageSize;
  bool _hasMore = true;
  List<dynamic> _items = [];

  PaginationHelper({int pageSize = defaultPageSize}) : _pageSize = pageSize;

  int get currentPage => _currentPage;
  int get pageSize => _pageSize;
  bool get hasMore => _hasMore;
  List<dynamic> get items => _items;

  /// Reset pagination to initial state
  void reset() {
    _currentPage = 1;
    _hasMore = true;
    _items = [];
  }

  /// Get offset for current page (1-based: page 1 = offset 0)
  int get offset => (_currentPage - 1) * _pageSize;

  /// Update items and check if there are more
  void updateItems(List<dynamic> newItems) {
    if (newItems.isEmpty) {
      _hasMore = false;
      return;
    }

    if (_currentPage == 1) {
      _items = newItems;
    } else {
      _items = [..._items, ...newItems];
    }

    // If we got fewer items than page size, no more data
    _hasMore = newItems.length >= _pageSize;
  }

  /// Move to next page
  void nextPage() {
    if (_hasMore) {
      _currentPage++;
    }
  }

  /// Check if should load more (when user scrolls near bottom)
  bool shouldLoadMore(int index) {
    // Should load more if we have more pages AND index is within last 5 items
    return _hasMore && index >= _items.length - 5 && index < _items.length;
  }

  // Static methods for traditional pagination
  /// Calculate total number of pages (1-based: page 1 is first page)
  static int calculatePageCount(int totalItems, int pageSize) {
    if (totalItems <= 0 || pageSize <= 0) return 0;
    return ((totalItems - 1) / pageSize).floor() + 1;
  }

  /// Calculate offset for a given page (1-based: page 1 = offset 0)
  static int calculateOffset(int page, int pageSize) {
    if (page < 1 || pageSize <= 0) return 0;
    return (page - 1) * pageSize;
  }

  /// Validate page number (1-based: page 1 is first page, 0 is invalid)
  /// Uses pageSize = 10 as default for validation
  static bool validatePageNumber(
    int page,
    int totalItems, {
    int pageSize = 10,
  }) {
    if (page < 1 || totalItems <= 0) return false;
    final totalPages = calculatePageCount(totalItems, pageSize);
    return page >= 1 && page <= totalPages;
  }

  /// Get page range for display - returns object with start and end
  static PageRange getPageRange(int page, int totalItems, int pageSize) {
    if (page < 1 || totalItems <= 0 || pageSize <= 0) {
      return PageRange(start: 1, end: 1);
    }

    final totalPages = ((totalItems - 1) / pageSize).floor() + 1;
    final halfSpread = (pageSize / 2).floor();

    int start = page - halfSpread;
    int end = page + halfSpread;

    // Handle edge cases at start (page 1)
    if (page == 1) {
      start = 1;
      end = pageSize > totalItems ? totalItems : pageSize;
    }
    // Handle edge cases at end (last page)
    else if (page >= totalPages) {
      start = totalPages - pageSize + 1;
      if (start < 1) start = 1;
      end = totalPages;
    }

    // Clamp to valid range
    if (start < 1) start = 1;
    if (end > totalPages) end = totalPages;

    return PageRange(start: start, end: end);
  }
}

/// Page range result
class PageRange {
  final int start;
  final int end;

  PageRange({required this.start, required this.end});
}

/// ============================================================
/// Page Result - Generic pagination result
/// ============================================================
class PageResult<T> {
  final List<T> items;
  final int totalCount;
  final bool hasMore;

  PageResult({
    required this.items,
    required this.totalCount,
    required this.hasMore,
  });

  factory PageResult.empty() =>
      PageResult(items: [], totalCount: 0, hasMore: false);
}
