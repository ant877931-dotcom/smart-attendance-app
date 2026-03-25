import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:smart_attendance/core/constants/app_colors.dart';

/// ============================================================
/// ACCESSIBILITY WIDGETS
///
/// Provides accessibility support:
/// - Semantic labels for screen readers
/// - Large text support
/// - High contrast mode
/// ============================================================

/// Accessible button with semantic label
class AccessibleButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Widget child;
  final String? semanticLabel;
  final bool isEnabled;
  final String? hint;

  const AccessibleButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.semanticLabel,
    this.isEnabled = true,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      hint: hint,
      enabled: isEnabled,
      button: true,
      child: InkWell(onTap: isEnabled ? onPressed : null, child: child),
    );
  }
}

/// Accessible text with customizable size
class AccessibleText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final double? fontSize;
  final FontWeight? fontWeight;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final String? semanticLabel;
  final bool isHeader;

  const AccessibleText(
    this.text, {
    super.key,
    this.style,
    this.fontSize,
    this.fontWeight,
    this.color,
    this.textAlign,
    this.maxLines,
    this.semanticLabel,
    this.isHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    // Get text scale factor from settings
    final scaleFactor = MediaQuery.textScalerOf(context).scale(1.0);

    // Calculate responsive font size
    final baseSize = fontSize ?? (isHeader ? 24 : 14);
    final responsiveSize = baseSize * scaleFactor;

    // Cap at maximum readable size
    final finalSize = responsiveSize.clamp(12.0, 32.0);

    return Semantics(
      label: semanticLabel ?? text,
      liveRegion: true,
      child: Text(
        text,
        style: (style ?? const TextStyle()).copyWith(
          fontSize: finalSize,
          fontWeight:
              fontWeight ?? (isHeader ? FontWeight.bold : FontWeight.normal),
          color: color ?? AppColors.textPrimary,
        ),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Accessible icon button
class AccessibleIconButton extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String semanticLabel;
  final String? hint;
  final double? iconSize;
  final Color? color;
  final bool isEnabled;

  const AccessibleIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.semanticLabel,
    this.hint,
    this.iconSize,
    this.color,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      hint: hint,
      enabled: isEnabled,
      button: true,
      child: IconButton(
        onPressed: isEnabled ? onPressed : null,
        icon: Icon(
          icon,
          size: iconSize ?? 24,
          color: isEnabled
              ? (color ?? AppColors.emeraldPrimary)
              : AppColors.textSecondary.withOpacity(0.5),
        ),
      ),
    );
  }
}

/// Accessible form field
class AccessibleFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? errorText;
  final bool isRequired;
  final int? maxLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final bool obscureText;

  const AccessibleFormField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.errorText,
    this.isRequired = false,
    this.maxLines = 1,
    this.keyboardType,
    this.onChanged,
    this.validator,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    final semanticLabel =
        '${label}${isRequired ? ', wajib diisi' : ''}${errorText != null ? ', error: $errorText' : ''}';
    return Semantics(
      label: semanticLabel,
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        onChanged: onChanged,
        validator: validator,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: isRequired ? '$label *' : label,
          hintText: hint,
          errorText: errorText,
          border: const OutlineInputBorder(),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.emeraldPrimary, width: 2),
          ),
        ),
      ),
    );
  }
}

/// High contrast wrapper
class HighContrastWrapper extends StatelessWidget {
  final Widget child;
  final bool enableHighContrast;

  const HighContrastWrapper({
    super.key,
    required this.child,
    this.enableHighContrast = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!enableHighContrast) return child;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.2)),
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          1.5,
          0,
          0,
          0,
          0,
          0,
          1.5,
          0,
          0,
          0,
          0,
          0,
          1.5,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: child,
      ),
    );
  }
}

/// Focusable widget for keyboard navigation
class AccessibleFocusable extends StatelessWidget {
  final Widget child;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool isSelected;

  const AccessibleFocusable({
    super.key,
    required this.child,
    required this.semanticLabel,
    this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      selected: isSelected,
      button: onTap != null,
      child: Focus(
        autofocus: isSelected,
        child: GestureDetector(onTap: onTap, child: child),
      ),
    );
  }
}

/// Skip link for screen readers
class SkipLink extends StatelessWidget {
  final VoidCallback onSkip;
  final String label;

  const SkipLink({
    super.key,
    required this.onSkip,
    this.label = 'Lewati ke konten utama',
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        onTap: onSkip,
        child: Container(
          padding: const EdgeInsets.all(12),
          color: AppColors.emeraldPrimary,
          child: Text(label, style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}

/// Announce for screen reader
class ScreenReaderAnnouncer {
  static void announce(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Semantics(liveRegion: true, child: Text(message)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

/// Accessibility settings provider
class AccessibilitySettings extends ChangeNotifier {
  bool _highContrast = false;
  double _textScale = 1.0;
  bool _reduceMotion = false;

  bool get highContrast => _highContrast;
  double get textScale => _textScale;
  bool get reduceMotion => _reduceMotion;

  void setHighContrast(bool value) {
    _highContrast = value;
    notifyListeners();
  }

  void setTextScale(double value) {
    _textScale = value.clamp(1.0, 2.0);
    notifyListeners();
  }

  void setReduceMotion(bool value) {
    _reduceMotion = value;
    notifyListeners();
  }
}
