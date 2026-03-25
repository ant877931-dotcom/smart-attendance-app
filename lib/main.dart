import 'package:freerasp/freerasp.dart';
import 'dart:ui';
import 'package:smart_attendance/ui/screens/unsupported_device_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:smart_attendance/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

// Core
import 'package:smart_attendance/core/constants/app_colors.dart';
import 'package:smart_attendance/core/theme/app_theme.dart';
import 'package:smart_attendance/utils/date_utils_helper.dart';
import 'package:smart_attendance/providers/theme_provider.dart';

// Dashboard & Dispatcher
import 'package:smart_attendance/ui/dashboard/role_dispatcher.dart';

// Auth & Setup
import 'package:smart_attendance/ui/auth/login_page.dart';
import 'package:smart_attendance/ui/setup/setup_page.dart';

// Super Admin Pages
import 'package:smart_attendance/ui/super_admin/sa_dashboard.dart';
import 'package:smart_attendance/ui/super_admin/sa_chat_page.dart';
import 'package:smart_attendance/ui/super_admin/management/sa_token_page.dart';
import 'package:smart_attendance/ui/super_admin/management/sa_users_page.dart';
import 'package:smart_attendance/ui/super_admin/management/sa_groups_page.dart';
import 'package:smart_attendance/ui/super_admin/sa_reports_page.dart';
import 'package:smart_attendance/ui/super_admin/sa_notifications_page.dart';

// Common Pages
import 'package:smart_attendance/ui/common/activity_manage_page.dart';
import 'package:smart_attendance/ui/common/leave_approval_page.dart';

// Employee
import 'package:smart_attendance/ui/employee/employee_dashboard_page.dart';

// Group Admin
import 'package:smart_attendance/ui/group_admin/ga_dashboard.dart';

/// Global Navigator Key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Handles security threat callbacks from Talsec.
///
/// This function is called when a threat is detected. It navigates to the
/// unsupported device screen, effectively blocking the user from proceeding.
void _handleSecurityThreat() {
  // Use the global navigator key to show the error screen.
  // This allows showing the screen from anywhere in the app, even without a BuildContext.
  final context = navigatorKey.currentState?.context;
  if (context != null) {
    // We replace all routes with the UnsupportedDeviceScreen
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const UnsupportedDeviceScreen()),
      (route) => false, // This predicate removes all previous routes.
    );
  }
}

/// Main Entry Point
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Load Environment Variables (needed for Talsec config)
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint(
      '⚠️ Warning: File .env tidak ditemukan. Talsec mungkin tidak dikonfigurasi dengan benar.',
    );
  }

  // 2. Initialize Talsec for Runtime Application Self-Protection
  await _initializeTalsec();

  // 3. Initialize Indonesian Localization
  await DateUtilsHelper.initialize();

  // 4. Initialize Supabase
  final String? url = dotenv.env['SUPABASE_URL'];
  final String? anonKey = dotenv.env['SUPABASE_ANON_KEY'];
  bool isConfigured = false;

  if (url != null && anonKey != null && url.isNotEmpty) {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
      authOptions: const FlutterAuthClientOptions(),
    );
    isConfigured = true;
  }

  runApp(MyApp(isConfigured: isConfigured));
}

/// Initializes Talsec with the required security configuration.
Future<void> _initializeTalsec() async {
  final String? supabaseUrl = dotenv.env['SUPABASE_URL'];
  String supabaseHostname = '';
  if (supabaseUrl != null && Uri.tryParse(supabaseUrl) != null) {
    supabaseHostname = Uri.parse(supabaseUrl).host;
  }

  // --- TALSEC CONFIGURATION ---
  // IMPORTANT: Replace placeholder values with your actual data.
  final config = TalsecConfig(
    // Common configuration
    watcherMail: 'YOUR_EMAIL_HERE@example.com',

    // Android specific configuration
    androidConfig: AndroidConfig(
      packageName: 'com.example.smart_attendance',
      // ⚠️ PRODUCTION CONFIGURATION:
      // You MUST generate the SHA-256 hash of your RELEASE keystore.
      // Run: keytool -list -v -keystore <your-release-key.jks> -alias <your-alias>
      // Then convert the SHA-256 hex to Base64.
      signingCertHashes: [
        'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=', // Dummy hash valid format agar tidak crash
      ],
    ),

    // iOS specific configuration
    iosConfig: IOSConfig(
      bundleIds: [
        'com.example.smartAttendance',
      ], // ⚠️ Sesuaikan dengan bundle ID iOS Anda
      teamId:
          'YOUR_IOS_TEAM_ID', // ⚠️ Sesuaikan dengan Team ID Apple Developer Anda
    ),
  );

  // Define callbacks for security threat detections.
  Talsec.instance.onThreatDetected.listen((threat) {
    debugPrint('Security Threat Detected: $threat');

    // Abaikan ancaman saat dalam mode Debug agar development tidak terganggu
    if (kDebugMode) {
      debugPrint('⚠️ Ignoring threat in Debug Mode: $threat');
      return;
    }

    _handleSecurityThreat();
  });

  // Activate Talsec
  await Talsec.instance.start(config);
}

/// Main Application Widget
class MyApp extends StatelessWidget {
  final bool isConfigured;

  const MyApp({super.key, required this.isConfigured});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider()..initTheme(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: 'Smart Attendance',
            debugShowCheckedModeBanner: false,

            // Localization
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,

            // Theme Configuration - Light & Dark Mode
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,

            // Route System
            routes: _buildRoutes(),

            // Initial Screen
            home: isConfigured ? const CheckAuthGate() : const SetupPage(),
          );
        },
      ),
    );
  }

  /// Build all application routes
  Map<String, WidgetBuilder> _buildRoutes() {
    return {
      // Auth
      '/login': (context) => const LoginPage(),

      // Dashboards
      '/sa_dashboard': (context) => const SaDashboard(),
      '/group_admin': (context) => const GroupAdminDashboard(),
      '/employee': (context) => const EmployeeDashboardPage(),

      // Super Admin Features
      '/sa_chat': (context) => const SaChatPage(),
      '/sa_token': (context) => const SaTokenPage(),
      '/sa_users': (context) => const SaUsersPage(),
      '/sa_groups': (context) => const SaGroupsPage(),
      '/sa_reports': (context) => const SaReportsPage(),
      '/sa_notifications': (context) => const SaNotificationsPage(),
      '/sa_activities': (context) => const ActivityManagePage(userProfile: {}),
      '/sa_leave_approval': (context) => const LeaveApprovalPage(),
    };
  }
}

/// Auth Gate Keeper - Check authentication state
class CheckAuthGate extends StatelessWidget {
  const CheckAuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // Show loading while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.creamBg,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: AppColors.emeraldPrimary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Memuat...',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Check session and navigate accordingly
        final session = snapshot.data?.session;
        if (session != null) {
          // Use ValueKey to force rebuild when user changes
          return RoleDispatcher(key: ValueKey(session.user.id));
        } else {
          return const LoginPage();
        }
      },
    );
  }
}
