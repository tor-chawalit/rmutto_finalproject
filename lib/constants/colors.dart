import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFFE63946);
  static const Color primaryLight = Color(0xFFEE5A65);
  static const Color primaryDark = Color(0xFFD62828);
  static const Color secondary = Color(0xFFF77F00);
  static const Color secondaryLight = Color(0xFFF99533);
  static const Color secondaryDark = Color(0xFFE06F00);
  static const Color accent = Color(0xFFFCBF49);
  static const Color background = Color(0xFFF8F9FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F3F5);
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textLight = Color(0xFFBDBDBD);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFF44336);
  static const Color warning = Color(0xFFFF9800);
  static const Color info = Color(0xFF2196F3);
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient redGradient = LinearGradient(
    colors: [Color(0xFFE63946), Color(0xFFFCBF49)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const Color shadowLight = Color(0x1A000000);
  static const Color shadowMedium = Color(0x33000000);
  static const Color border = Color(0xFFE0E0E0);
  static const Color borderLight = Color(0xFFEEEEEE);
  static const Color statusPending = Color(0xFFFCBF49);
  static const Color statusPreparing = Color(0xFF2196F3);
  static const Color statusReady = Color(0xFF4CAF50);
  static const Color statusCompleted = Color(0xFF9E9E9E);
  static const Color statusCancelled = Color(0xFFE63946);
  static const Color restaurantOpen = Color(0xFF4CAF50);
  static const Color restaurantClosed = Color(0xFFE63946);
}
