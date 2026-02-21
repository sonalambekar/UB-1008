import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized color palette for KrishiKarya — Modern Agricultural Theme
class KrishiColors {
  // Primary greens
  static const Color forestGreen = Color(0xFF2E7D32);
  static const Color cropGreen = Color(0xFF388E3C);
  static const Color lightGreen = Color(0xFF66BB6A);
  static const Color surfaceGreen = Color(0xFFE8F5E9);

  // Accent / warmth
  static const Color goldenWheat = Color(0xFFF9A825);
  static const Color amber = Color(0xFFFF8F00);
  static const Color warmCream = Color(0xFFFFFDE7);

  // Neutral
  static const Color darkText = Color(0xFF1A2E1A);
  static const Color bodyText = Color(0xFF4A5568);
  static const Color hintText = Color(0xFF9E9E9E);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color pageBg = Color(0xFFF5F7F5);
  static const Color divider = Color(0xFFE0E0E0);

  // Status
  static const Color statusPending = Color(0xFFFF8F00);
  static const Color statusActive = Color(0xFF388E3C);
  static const Color statusComplete = Color(0xFF1565C0);
  static const Color statusRejected = Color(0xFFC62828);
}

class AppTheme {
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KrishiColors.forestGreen,
        primary: KrishiColors.forestGreen,
        secondary: KrishiColors.goldenWheat,
        surface: KrishiColors.pageBg,
        onPrimary: Colors.white,
        onSecondary: KrishiColors.darkText,
      ),
      textTheme: GoogleFonts.poppinsTextTheme().copyWith(
        displayLarge: GoogleFonts.poppins(
            fontSize: 32, fontWeight: FontWeight.bold, color: KrishiColors.darkText),
        displayMedium: GoogleFonts.poppins(
            fontSize: 26, fontWeight: FontWeight.bold, color: KrishiColors.darkText),
        headlineMedium: GoogleFonts.poppins(
            fontSize: 20, fontWeight: FontWeight.w700, color: KrishiColors.darkText),
        titleLarge: GoogleFonts.poppins(
            fontSize: 18, fontWeight: FontWeight.w600, color: KrishiColors.darkText),
        titleMedium: GoogleFonts.poppins(
            fontSize: 15, fontWeight: FontWeight.w500, color: KrishiColors.darkText),
        bodyLarge: GoogleFonts.poppins(
            fontSize: 14, fontWeight: FontWeight.normal, color: KrishiColors.bodyText),
        bodyMedium: GoogleFonts.poppins(
            fontSize: 13, fontWeight: FontWeight.normal, color: KrishiColors.bodyText),
        labelLarge: GoogleFonts.poppins(
            fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: KrishiColors.forestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KrishiColors.forestGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KrishiColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KrishiColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KrishiColors.forestGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KrishiColors.statusRejected),
        ),
        hintStyle: GoogleFonts.poppins(color: KrishiColors.hintText, fontSize: 13),
        labelStyle: GoogleFonts.poppins(color: KrishiColors.bodyText, fontSize: 13),
      ),
      cardTheme: CardThemeData(
        color: KrishiColors.cardWhite,
        elevation: 2,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.only(bottom: 12),
      ),
      scaffoldBackgroundColor: KrishiColors.pageBg,
      dividerColor: KrishiColors.divider,
    );
  }
}

/// Reusable gradient button widget since ElevatedButton doesn't support gradients natively
class KrishiButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool isOutlined;

  const KrishiButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isOutlined) {
      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          side: const BorderSide(color: KrishiColors.forestGreen, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label,
            style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: KrishiColors.forestGreen)),
      );
    }
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: KrishiColors.forestGreen.withOpacity(0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: isLoading ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable section header with green left border accent
class KrishiSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const KrishiSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: subtitle != null ? 38 : 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [KrishiColors.forestGreen, KrishiColors.goldenWheat],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: KrishiColors.darkText)),
              if (subtitle != null)
                Text(subtitle!,
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: KrishiColors.hintText)),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

/// Status chip for session/milestone status
class KrishiStatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const KrishiStatusChip({super.key, required this.label, required this.color});

  static Color colorFor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'pending_payment':
        return KrishiColors.statusPending;
      case 'in_progress':
      case 'active':
        return KrishiColors.statusActive;
      case 'completed':
        return KrishiColors.statusComplete;
      case 'rejected':
        return KrishiColors.statusRejected;
      default:
        return KrishiColors.hintText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label.replaceAll('_', ' ').toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
