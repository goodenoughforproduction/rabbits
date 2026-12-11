import 'package:material_ui/material_ui.dart';

/// Neobrutalist look: flat saturated colors on cream, thick black outlines,
/// square corners, hard offset shadows with no blur, heavy type.
class Brutal {
  static const ink = Color(0xFF111111);
  static const paper = Color(0xFFFFF4E0);
  static const surface = Color(0xFFFFFFFF);
  static const yellow = Color(0xFFFFD93D);
  static const pink = Color(0xFFFF6B9D);
  static const blue = Color(0xFF6BCBFF);
  static const green = Color(0xFF7DFFB3);
  static const red = Color(0xFFFF4D4D);

  static const borderWidth = 3.0;
  static const radius = 6.0;
  static const shadowOffset = Offset(4, 4);

  static const border = BorderSide(color: ink, width: borderWidth);

  static final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: border,
  );

  static const shadow = [BoxShadow(color: ink, offset: shadowOffset)];

  static InputBorder inputBorder({Color color = ink}) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color, width: borderWidth),
  );
}

ThemeData buildBrutalTheme() {
  const scheme = ColorScheme.light(
    primary: Brutal.yellow,
    onPrimary: Brutal.ink,
    secondary: Brutal.pink,
    onSecondary: Brutal.ink,
    tertiary: Brutal.blue,
    onTertiary: Brutal.ink,
    error: Brutal.red,
    onError: Brutal.ink,
    surface: Brutal.paper,
    onSurface: Brutal.ink,
    outline: Brutal.ink,
    outlineVariant: Brutal.ink,
    surfaceContainerHighest: Brutal.surface,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = base.textTheme
      .apply(bodyColor: Brutal.ink, displayColor: Brutal.ink)
      .copyWith(
        titleLarge: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
          color: Brutal.ink,
        ),
        titleMedium: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: Brutal.ink,
        ),
        titleSmall: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: Brutal.ink,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Brutal.ink,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Brutal.ink,
        ),
        labelLarge: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          color: Brutal.ink,
        ),
      );

  final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(Brutal.shape);

  return base.copyWith(
    scaffoldBackgroundColor: Brutal.paper,
    canvasColor: Brutal.paper,
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Brutal.yellow,
      foregroundColor: Brutal.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
      shape: const Border(bottom: Brutal.border),
    ),
    iconTheme: const IconThemeData(color: Brutal.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? const Color(0xFFD9D2C3)
              : Brutal.pink,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? const Color(0xFF7A7568)
              : Brutal.ink,
        ),
        shape: buttonShape,
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.disabled)
                ? const Color(0xFF7A7568)
                : Brutal.ink,
            width: Brutal.borderWidth,
          ),
        ),
        elevation: const WidgetStatePropertyAll(0),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(Brutal.ink),
        shape: buttonShape,
        textStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(Brutal.ink),
        shape: buttonShape,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Brutal.pink,
      foregroundColor: Brutal.ink,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: Brutal.shape,
    ),
    cardTheme: CardThemeData(
      color: Brutal.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: Brutal.shape,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: Brutal.ink,
      textColor: Brutal.ink,
    ),
    dividerTheme: const DividerThemeData(
      color: Brutal.ink,
      thickness: Brutal.borderWidth,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? (s.contains(WidgetState.selected)
                  ? const Color(0xFFB9B3A3)
                  : const Color(0xFFE6E0D0))
            : (s.contains(WidgetState.selected)
                  ? Brutal.green
                  : Brutal.surface),
      ),
      checkColor: const WidgetStatePropertyAll(Brutal.ink),
      side: const BorderSide(color: Brutal.ink, width: Brutal.borderWidth),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Brutal.ink),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Brutal.green : Brutal.surface,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Brutal.ink),
      trackOutlineWidth: const WidgetStatePropertyAll(Brutal.borderWidth),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Brutal.surface,
      selectedColor: Brutal.blue,
      checkmarkColor: Brutal.ink,
      side: Brutal.border,
      shape: Brutal.shape,
      labelStyle: text.labelLarge,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? Brutal.blue : Brutal.surface,
        ),
        foregroundColor: const WidgetStatePropertyAll(Brutal.ink),
        side: const WidgetStatePropertyAll(Brutal.border),
        shape: buttonShape,
        textStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brutal.surface,
      border: Brutal.inputBorder(),
      enabledBorder: Brutal.inputBorder(),
      focusedBorder: Brutal.inputBorder(color: Brutal.pink),
      labelStyle: text.titleSmall,
      floatingLabelStyle: text.titleSmall,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Brutal.ink,
      selectionColor: Brutal.blue,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Brutal.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: Brutal.shape,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Brutal.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: Brutal.paper),
      shape: Brutal.shape,
      behavior: SnackBarBehavior.floating,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: Brutal.surface,
      shape: Brutal.shape,
      dialBackgroundColor: Brutal.paper,
      hourMinuteColor: Brutal.yellow,
      hourMinuteTextColor: Brutal.ink,
      dayPeriodColor: Brutal.blue,
      dayPeriodTextColor: Brutal.ink,
      dayPeriodBorderSide: Brutal.border,
      hourMinuteShape: Brutal.shape,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Brutal.surface,
      shape: Brutal.shape,
      headerBackgroundColor: Brutal.yellow,
      headerForegroundColor: Brutal.ink,
      todayBorder: Brutal.border,
      todayForegroundColor: const WidgetStatePropertyAll(Brutal.ink),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Brutal.pink : null,
      ),
      dayForegroundColor: const WidgetStatePropertyAll(Brutal.ink),
    ),
  );
}

/// A flat box with a thick outline and a hard offset shadow. Taps ink inside
/// the box, so it works as a list tile or a button surface.
class BrutalCard extends StatelessWidget {
  const BrutalCard({
    super.key,
    required this.child,
    this.color = Brutal.surface,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 20, 12),
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Brutal.radius),
          boxShadow: Brutal.shadow,
        ),
        child: Material(
          color: color,
          shape: Brutal.shape,
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}

/// Gives a button the hard offset shadow. Pass it a button whose own shape
/// is [Brutal.shape] so the shadow follows the outline.
class BrutalShadow extends StatelessWidget {
  const BrutalShadow({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Brutal.radius),
        boxShadow: Brutal.shadow,
      ),
      child: child,
    );
  }
}
