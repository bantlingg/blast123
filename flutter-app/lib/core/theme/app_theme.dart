import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ── Palette ─────────────────────────────────────────────────────────────────
class AppColors {
  AppColors._();

  // Backgrounds
  static const bg        = Color(0xFF0D1117);
  static const surface   = Color(0xFF161B22);
  static const surfaceAlt = Color(0xFF21262D);

  // Accents
  static const primary        = Color(0xFFFF6B35); // blast orange
  static const primaryDim     = Color(0xFF3D1A00);
  static const secondary      = Color(0xFF58A6FF); // steel blue
  static const secondaryDim   = Color(0xFF0D2137);

  // Status
  static const success = Color(0xFF3FB950);
  static const warning = Color(0xFFD29922);
  static const error   = Color(0xFFF85149);

  // Text
  static const textPrimary   = Color(0xFFE6EDF3);
  static const textSecondary = Color(0xFF8B949E);
  static const textDisabled  = Color(0xFF484F58);

  // Borders
  static const outline        = Color(0xFF30363D);
  static const outlineSubtle  = Color(0xFF21262D);
}

// ── Theme builder ────────────────────────────────────────────────────────────
class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const cs = ColorScheme(
      brightness: Brightness.dark,
      primary:           AppColors.primary,
      onPrimary:         Colors.white,
      primaryContainer:  AppColors.primaryDim,
      onPrimaryContainer: AppColors.primary,
      secondary:         AppColors.secondary,
      onSecondary:       Colors.white,
      secondaryContainer: AppColors.secondaryDim,
      onSecondaryContainer: AppColors.secondary,
      surface:           AppColors.surface,
      onSurface:         AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surfaceAlt,
      error:             AppColors.error,
      onError:           Colors.white,
      outline:           AppColors.outline,
      outlineVariant:    AppColors.outlineSubtle,
      shadow:            Colors.black,
      scrim:             Colors.black54,
      inverseSurface:    AppColors.textPrimary,
      onInverseSurface:  AppColors.bg,
      inversePrimary:    AppColors.primaryDim,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: AppColors.bg,

      // ── AppBar ──────────────────────────────────────────────────────────
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: AppColors.outline,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: AppColors.textSecondary),
      ),

      // ── Cards ───────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.outline, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),

      // ── List tiles ──────────────────────────────────────────────────────
      listTileTheme: const ListTileThemeData(
        tileColor: Colors.transparent,
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
        subtitleTextStyle: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),

      // ── Input fields ────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceAlt,
        hintStyle: const TextStyle(color: AppColors.textDisabled, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),

      // ── Filled buttons ──────────────────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      // ── Text buttons ────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.secondary,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),

      // ── Elevated buttons ────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surfaceAlt,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: AppColors.outline),
          ),
        ),
      ),

      // ── Dividers ────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: 1,
        space: 1,
      ),

      // ── Chips ───────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceAlt,
        labelStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        side: const BorderSide(color: AppColors.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        padding: EdgeInsets.zero,
      ),

      // ── Snack bars ──────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceAlt,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),

      // ── Typography ──────────────────────────────────────────────────────
      textTheme: const TextTheme(
        displayLarge:  TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, letterSpacing: -1),
        displayMedium: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        headlineLarge: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        headlineMedium:TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        titleLarge:    TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 17),
        titleMedium:   TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500, fontSize: 15),
        titleSmall:    TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500, fontSize: 13),
        bodyLarge:     TextStyle(color: AppColors.textPrimary, fontSize: 15),
        bodyMedium:    TextStyle(color: AppColors.textPrimary, fontSize: 14),
        bodySmall:     TextStyle(color: AppColors.textSecondary, fontSize: 12),
        labelLarge:    TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
        labelMedium:   TextStyle(color: AppColors.textSecondary, fontSize: 12),
        labelSmall:    TextStyle(color: AppColors.textDisabled, fontSize: 11),
      ),

      // ── Icon theme ──────────────────────────────────────────────────────
      iconTheme: const IconThemeData(color: AppColors.textSecondary, size: 22),

      // ── Progress indicator ──────────────────────────────────────────────
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
    );
  }
}

// ── Reusable UI components ───────────────────────────────────────────────────

/// Stat card used on metrics / event screens
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final Color? color;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            letterSpacing: 0.8,
          )),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: color ?? AppColors.textPrimary,
                height: 1,
              )),
              if (unit != null) ...[
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(unit!, style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  )),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Section header used throughout the app
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Text(title.toUpperCase(), style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 1.0,
          )),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Status badge (COMPLETED, ACTIVE, DRAFT, etc.)
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg) = _colors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  (Color, Color) _colors(String s) => switch (s) {
    'COMPLETED' => (AppColors.success, const Color(0xFF0A2A12)),
    'ACTIVE'    => (AppColors.secondary, const Color(0xFF0D2137)),
    'RUNNING'   => (AppColors.secondary, const Color(0xFF0D2137)),
    'FAILED'    => (AppColors.error, const Color(0xFF2A0A0A)),
    'NEEDS_REVIEW' => (AppColors.warning, const Color(0xFF2A1E00)),
    _           => (AppColors.textSecondary, AppColors.surfaceAlt),
  };
}

/// Empty state placeholder
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textDisabled),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ), textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDisabled,
              ), textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with retry
class ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  const ErrorState({super.key, required this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: AppColors.error),
            const SizedBox(height: 12),
            Text('Something went wrong',
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('$error', style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12),
                textAlign: TextAlign.center, maxLines: 3),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Separator line between list sections
class ListSeparator extends StatelessWidget {
  final String? label;
  const ListSeparator({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    if (label == null) {
      return const Divider(height: 1, indent: 16, endIndent: 16);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(label!.toUpperCase(), style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: AppColors.textDisabled,
        letterSpacing: 1.2,
      )),
    );
  }
}
