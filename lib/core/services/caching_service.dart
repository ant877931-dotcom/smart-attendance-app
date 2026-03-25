import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================================
/// Caching Service - Performance Optimization
/// ============================================================
class CachingService {
  // Singleton
  static final CachingService _instance = CachingService._internal();
  factory CachingService() => _instance;
  CachingService._internal();

  // Cache config
  static const int _maxCacheSize = 50; // MB
  static const Duration _defaultExpiry = Duration(hours: 1);

  // In-memory cache for fast access
  final Map<String, _CacheEntry> _memoryCache = {};

  // ============================================================
  // CACHE OPERATIONS
  // ============================================================

  /// Save data to cache
  Future<bool> set(String key, dynamic value, {Duration? expiry}) async {
    try {
      final expiryTime = DateTime.now().add(expiry ?? _defaultExpiry);

      // Store in memory
      _memoryCache[key] = _CacheEntry(value: value, expiryTime: expiryTime);

      // Store in persistent storage
      final prefs = await SharedPreferences.getInstance();
      final cacheData = jsonEncode({
        'value': jsonEncode(value),
        'expiry': expiryTime.toIso8601String(),
      });

      await prefs.setString('cache_$key', cacheData);

      // Cleanup if needed
      await _cleanupIfNeeded();

      return true;
    } catch (e) {
      print('Cache set error: $e');
      return false;
    }
  }

  /// Get data from cache
  Future<dynamic> get(String key) async {
    try {
      // Check memory first
      final memoryEntry = _memoryCache[key];
      if (memoryEntry != null) {
        if (memoryEntry.isExpired) {
          _memoryCache.remove(key);
          await remove(key);
          return null;
        }
        return memoryEntry.value;
      }

      // Check persistent storage
      final prefs = await SharedPreferences.getInstance();
      final cacheData = prefs.getString('cache_$key');

      if (cacheData == null) return null;

      final decoded = jsonDecode(cacheData);
      final expiry = DateTime.parse(decoded['expiry']);

      if (DateTime.now().isAfter(expiry)) {
        await remove(key);
        return null;
      }

      // Restore to memory
      final value = jsonDecode(decoded['value']);
      _memoryCache[key] = _CacheEntry(value: value, expiryTime: expiry);

      return value;
    } catch (e) {
      print('Cache get error: $e');
      return null;
    }
  }

  /// Remove item from cache
  Future<bool> remove(String key) async {
    try {
      _memoryCache.remove(key);

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cache_$key');

      return true;
    } catch (e) {
      print('Cache remove error: $e');
      return false;
    }
  }

  /// Clear all cache
  Future<bool> clear() async {
    try {
      _memoryCache.clear();

      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith('cache_'));

      for (var key in keys) {
        await prefs.remove(key);
      }

      return true;
    } catch (e) {
      print('Cache clear error: $e');
      return false;
    }
  }

  /// Check if key exists in cache
  Future<bool> containsKey(String key) async {
    // Check memory
    if (_memoryCache.containsKey(key)) {
      final entry = _memoryCache[key];
      if (entry != null && !entry.isExpired) {
        return true;
      }
    }

    // Check persistent storage
    final prefs = await SharedPreferences.getInstance();
    final cacheData = prefs.getString('cache_$key');

    if (cacheData == null) return false;

    final decoded = jsonDecode(cacheData);
    final expiry = DateTime.parse(decoded['expiry']);

    if (DateTime.now().isAfter(expiry)) {
      await remove(key);
      return false;
    }

    return true;
  }

  // ============================================================
  // SPECIFIC CACHE METHODS
  // ============================================================

  /// Cache user profile
  Future<bool> cacheUserProfile(
    String userId,
    Map<String, dynamic> profile,
  ) async {
    return await set(
      'user_profile_$userId',
      profile,
      expiry: const Duration(hours: 24),
    );
  }

  /// Get cached user profile
  Future<Map<String, dynamic>?> getCachedUserProfile(String userId) async {
    final data = await get('user_profile_$userId');
    return data != null ? Map<String, dynamic>.from(data) : null;
  }

  /// Cache organization data
  Future<bool> cacheOrganization(String orgId, Map<String, dynamic> org) async {
    return await set(
      'organization_$orgId',
      org,
      expiry: const Duration(hours: 12),
    );
  }

  /// Get cached organization
  Future<Map<String, dynamic>?> getCachedOrganization(String orgId) async {
    final data = await get('organization_$orgId');
    return data != null ? Map<String, dynamic>.from(data) : null;
  }

  /// Cache attendance list
  Future<bool> cacheAttendanceList(
    String userId,
    List<dynamic> attendances,
  ) async {
    return await set(
      'attendance_$userId',
      attendances,
      expiry: const Duration(minutes: 30),
    );
  }

  /// Get cached attendance list
  Future<List<dynamic>?> getCachedAttendanceList(String userId) async {
    final data = await get('attendance_$userId');
    return data as List<dynamic>?;
  }

  // ============================================================
  // PRIVATE METHODS
  // ============================================================

  Future<void> _cleanupIfNeeded() async {
    // Remove expired entries from memory
    final expiredKeys = <String>[];
    for (var entry in _memoryCache.entries) {
      if (entry.value.isExpired) {
        expiredKeys.add(entry.key);
      }
    }
    for (var key in expiredKeys) {
      _memoryCache.remove(key);
    }

    // If memory cache is too large, remove oldest entries
    if (_memoryCache.length > 100) {
      final sortedEntries = _memoryCache.entries.toList()
        ..sort((a, b) => a.value.lastAccessed.compareTo(b.value.lastAccessed));

      // Remove oldest 20%
      final removeCount = (_memoryCache.length * 0.2).round();
      for (var i = 0; i < removeCount; i++) {
        _memoryCache.remove(sortedEntries[i].key);
      }
    }
  }
}

/// Cache entry helper class
class _CacheEntry {
  final dynamic value;
  final DateTime expiryTime;
  DateTime lastAccessed;

  _CacheEntry({required this.value, required this.expiryTime})
    : lastAccessed = DateTime.now();

  bool get isExpired => DateTime.now().isAfter(expiryTime);

  void updateAccess() {
    lastAccessed = DateTime.now();
  }
}

// Global instance
final cachingService = CachingService();
