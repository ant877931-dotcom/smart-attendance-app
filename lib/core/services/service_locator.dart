import 'package:smart_attendance/core/services/auth_service.dart';
import 'package:smart_attendance/core/services/attendance_service.dart';
import 'package:smart_attendance/core/services/profile_service.dart';
import 'package:smart_attendance/core/services/notification_service.dart';
import 'package:smart_attendance/core/services/biometric_service.dart';
import 'package:smart_attendance/core/services/audit_service.dart';
import 'package:smart_attendance/core/services/theme_service.dart';
import 'package:smart_attendance/core/services/ai_service.dart';
import 'package:smart_attendance/core/services/export_service.dart';
import 'package:smart_attendance/core/services/location_service.dart';
import 'package:smart_attendance/core/services/organization_service.dart';

/// ============================================================
/// Service Locator - Dependency Injection
/// ============================================================
class ServiceLocator {
  ServiceLocator._();

  static final ServiceLocator _instance = ServiceLocator._();
  static ServiceLocator get instance => _instance;

  // Services - Lazy initialized
  AuthService? _authService;
  AttendanceService? _attendanceService;
  ProfileService? _profileService;
  NotificationService? _notificationService;
  BiometricService? _biometricService;
  AuditService? _auditService;
  AiService? _aiService;
  ExportService? _exportService;
  LocationService? _locationService;
  OrganizationService? _organizationService;

  // Getters with lazy initialization
  AuthService get authService => _authService ??= AuthService();
  AttendanceService get attendanceService =>
      _attendanceService ??= AttendanceService();
  ProfileService get profileService => _profileService ??= ProfileService();
  NotificationService get notificationService =>
      _notificationService ??= NotificationService();
  BiometricService get biometricService =>
      _biometricService ??= BiometricService();
  AuditService get auditService => _auditService ??= AuditService();
  AiService get aiService => _aiService ??= AiService();
  ExportService get exportService => _exportService ??= ExportService();
  LocationService get locationService => _locationService ??= LocationService();
  OrganizationService get organizationService =>
      _organizationService ??= OrganizationService();

  // Check if service is initialized
  bool get isAuthServiceInitialized => _authService != null;
  bool get isAttendanceServiceInitialized => _attendanceService != null;
  bool get isProfileServiceInitialized => _profileService != null;
  bool get isNotificationServiceInitialized => _notificationService != null;
  bool get isBiometricServiceInitialized => _biometricService != null;
  bool get isAuditServiceInitialized => _auditService != null;
  bool get isAiServiceInitialized => _aiService != null;
  bool get isExportServiceInitialized => _exportService != null;
  bool get isLocationServiceInitialized => _locationService != null;
  bool get isOrganizationServiceInitialized => _organizationService != null;

  /// Initialize all services (optional - for eager initialization)
  Future<void> initAll() async {
    _authService ??= AuthService();
    _attendanceService ??= AttendanceService();
    _profileService ??= ProfileService();
    _notificationService ??= NotificationService();
    _biometricService ??= BiometricService();
    _auditService ??= AuditService();
    _aiService ??= AiService();
    _exportService ??= ExportService();
    _locationService ??= LocationService();
    _organizationService ??= OrganizationService();
  }

  /// Reset all services (for testing or logout)
  void resetAll() {
    _authService = null;
    _attendanceService = null;
    _profileService = null;
    _notificationService = null;
    _biometricService = null;
    _auditService = null;
    _aiService = null;
    _exportService = null;
    _locationService = null;
    _organizationService = null;
  }

  /// Register a custom service (for testing or custom implementations)
  void registerService<T>(T service) {
    if (service is AuthService) {
      _authService = service;
    } else if (service is AttendanceService) {
      _attendanceService = service;
    } else if (service is ProfileService) {
      _profileService = service;
    } else if (service is NotificationService) {
      _notificationService = service;
    } else if (service is BiometricService) {
      _biometricService = service;
    } else if (service is AuditService) {
      _auditService = service;
    } else if (service is AiService) {
      _aiService = service;
    }
  }
}

/// ============================================================
/// Quick Access - Shortcuts for services
/// ============================================================
class S {
  S._();

  static ServiceLocator get _loc => ServiceLocator.instance;

  static AuthService get auth => _loc.authService;
  static AttendanceService get attendance => _loc.attendanceService;
  static ProfileService get profile => _loc.profileService;
  static NotificationService get notification => _loc.notificationService;
  static BiometricService get biometric => _loc.biometricService;
  static AuditService get audit => _loc.auditService;
  static AiService get ai => _loc.aiService;
}
