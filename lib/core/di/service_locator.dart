import 'package:smart_attendance/core/services/api_service.dart';
import 'package:smart_attendance/core/services/auth_service.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/core/services/notification_service.dart';
import 'package:smart_attendance/core/services/profile_service.dart';
import 'package:smart_attendance/core/services/geofence_service.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';
import 'package:smart_attendance/core/services/caching_service.dart';
import 'package:smart_attendance/core/services/audit_service.dart';

/// ============================================================
/// DEPENDENCY INJECTION
///
/// Manual service locator pattern (no external packages needed)
/// ============================================================

class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();

  final Map<Type, dynamic> _services = {};
  final Map<Type, dynamic Function()> _factories = {};

  /// Register a service
  void registerSingleton<T>(T instance) {
    _services[T] = instance;
  }

  /// Register a factory (creates new instance each time)
  void registerFactory<T>(T Function() factory) {
    _factories[T] = factory;
  }

  /// Get a service
  T get<T>() {
    // Check for singleton
    if (_services.containsKey(T)) {
      return _services[T] as T;
    }

    // Check for factory
    if (_factories.containsKey(T)) {
      return _factories[T]!() as T;
    }

    throw Exception('Service $T not registered');
  }

  /// Check if service is registered
  bool isRegistered<T>() {
    return _services.containsKey(T) || _factories.containsKey(T);
  }

  /// Reset all services
  void reset() {
    _services.clear();
    _factories.clear();
  }
}

/// Global instance
final sl = ServiceLocator();

/// Initialize all dependencies
Future<void> initDependencies() async {
  // Register services as singletons
  sl.registerSingleton<ApiService>(ApiService());
  sl.registerSingleton<AuthService>(AuthService());
  sl.registerSingleton<AttendanceService>(AttendanceService());
  sl.registerSingleton<ProfileService>(ProfileService());
  sl.registerSingleton<NotificationService>(NotificationService());
  sl.registerSingleton<GeofenceService>(GeofenceService());
  sl.registerSingleton<BiometricService>(BiometricService());
  sl.registerSingleton<CachingService>(CachingService());
  sl.registerSingleton<AuditService>(AuditService());

  print('✅ All dependencies initialized');
}

// Shortcuts for common services
ApiService get api => sl.get<ApiService>();
AuthService get auth => sl.get<AuthService>();
AttendanceService get attendance => sl.get<AttendanceService>();
ProfileService get profile => sl.get<ProfileService>();
NotificationService get notifications => sl.get<NotificationService>();
GeofenceService get geofence => sl.get<GeofenceService>();
BiometricService get biometric => sl.get<BiometricService>();
CachingService get cache => sl.get<CachingService>();
AuditService get audit => sl.get<AuditService>();
