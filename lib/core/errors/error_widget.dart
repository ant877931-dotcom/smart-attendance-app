import 'package:flutter/material.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';
import 'package:smart_attendance/core/errors/exceptions.dart';

/// ============================================================
/// ERROR WIDGET
///
/// Reusable error display widget with user-friendly messages
/// ============================================================

class ErrorDisplayWidget extends StatelessWidget {
  final AppException? exception;
  final String? customMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onContactSupport;
  final bool showDebugInfo;

  const ErrorDisplayWidget({
    super.key,
    this.exception,
    this.customMessage,
    this.onRetry,
    this.onContactSupport,
    this.showDebugInfo = false,
  });

  @override
  Widget build(BuildContext context) {
    final message =
        customMessage ??
        (exception != null
            ? getFriendlyErrorMessage(exception!)
            : 'Terjadi kesalahan');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Error Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_getErrorIcon(), size: 40, color: AppColors.error),
            ),
            const SizedBox(height: 24),

            // Error Title
            Text(
              _getErrorTitle(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Error Message
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (onRetry != null)
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                if (onRetry != null && onContactSupport != null)
                  const SizedBox(width: 12),
                if (onContactSupport != null)
                  OutlinedButton.icon(
                    onPressed: onContactSupport,
                    icon: const Icon(Icons.support_agent, size: 18),
                    label: const Text('Hubungi Support'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.emeraldPrimary,
                      side: const BorderSide(color: AppColors.emeraldPrimary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
              ],
            ),

            // Debug Info (only in debug mode)
            if (showDebugInfo && exception != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Debug Info:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Code: ${exception!.code}',
                      style: TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      'Error: ${exception!.message}',
                      style: TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _getErrorIcon() {
    if (exception == null) return Icons.error_outline;

    switch (exception!.code) {
      case 'NO_INTERNET':
        return Icons.wifi_off;
      case 'LOCATION_ERROR':
        return Icons.location_off;
      case 'AUTH_ERROR':
        return Icons.lock_outline;
      case 'VALIDATION_ERROR':
        return Icons.warning_amber;
      case 'TIMEOUT':
        return Icons.timer_off;
      default:
        return Icons.error_outline;
    }
  }

  String _getErrorTitle() {
    if (exception == null) return 'Kesalahan';

    switch (exception!.code) {
      case 'NO_INTERNET':
        return 'Tidak Ada Koneksi';
      case 'LOCATION_ERROR':
        return 'Lokasi Tidak Ditemukan';
      case 'AUTH_ERROR':
        return 'Autentikasi Gagal';
      case 'VALIDATION_ERROR':
        return 'Data Tidak Valid';
      case 'TIMEOUT':
        return 'Permintaan Timeout';
      case 'SERVER_ERROR':
        return 'Server Sibuk';
      default:
        return 'Terjadi Kesalahan';
    }
  }
}

/// Error boundary widget for catching Flutter errors
/// Note: In Flutter, ErrorWidget automatically handles errors at widget level
/// For more complex error handling, use a state management solution
class ErrorBoundary extends StatelessWidget {
  final Widget child;
  final Widget? errorFallback;
  final VoidCallback? onRetry;

  const ErrorBoundary({
    super.key,
    required this.child,
    this.errorFallback,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorWidgetBuilder(
      fallback: errorFallback,
      onRetry: onRetry,
      child: child,
    );
  }
}

class ErrorWidgetBuilder extends StatefulWidget {
  final Widget child;
  final Widget? fallback;
  final VoidCallback? onRetry;

  const ErrorWidgetBuilder({
    super.key,
    required this.child,
    this.fallback,
    this.onRetry,
  });

  @override
  State<ErrorWidgetBuilder> createState() => _ErrorWidgetBuilderState();
}

class _ErrorWidgetBuilderState extends State<ErrorWidgetBuilder> {
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// Loading overlay widget
class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? message;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.emeraldPrimary,
                      ),
                      if (message != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          message!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Empty state widget
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: AppColors.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emeraldPrimary,
                  foregroundColor: Colors.white,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
