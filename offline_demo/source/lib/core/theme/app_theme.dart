import 'package:remind/offline.dart';
import 'package:flutter/material.dart';


class AppTheme {
  // ─── Color Palette ───
  static const Color primaryBlue = Color(0xFF5B8FD8);
  static const Color textPrimary = Color(0xFF243447);
  static const Color textSecondary = Color(0xFF7F8C8D);
  static const Color textLight = Color(0xFFBDC3C7);
  static const Color background = Color(0xFFF5F7FA);
  static const Color borderGrey = Color(0xFFE1E8ED);
  static const Color errorRed = Color(0xFFFF5252);
  static const Color infoCardBg = Color(0xFFEDF2F7);
  static const Color gradientAccent = Color.fromRGBO(124, 158, 217, 0.12);

  // ─── Gradient Palette (shared across entry-flow screens) ───
  static const Color gradBlueLight = Color(0xFF6BA3EE);
  static const Color gradBlueDark = Color(0xFF3D74C5);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [gradBlueLight, gradBlueDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Typography Legend ───
  static TextStyle get heading56 => TextStyle(fontFamily:'Outfit',
    fontSize: 56,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    height: 1.1,
    letterSpacing: -0.5,
  );

  static TextStyle get heading32 => TextStyle(fontFamily:'Outfit',
    fontSize: 32,
    fontWeight: FontWeight.w600,
    color: primaryBlue,
    height: 1.15,
    letterSpacing: -0.3,
  );

  static TextStyle get heading24_1 => TextStyle(fontFamily:'Outfit',
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    height: 1.25,
  );

  static TextStyle get heading24 => TextStyle(fontFamily:'Outfit',
    fontSize: 24,
    fontWeight: FontWeight.w500,
    color: textPrimary,
    height: 1.25,
  );

  static TextStyle get button18 => TextStyle(fontFamily:'Outfit',
    fontSize: 18,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  static TextStyle get body16 => TextStyle(fontFamily:'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: textSecondary,
    height: 1.45,
  );

  static TextStyle get label16 => TextStyle(fontFamily:'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: textPrimary,
  );

  static TextStyle get caption14 => TextStyle(fontFamily:'Outfit',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: textSecondary,
    height: 1.4,
  );

  static TextStyle get tiny12 => TextStyle(fontFamily:'Outfit',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: textLight,
    height: 1.5,
  );

  static TextStyle get privacy12 => TextStyle(fontFamily:'Outfit',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: textLight,
    height: 1.5,
  );

  // ─── Theme Data ───
  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,
    fontFamily: TextStyle(fontFamily:'Outfit',).fontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryBlue,
      primary: primaryBlue,
      error: errorRed,
      surface: Colors.white,
    ),
    textTheme: textTheme(
      TextTheme(
        displayLarge: heading56,
        displayMedium: heading32,
        headlineMedium: heading24,
        titleLarge: label16,
        bodyLarge: body16,
        bodyMedium: caption14,
        labelMedium: tiny12,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        textStyle: button18,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 16),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderGrey),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: primaryBlue, width: 1.5),
      ),
    ),
    // Explicit time picker theme prevents the keyboard-input mode from
    // inheriting the app-wide contentPadding:EdgeInsets.all(18) which
    // is too large for the picker's fixed-size input cells and causes
    // a RenderFlex overflow crash when the keyboard icon is tapped.
    timePickerTheme: TimePickerThemeData(
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        filled: true,
        fillColor: const Color(0xFFF0F4FF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primaryBlue),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primaryBlue, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderGrey),
        ),
      ),
    ),
  );
}
