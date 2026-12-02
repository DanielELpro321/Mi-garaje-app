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

ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.background,
  splashFactory: NoSplash.splashFactory,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: AppColors.red,
        brightness: Brightness.dark,
        surface: AppColors.surface,
      ).copyWith(
        primary: AppColors.red,
        onPrimary: Colors.white,
        secondary: AppColors.redGlow,
        onSurface: const Color(0xFFF2F5F9),
        outline: Colors.white.withValues(alpha: .18),
      ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: -1,
      color: AppColors.text,
    ),
    headlineSmall: TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: -.5,
      color: AppColors.text,
    ),
    titleLarge: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text),
    titleMedium: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
    bodyMedium: TextStyle(color: Color(0xFFD8DCE2)),
    labelSmall: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: ButtonStyle(
      foregroundColor: const WidgetStatePropertyAll(Colors.white),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontWeight: FontWeight.w700, letterSpacing: .2),
      ),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? Colors.white.withValues(alpha: .16)
            : null,
      ),
      backgroundBuilder: (context, states, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: states.contains(WidgetState.disabled)
                ? [
                    AppColors.red.withValues(alpha: .28),
                    AppColors.red.withValues(alpha: .18),
                  ]
                : const [AppColors.redGlow, AppColors.red, Color(0xFFB71C1C)],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: .22),
            width: .8,
          ),
          boxShadow: [
            if (!states.contains(WidgetState.disabled))
              BoxShadow(
                color: AppColors.red.withValues(alpha: .30),
                blurRadius: 22,
                offset: const Offset(0, 9),
                spreadRadius: -4,
              ),
          ],
        ),
        child: child,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.white.withValues(alpha: .045),
      side: BorderSide(color: Colors.white.withValues(alpha: .16)),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: Colors.white.withValues(alpha: .92),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
      overlayColor: Colors.white.withValues(alpha: .08),
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: Colors.white,
      highlightColor: Colors.white.withValues(alpha: .08),
    ),
  ),
  dividerTheme: DividerThemeData(
    color: Colors.white.withValues(alpha: .08),
    thickness: .7,
  ),
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? Colors.white
          : AppColors.muted,
    ),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? AppColors.red.withValues(alpha: .78)
          : Colors.white.withValues(alpha: .10),
    ),
    trackOutlineColor: WidgetStatePropertyAll(
      Colors.white.withValues(alpha: .16),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.surface2.withValues(alpha: .96),
    contentTextStyle: const TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w500,
    ),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
  ),
  popupMenuTheme: PopupMenuThemeData(
    color: AppColors.surface2.withValues(alpha: .98),
    surfaceTintColor: Colors.transparent,
    elevation: 16,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: Colors.white.withValues(alpha: .10)),
    ),
    textStyle: const TextStyle(color: Colors.white),
  ),
  datePickerTheme: DatePickerThemeData(
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    headerBackgroundColor: Colors.transparent,
    headerForegroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .055),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: .10)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: .10)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: AppColors.red, width: 1.1),
    ),
    labelStyle: const TextStyle(color: AppColors.muted),
    floatingLabelStyle: const TextStyle(color: AppColors.muted),
    hintStyle: TextStyle(color: AppColors.muted.withValues(alpha: .7)),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.red,
  ),
);
