import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Ultra-minimalist dark mode color system
  static const Color background = Color(0xFF09090B); // Slate-950 (deep pitch black)
  static const Color surface = Color(0xFF18181B); // Slate-900 (dark surface)
  static const Color surfaceElevated = Color(0xFF27272A); // Slate-800 (elevated surface)
  
  static const Color textPrimary = Color(0xFFFAFAFA); // Off-white
  static const Color textSecondary = Color(0xFFA1A1AA); // Muted gray
  static const Color textMuted = Color(0xFF71717A); // Dark muted gray

  // Curated premium HSL-based gradient colors (Violet to Indigo)
  static const Color primary = Color(0xFF8B5CF6); // Violet-500
  static const Color secondary = Color(0xFF6366F1); // Indigo-500
  static const Color accent = Color(0xFFEC4899); // Pink-500

  // Standard gradients for card designs
  static const LinearGradient premiumGradient = LinearGradient(
    colors: [
      Color(0xFF1E1B4B), // Indigo-950
      Color(0xFF0F172A), // Slate-900
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardAccentGradient = LinearGradient(
    colors: [
      primary,
      secondary,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        surface: background,
        primary: primary,
        secondary: secondary,
        onSurface: textPrimary,
      ),
      textTheme: TextTheme(
        // Modern typography using Google Fonts (with system fallbacks)
        displayLarge: GoogleFonts.outfit(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
        displayMedium: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
        titleLarge: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: textPrimary,
          height: 1.6,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: textSecondary,
          height: 1.5,
        ),
        labelLarge: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textPrimary,
          letterSpacing: 0.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: GoogleFonts.inter(color: textMuted, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: surfaceElevated, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: surfaceElevated.withValues(alpha: 0.5), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: surfaceElevated.withValues(alpha: 0.4), width: 1),
        ),
        elevation: 0,
      ),
    );
  }

  // Premium Glassmorphism Decoration Helper
  static BoxDecoration glassDecoration({
    double opacity = 0.05,
    double blur = 16.0,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: opacity),
      borderRadius: borderRadius ?? BorderRadius.circular(24),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.08),
        width: 1.0,
      ),
    );
  }

  /// Dynamically generates visual slate/indigo gradients tailored to the learning topic
  static LinearGradient getGradientForTopic(String topicName) {
    final name = topicName.toLowerCase().trim();
    if (name.contains('nutrition') || name.contains('health') || name.contains('diet') || name.contains('fitness')) {
      return const LinearGradient(
        colors: [
          Color(0xFF042F1A), // Emerald-950
          Color(0xFF09090B), // Slate-950
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (name.contains('space') || name.contains('science') || name.contains('physics') || name.contains('astronomy')) {
      return const LinearGradient(
        colors: [
          Color(0xFF0F172A), // Slate-900
          Color(0xFF1E1B4B), // Indigo-950
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (name.contains('law') || name.contains('history') || name.contains('philosophy') || name.contains('polity')) {
      return const LinearGradient(
        colors: [
          Color(0xFF312E81), // Indigo-900
          Color(0xFF451A03), // Amber-950
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (name.contains('tech') || name.contains('computing') || name.contains('code') || name.contains('programming')) {
      return const LinearGradient(
        colors: [
          Color(0xFF1E293B), // Slate-800
          Color(0xFF020617), // Zinc-950
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    // Default premium fallback gradient (Dark Violet-Charcoal)
    return const LinearGradient(
      colors: [
        Color(0xFF1E152A), // Violet-950
        Color(0xFF09090B), // Slate-950
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  /// Returns customized premium accent highlights for key takeaway tags based on topic name
  static Color getAccentForTopic(String topicName) {
    final name = topicName.toLowerCase().trim();
    if (name.contains('nutrition') || name.contains('health') || name.contains('diet')) {
      return const Color(0xFF34D399); // Emerald-400
    } else if (name.contains('space') || name.contains('science') || name.contains('physics')) {
      return const Color(0xFF60A5FA); // Blue-400
    } else if (name.contains('law') || name.contains('history') || name.contains('philosophy')) {
      return const Color(0xFFFBBF24); // Amber-400
    } else if (name.contains('tech') || name.contains('computing') || name.contains('code')) {
      return const Color(0xFF38BDF8); // Sky-400
    }
    return const Color(0xFFEC4899); // Pink-400 (Default)
  }
}
