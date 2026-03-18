import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    // ใช้ Material Design 3
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary, // สีหลัก
      secondary: AppColors.secondary, // สีรอง
      surface: AppColors.surface, // สีพื้นผิว (Card, Dialog)
      background: AppColors.background, // สีพื้นหลัง
      error: AppColors.error, // สีแสดงข้อผิดพลาด
      onPrimary: AppColors.textOnPrimary, // สีข้อความบนพื้นสีหลัก
      onSecondary: AppColors.textPrimary, // สีข้อความบนพื้นสีรอง
      onSurface: AppColors.textPrimary, // สีข้อความบนพื้นผิว
      onBackground: AppColors.textPrimary, // สีข้อความบนพื้นหลัง
      onError: AppColors.textOnPrimary, // สีข้อความบนพื้นสีผิดพลาด
    ),
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary, // พื้นหลังสีส้ม
      foregroundColor: AppColors.textOnPrimary, // ไอคอนและข้อความสีขาว
      elevation: 0, // ไม่มีเงา (ดูแบน)
      centerTitle: true, // หัวข้อตรงกลาง
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent, // โปร่งใส
        statusBarIconBrightness: Brightness.light, // ไอคอนสีอ่อน
        statusBarBrightness: Brightness.dark, // ใช้กับ iOS
      ),
      titleTextStyle: TextStyle(
        color: AppColors.textOnPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        fontFamily: 'Prompt',
      ),
      iconTheme: IconThemeData(color: AppColors.textOnPrimary),
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      titleSmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: AppColors.textSecondary,
        fontFamily: 'Prompt',
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        fontFamily: 'Prompt',
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        fontFamily: 'Prompt',
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary, // พื้นหลังสีส้ม
        foregroundColor: AppColors.textOnPrimary, // ข้อความสีขาว
        elevation: 2, // ความสูงเงา
        shadowColor: AppColors.shadowMedium, // สีเงา
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12), // มุมมน 12px
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          fontFamily: 'Prompt',
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary, // ข้อความสีส้ม
        side: const BorderSide(
          color: AppColors.primary, // ขอบสีส้ม
          width: 2,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          fontFamily: 'Prompt',
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary, // ข้อความสีส้ม
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: 'Prompt',
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface, // พื้นหลังสีขาว
      elevation: 2, // เงาเบา
      shadowColor: AppColors.shadowLight, // สีเงาอ่อน
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12), // มุมมน
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, // มีพื้นหลัง
      fillColor: AppColors.surface, // พื้นหลังสีขาว
      // ขอบปกติ
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),

      // ขอบเมื่อไม่ได้โฟกัส
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),

      // ขอบเมื่อโฟกัส (คลิกเข้าไป) - สีส้ม
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),

      // ขอบเมื่อมีข้อผิดพลาด
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),

      // ขอบเมื่อมีข้อผิดพลาดและโฟกัส
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),

      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),

      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontFamily: 'Prompt',
      ),

      hintStyle: const TextStyle(
        color: AppColors.textLight,
        fontFamily: 'Prompt',
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface, // พื้นหลังสีขาว
      selectedItemColor: AppColors.primary, // เมนูที่เลือก: สีส้ม
      unselectedItemColor: AppColors.textSecondary, // เมนูที่ไม่เลือก: เทา
      selectedLabelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        fontFamily: 'Prompt',
      ),
      unselectedLabelStyle: TextStyle(fontFamily: 'Prompt'),
      type: BottomNavigationBarType.fixed, // แสดงข้อความเสมอ
      elevation: 8, // เงาเยอะหน่อย
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceVariant, // พื้นหลังเทาอ่อน
      selectedColor: AppColors.primary, // เลือกแล้วสีส้ม
      labelStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      secondaryLabelStyle: const TextStyle(
        color: AppColors.textOnPrimary,
        fontFamily: 'Prompt',
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20), // มุมมนมาก
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary, // พื้นหลังสีส้ม
      foregroundColor: AppColors.textOnPrimary, // ไอคอนสีขาว
      elevation: 4, // เงาปานกลาง
      shape: CircleBorder(), // รูปวงกลม
    ),
    iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 24),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        fontFamily: 'Prompt',
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        color: AppColors.textSecondary,
        fontFamily: 'Prompt',
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary, // พื้นหลังเทาเข้ม
      contentTextStyle: const TextStyle(
        color: AppColors.textOnPrimary, // ข้อความสีขาว
        fontFamily: 'Prompt',
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating, // ลอยขึ้นมา
    ),
  );
}
