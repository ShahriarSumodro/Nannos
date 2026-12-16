import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Brand colours, shared with the website (apps/web/src/app/globals.css).
class C {
  static const ink = Color(0xFF1B1530);
  static const ink2 = Color(0xFF2B2445);
  static const cream = Color(0xFFFFF8EF);
  static const paper = Color(0xFFFFFFFF);
  static const sand = Color(0xFFF6ECDD);
  static const line = Color(0xFFEADFCE);
  static const muted = Color(0xFF5F5874);
  static const coral = Color(0xFFFF6B4A);
  static const coralDeep = Color(0xFFD9472A);
  static const mint = Color(0xFF7FDDB5);
  static const sky = Color(0xFF8CC8FF);
  static const lilac = Color(0xFFC3B1FF);
  static const butter = Color(0xFFFFD86B);
  static const blush = Color(0xFFF7B2C8);
  static const glow = Color(0xFF5CF2FF);
  static const success = Color(0xFF1F9D63);
  static const danger = Color(0xFFD8342B);
}

TextStyle display(double size, {FontWeight weight = FontWeight.w800, Color? color, double? height}) =>
    GoogleFonts.outfit(fontSize: size, fontWeight: weight, color: color ?? C.ink, height: height ?? 1.05, letterSpacing: -0.5);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.coral, primary: C.ink, secondary: C.coral, surface: C.cream, brightness: Brightness.light),
    scaffoldBackgroundColor: C.cream,
  );
  final text = GoogleFonts.workSansTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink);
  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: display(32),
      headlineMedium: display(26),
      headlineSmall: display(22, weight: FontWeight.w700),
      titleLarge: display(20, weight: FontWeight.w700),
      titleMedium: GoogleFonts.workSans(fontSize: 16, fontWeight: FontWeight.w600, color: C.ink),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: C.cream,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: display(22, weight: FontWeight.w700),
      iconTheme: const IconThemeData(color: C.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.ink,
        foregroundColor: C.cream,
        minimumSize: const Size(48, 54),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.workSans(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.ink,
        minimumSize: const Size(48, 54),
        side: const BorderSide(color: C.line, width: 1.5),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.workSans(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.coral, width: 2)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.paper,
      indicatorColor: C.butter,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(GoogleFonts.workSans(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.ink),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
  );
}

/// Rounded white card used across the app.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color = C.paper, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(26),
        border: color == C.paper ? Border.all(color: C.line) : null,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(26), onTap: onTap, child: box),
    );
  }
}
