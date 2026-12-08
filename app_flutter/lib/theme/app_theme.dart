import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

const appSystemOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

ThemeData buildAppTheme() {
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: Colors.white.withValues(alpha: .07)),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: NoSplash.splashFactory,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          brightness: Brightness.dark,
          surface: AppColors.surface,
        ).copyWith(
          primary: AppColors.accent,
          onPrimary: Colors.white,
          secondary: AppColors.cyan,
          onSurface: AppColors.text,
          outline: Colors.white.withValues(alpha: .14),
          error: AppColors.red,
        ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
        color: AppColors.text,
      ),
      headlineSmall: TextStyle(
        fontWeight: FontWeight.w700,
        letterSpacing: -.5,
        color: AppColors.text,
      ),
      titleLarge: TextStyle(
        fontWeight: FontWeight.w600,
        letterSpacing: -.4,
        color: AppColors.text,
      ),
      titleMedium: TextStyle(
        fontWeight: FontWeight.w500,
        letterSpacing: -.2,
        color: AppColors.text,
      ),
      bodyLarge: TextStyle(color: AppColors.text, letterSpacing: -.2),
      bodyMedium: TextStyle(color: Color(0xFFD5DAE5), letterSpacing: -.1),
      labelSmall: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(Colors.white),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        minimumSize: const WidgetStatePropertyAll(Size(0, 50)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5),
        ),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed)
              ? Colors.white.withValues(alpha: .14)
              : null,
        ),
        backgroundBuilder: (context, states, child) {
          final disabled = states.contains(WidgetState.disabled);
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: disabled ? null : AppColors.accentGradient,
              color: disabled ? Colors.white.withValues(alpha: .08) : null,
              border: Border.all(
                color: Colors.white.withValues(alpha: disabled ? .06 : .28),
                width: .8,
              ),
              boxShadow: [
                if (!disabled)
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: .35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                    spreadRadius: -10,
                  ),
              ],
            ),
            child: child,
          );
        },
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        backgroundColor: Colors.white.withValues(alpha: .06),
        side: BorderSide(color: Colors.white.withValues(alpha: .14), width: .8),
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accentBright,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
        overlayColor: Colors.white.withValues(alpha: .08),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.text,
        highlightColor: Colors.white.withValues(alpha: .08),
      ),
    ),
    iconTheme: const IconThemeData(color: AppColors.text),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.accentBright,
      textColor: AppColors.text,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: .6),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent
            : Colors.white.withValues(alpha: .14),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(34)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surface2.withValues(alpha: .96),
      contentTextStyle: const TextStyle(
        color: AppColors.text,
        fontWeight: FontWeight.w500,
      ),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: .1)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: const Color(0xF21A1E29),
      surfaceTintColor: Colors.transparent,
      elevation: 20,
      shadowColor: Colors.black,
      iconColor: AppColors.muted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: .1)),
      ),
      textStyle: const TextStyle(color: AppColors.text, fontSize: 15),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: Colors.transparent,
      headerForegroundColor: AppColors.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: .06),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.red, width: 1),
      ),
      labelStyle: const TextStyle(color: AppColors.muted),
      floatingLabelStyle: const TextStyle(color: AppColors.accentBright),
      hintStyle: TextStyle(color: AppColors.muted.withValues(alpha: .7)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: Color(0x14FFFFFF),
    ),
  );
}
