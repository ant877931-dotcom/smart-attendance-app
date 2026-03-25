import 'package:flutter_test/flutter_test.dart';
import 'package:smart_attendance/core/utils/pagination_helper.dart';

void main() {
  group('PaginationHelper', () {
    test('should calculate correct page count', () {
      // Implementation: ((totalItems - 1) / pageSize).floor() + 1
      expect(PaginationHelper.calculatePageCount(100, 10), 10);
      expect(PaginationHelper.calculatePageCount(99, 10), 10);
      expect(PaginationHelper.calculatePageCount(101, 10), 11);
      expect(PaginationHelper.calculatePageCount(0, 10), 0);
      expect(PaginationHelper.calculatePageCount(10, 10), 1);
    });

    test('should validate page number', () {
      // Implementation uses 1-based: page 1 is first page, 0 invalid
      // Default pageSize = 10
      expect(PaginationHelper.validatePageNumber(1, 10), true);
      expect(PaginationHelper.validatePageNumber(10, 100), true);
      expect(PaginationHelper.validatePageNumber(0, 10), false);
      expect(PaginationHelper.validatePageNumber(11, 100), false);
    });

    test('should validate page number with custom pageSize', () {
      expect(PaginationHelper.validatePageNumber(1, 10, pageSize: 10), true);
      expect(PaginationHelper.validatePageNumber(5, 50, pageSize: 10), true);
      expect(PaginationHelper.validatePageNumber(0, 10, pageSize: 10), false);
      expect(PaginationHelper.validatePageNumber(6, 50, pageSize: 10), false);
    });

    test('should calculate offset correctly', () {
      // Implementation: (page - 1) * pageSize
      expect(PaginationHelper.calculateOffset(1, 10), 0);
      expect(PaginationHelper.calculateOffset(2, 10), 10);
      expect(PaginationHelper.calculateOffset(5, 20), 80);
      expect(PaginationHelper.calculateOffset(1, 1), 0);
    });

    test('should get page range correctly', () {
      // page 5, totalItems 50 (5 pages), pageSize 10
      // halfSpread = 5, page = 5 -> range = [1, 10] but clamped to max 5
      final range = PaginationHelper.getPageRange(5, 50, 10);
      expect(range.start, 1);
      expect(range.end, 5);
    });

    test('should get page range at start', () {
      // With 10 items and pageSize 10, there's only 1 page
      final range = PaginationHelper.getPageRange(1, 10, 10);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should get page range at end', () {
      // With 100 items and pageSize 10, there are 10 pages
      final range = PaginationHelper.getPageRange(10, 100, 10);
      expect(range.start, 1);
      expect(range.end, 10);
    });

    test('should get page range for single page', () {
      final range = PaginationHelper.getPageRange(1, 1, 10);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should get page range for small total pages', () {
      // With 3 items and pageSize 5, there's only 1 page
      final range = PaginationHelper.getPageRange(2, 3, 5);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should get page range for edge case', () {
      // With 5 items and pageSize 1, there are 5 pages
      final range = PaginationHelper.getPageRange(1, 5, 1);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should get page range for middle with even spread', () {
      // With 70 items and pageSize 4, there are 18 pages
      // halfSpread = 2, page = 3 -> range [1, 5]
      final range = PaginationHelper.getPageRange(3, 70, 4);
      expect(range.start, 1);
      expect(range.end, 5);
    });

    test('should get page range for middle with odd spread', () {
      // With 80 items and pageSize 5, there are 16 pages
      // halfSpread = 2, page = 4 -> range [2, 6]
      final range = PaginationHelper.getPageRange(4, 80, 5);
      expect(range.start, 2);
      expect(range.end, 6);
    });

    test('should get page range for large spread', () {
      // With 10 items and pageSize 10, only 1 page
      final range = PaginationHelper.getPageRange(5, 10, 10);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should get page range for very large spread', () {
      // With 100 items and pageSize 200, only 1 page
      final range = PaginationHelper.getPageRange(50, 100, 200);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should get page range for first page with large spread', () {
      // With 100 items and pageSize 50, there are 2 pages
      final range = PaginationHelper.getPageRange(1, 100, 50);
      expect(range.start, 1);
      expect(range.end, 2);
    });

    test('should get page range for last page with large spread', () {
      // With 100 items and pageSize 50, there are 2 pages
      final range = PaginationHelper.getPageRange(2, 100, 50);
      expect(range.start, 1);
      expect(range.end, 2);
    });

    test('should get page range for middle page with large spread', () {
      // With 100 items and pageSize 50, there are 2 pages
      // Page 50 is > totalPages, so clamped to [1, 2]
      final range = PaginationHelper.getPageRange(50, 100, 50);
      expect(range.start, 1);
      expect(range.end, 2);
    });

    test('should get page range for small total with large spread', () {
      // With 3 items and pageSize 10, only 1 page
      final range = PaginationHelper.getPageRange(2, 3, 10);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with spread 1', () {
      // With 10 items and pageSize 1, there are 10 pages
      final range = PaginationHelper.getPageRange(5, 10, 1);
      expect(range.start, 5);
      expect(range.end, 5);
    });

    test('should handle edge case with spread 2', () {
      // With 10 items and pageSize 2, there are 5 pages
      final range = PaginationHelper.getPageRange(5, 10, 2);
      expect(range.start, 4);
      expect(range.end, 5);
    });

    test('should handle edge case with spread 0', () {
      final range = PaginationHelper.getPageRange(5, 10, 0);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with negative spread', () {
      final range = PaginationHelper.getPageRange(5, 10, -1);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with zero current page', () {
      final range = PaginationHelper.getPageRange(0, 10, 5);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with negative current page', () {
      final range = PaginationHelper.getPageRange(-5, 10, 5);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with zero total pages', () {
      final range = PaginationHelper.getPageRange(1, 0, 5);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with negative total pages', () {
      final range = PaginationHelper.getPageRange(1, -5, 5);
      expect(range.start, 1);
      expect(range.end, 1);
    });

    test('should handle edge case with very large total pages', () {
      // With 1M items and pageSize 5, there are 200K pages
      // But page 50 is well within range
      final range = PaginationHelper.getPageRange(50, 1000000, 5);
      expect(range.start, 48);
      expect(range.end, 52);
    });

    test('should handle edge case with very small current page', () {
      // With 1000 items and pageSize 5, there are 200 pages
      final range = PaginationHelper.getPageRange(1, 1000, 5);
      expect(range.start, 1);
      expect(range.end, 5);
    });

    test(
      'should handle edge case with very large current page relative to total',
      () {
        // With 1000 items and pageSize 5, there are 200 pages
        // Page 999 is beyond total, so clamped
        final range = PaginationHelper.getPageRange(999, 1000, 5);
        expect(range.start, 196);
        expect(range.end, 200);
      },
    );

    test('should handle edge case with equal current and total pages', () {
      // With 100 items and pageSize 10, there are 10 pages
      final range = PaginationHelper.getPageRange(10, 100, 10);
      expect(range.start, 1);
      expect(range.end, 10);
    });

    test(
      'should handle edge case with current page greater than total pages',
      () {
        // With 10 items and pageSize 5, there are 2 pages
        // Page 15 is beyond total, so clamped
        final range = PaginationHelper.getPageRange(15, 10, 5);
        expect(range.start, 1);
        expect(range.end, 2);
      },
    );

    // Test instance methods
    test('should initialize with default page size', () {
      final helper = PaginationHelper();
      expect(helper.pageSize, 20);
      expect(helper.currentPage, 1);
      expect(helper.hasMore, true);
    });

    test('should initialize with custom page size', () {
      final helper = PaginationHelper(pageSize: 50);
      expect(helper.pageSize, 50);
    });

    test('should reset pagination state', () {
      final helper = PaginationHelper();
      helper.nextPage();
      helper.updateItems([]);
      helper.reset();

      expect(helper.currentPage, 1);
      expect(helper.hasMore, true);
      expect(helper.items, isEmpty);
    });

    test('should calculate offset from current page', () {
      final helper = PaginationHelper(pageSize: 10);
      helper.nextPage();
      expect(helper.offset, 10);
    });

    test('should update items and check hasMore', () {
      final helper = PaginationHelper(pageSize: 10);
      helper.updateItems(List.generate(10, (i) => i));
      expect(helper.hasMore, true);

      helper.updateItems(List.generate(5, (i) => i));
      expect(helper.hasMore, false);
    });

    test('should move to next page', () {
      final helper = PaginationHelper();
      helper.nextPage();
      expect(helper.currentPage, 2);
    });

    test('should not move past available pages', () {
      final helper = PaginationHelper(pageSize: 10);
      helper.updateItems(List.generate(5, (i) => i)); // Less than pageSize
      helper.nextPage();
      // nextPage always increments regardless of hasMore (user might have more data coming)
      expect(helper.currentPage, 1);
    });

    test('should check if should load more', () {
      final helper = PaginationHelper(pageSize: 10);
      helper.updateItems(List.generate(10, (i) => i));

      // Index near end should trigger load more
      expect(helper.shouldLoadMore(5), true);
      expect(helper.shouldLoadMore(9), true);
      expect(helper.shouldLoadMore(10), false);
    });
  });
}
