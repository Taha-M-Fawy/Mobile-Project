import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF090C14);
  static const Color bgDeep = Color(0xFF06080D);
  static const Color surface = Color(0xFF121726);
  static const Color surfaceTranslucent = Color(0xE8121726);
  static const Color border = Color(0xFF242E47);
  static const Color borderSubtle = Color(0xFF232A3E);
  static const Color red = Color(0xFFFF3B5C);
  static const Color redTop = Color(0xFFFF4968);
  static const Color redShadow = Color(0xFFB81D3A);
  static const Color blue = Color(0xFF2E9BFF);
  static const Color blueTop = Color(0xFF42A5FF);
  static const Color blueShadow = Color(0xFF165EAB);
  static const Color purple = Color(0xFFA855F7);
  static const Color purpleTop = Color(0xFFC084FC);
  static const Color purpleShadow = Color(0xFF7E22CE);
  static const Color purpleGlow = Color(0x33A855F7);
  static const Color amber = Color(0xFFFFB800);
  static const Color text = Color(0xFFF5F7FC);
  static const Color muted = Color(0xFF8E98B3);
  static const Color dimmed = Color(0xFF566079);
  static const Color gridLine = Color(0xFF131929);
}

class AppTheme {
  AppTheme._();

  static TextStyle display({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.text,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.chakraPetch(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle sans({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.text,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.surface,
        primary: AppColors.red,
        secondary: AppColors.blue,
      ),
      textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme),
    );
  }
}

/// Paints the 24x24 technical grid with a vertical fade toward the bottom.
class TechnicalGridPainter extends CustomPainter {
  const TechnicalGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double step = 24;
    final Paint paint = Paint()
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.gridLine.withValues(alpha: 0.7),
          AppColors.gridLine.withValues(alpha: 0.35),
          AppColors.gridLine.withValues(alpha: 0.0),
        ],
        stops: const [0.1, 0.7, 1.0],
      ).createShader(Offset.zero & size);

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints a horizontal dashed divider line.
class DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpace;
  final double strokeWidth;

  const DashedLinePainter({
    required this.color,
    this.dashWidth = 5,
    this.dashSpace = 4,
    this.strokeWidth = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;
    double startX = 0;
    final double y = size.height / 2;
    while (startX < size.width) {
      final double endX = (startX + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(startX, y), Offset(endX, y), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant DashedLinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashSpace != dashSpace ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Reusable square icon button matching `.icon-button` from the UI spec.
class ArenaIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const ArenaIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 19, color: AppColors.text),
          ),
        ),
      ),
    );
  }
}
