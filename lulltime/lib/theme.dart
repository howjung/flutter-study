import 'package:flutter/material.dart';

// 디자인 토큰. 기준 문서: design-system/promise-time/MASTER.md ("프로젝트 조정" 절)
// 스타일: Minimalism & Swiss, 색: Sleep Tracker 팔레트(밤 인디고 + 꿈 보라)의 어두운 화면 값 (v28).
// 화면 코드는 여기 값이나 Theme.of(context)만 쓰고 색을 직접 적지 않는다.

abstract final class AppColors {
  // 다크 그레이 + 남색 기운. 순검정·순백은 대비가 너무 세서 피한다 (v28)
  static const primary = Color(0xFF8C93FF); // 밤 인디고 (어두운 바탕용으로 밝힘)
  static const onPrimary = Color(0xFF14152B);
  static const primaryContainer = Color(0xFF272A4F);
  static const onPrimaryContainer = Color(0xFFC9CCFF);
  static const night = Color(0xFF252850); // "남은 시간" 카드
  static const onNight = Color(0xFFE6E8F0);
  static const accent = Color(0xFFB79CFF); // 꿈 보라: 기록 완료 한 곳에만
  static const late = Color(0xFFF87171); // 늦음
  static const lateContainer = Color(0xFF3A1D24);
  static const lateBorder = Color(0xFF5C2A33);
  static const background = Color(0xFF121318);
  static const surface = Color(0xFF1C1E26);
  static const surfaceMuted = Color(0xFF262935); // 빈 칸, 진행 막대 바탕
  static const border = Color(0xFF2E3140);
  static const foreground = Color(0xFFE6E8F0);
  static const muted = Color(0xFFA4A9B8);
  static const subtle = Color(0xFF8B91A3);
}

/// 여백 단위 (4 · 8 · 12 · 16 · 24 · 32)
abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const page = 20.0; // 화면 좌우, 카드 안
  static const xl = 24.0;
  static const xxl = 32.0;
}

/// 둥글기
abstract final class AppRadius {
  static const card = 16.0;
  static const hero = 24.0;
  static const button = 14.0;
}

/// 전환 시간. "동작 줄이기"를 켜면 0으로 바꿔 쓴다.
abstract final class AppMotion {
  static const page = Duration(milliseconds: 220);
  static const press = Duration(milliseconds: 100);
  static const indicator = Duration(milliseconds: 200);

  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.of(context).disableAnimations ? Duration.zero : d;
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.primary,
    onSecondary: AppColors.onPrimary,
    tertiary: AppColors.accent,
    onTertiary: AppColors.onPrimary,
    error: AppColors.late,
    onError: AppColors.onPrimary,
    errorContainer: AppColors.lateContainer,
    onErrorContainer: AppColors.late,
    surface: AppColors.surface,
    onSurface: AppColors.foreground,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.surfaceMuted,
    outline: AppColors.subtle,
    outlineVariant: AppColors.border,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final t = base.textTheme;
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  );
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: t.copyWith(
      displaySmall: t.displaySmall?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineMedium: t.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: t.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: t.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.45),
      bodySmall: t.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: buttonText,
        disabledBackgroundColor: AppColors.surfaceMuted,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: buttonText,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.foreground,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primaryContainer,
      labelStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.foreground,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.hero)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.surfaceMuted,
      circularTrackColor: AppColors.surfaceMuted,
    ),
  );
}
