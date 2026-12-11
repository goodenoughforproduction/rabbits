import 'package:material_ui/material_ui.dart';

/// Colors for one brightness of the neobrutalist look: flat saturated colors,
/// thick outlines, square corners, hard offset shadows with no blur.
///
/// The dark palette follows combination 276 of Sanzo Wada's "A Dictionary of
/// Color Combinations": Black, Eosine Pink, Yellow Green and Seashell Pink.
/// Only the raised surface and the dimmed disabled tones are derived.
/// Stored as a [ThemeExtension] so widgets read it with [Brutal.of].
class Brutal extends ThemeExtension<Brutal> {
  const Brutal({
    required this.brightness,
    required this.ink,
    required this.paper,
    required this.surface,
    required this.onAccent,
    required this.appBar,
    required this.action,
    required this.select,
    required this.done,
    required this.error,
    required this.disabledFill,
    required this.disabledText,
    required this.disabledOn,
    required this.disabledOff,
  });

  final Brightness brightness;

  /// Text, outlines and shadows.
  final Color ink;

  /// Screen background.
  final Color paper;

  /// Cards and inputs.
  final Color surface;

  /// Text and icons on top of the accent colors below.
  final Color onAccent;

  /// App bars.
  final Color appBar;

  /// Buttons.
  final Color action;

  /// Selected chips and segments.
  final Color select;

  /// Finished tasks, checked boxes, switches that are on.
  final Color done;

  final Color error;
  final Color disabledFill;
  final Color disabledText;
  final Color disabledOn;
  final Color disabledOff;

  static const light = Brutal(
    brightness: Brightness.light,
    ink: Color(0xFF111111),
    paper: Color(0xFFFFF4E0),
    surface: Color(0xFFFFFFFF),
    onAccent: Color(0xFF111111),
    appBar: Color(0xFFFFD93D),
    action: Color(0xFFFF6B9D),
    select: Color(0xFF6BCBFF),
    done: Color(0xFF7DFFB3),
    error: Color(0xFFC81E1E),
    disabledFill: Color(0xFFD9D2C3),
    disabledText: Color(0xFF7A7568),
    disabledOn: Color(0xFFB9B3A3),
    disabledOff: Color(0xFFE6E0D0),
  );

  static const dark = Brutal(
    brightness: Brightness.dark,
    ink: Color(0xFFFDD4BD), // Seashell Pink
    paper: Color(0xFF111314), // Black
    surface: Color(0xFF1C1F21), // derived: Black, lifted
    onAccent: Color(0xFF111314), // Black
    appBar: Color(0xFFF37F94), // Eosine Pink
    action: Color(0xFFAFD472), // Yellow Green
    select: Color(0xFFF37F94), // Eosine Pink
    done: Color(0xFFAFD472), // Yellow Green
    error: Color(0xFFF15A30), // Peach Red, combination 298
    disabledFill: Color(0xFF2A2D2F),
    disabledText: Color(0xFF80817F),
    disabledOn: Color(0xFF55633A),
    disabledOff: Color(0xFF23262A),
  );

  /// Card title style without a color. The card sets the text color, so the
  /// title stays readable on every fill.
  static const cardTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w800);

  static const borderWidth = 3.0;
  static const radius = 6.0;
  static const shadowOffset = Offset(4, 4);

  /// The palette of the current theme.
  static Brutal of(BuildContext context) =>
      Theme.of(context).extension<Brutal>()!;

  BorderSide get border => BorderSide(color: ink, width: borderWidth);

  RoundedRectangleBorder get shape => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: border,
  );

  List<BoxShadow> get shadow => [BoxShadow(color: ink, offset: shadowOffset)];

  InputBorder inputBorder([Color? color]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color ?? ink, width: borderWidth),
  );

  @override
  Brutal copyWith() => this;

  @override
  Brutal lerp(Brutal? other, double t) => t < 0.5 ? this : (other ?? this);
}

ThemeData buildBrutalTheme(Brutal p) {
  final dark = p.brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.appBar,
    onPrimary: p.onAccent,
    secondary: p.action,
    onSecondary: p.onAccent,
    tertiary: p.select,
    onTertiary: p.onAccent,
    error: p.error,
    onError: p.onAccent,
    surface: p.paper,
    onSurface: p.ink,
    outline: p.ink,
    outlineVariant: p.ink,
    surfaceContainerHighest: p.surface,
  );

  final base = ThemeData(
    colorScheme: scheme,
    brightness: p.brightness,
    useMaterial3: true,
  );
  TextStyle style(double size, FontWeight w, [double spacing = 0]) => TextStyle(
    fontSize: size,
    fontWeight: w,
    letterSpacing: spacing,
    color: p.ink,
  );
  final text = base.textTheme
      .apply(bodyColor: p.ink, displayColor: p.ink)
      .copyWith(
        titleLarge: style(22, FontWeight.w900, -0.3),
        titleMedium: style(17, FontWeight.w800),
        titleSmall: style(14, FontWeight.w800, 0.4),
        bodyLarge: style(16, FontWeight.w600),
        bodyMedium: style(14, FontWeight.w600),
        labelLarge: style(15, FontWeight.w900, 0.6),
      );

  final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(p.shape);
  bool off(Set<WidgetState> s) => s.contains(WidgetState.disabled);
  bool on(Set<WidgetState> s) => s.contains(WidgetState.selected);

  return base.copyWith(
    extensions: [p],
    scaffoldBackgroundColor: p.paper,
    canvasColor: p.paper,
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: p.appBar,
      foregroundColor: p.onAccent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: p.onAccent),
      actionsIconTheme: IconThemeData(color: p.onAccent),
      titleTextStyle: text.titleLarge?.copyWith(color: p.onAccent),
      shape: Border(bottom: p.border),
    ),
    iconTheme: IconThemeData(color: p.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => off(s) ? p.disabledFill : p.action,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => off(s) ? p.disabledText : p.onAccent,
        ),
        shape: buttonShape,
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: off(s) ? p.disabledText : p.ink,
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
        foregroundColor: WidgetStatePropertyAll(p.ink),
        shape: buttonShape,
        textStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(p.ink),
        shape: buttonShape,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.action,
      foregroundColor: p.onAccent,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: p.shape,
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: p.shape,
    ),
    listTileTheme: ListTileThemeData(iconColor: p.ink, textColor: p.ink),
    dividerTheme: DividerThemeData(color: p.ink, thickness: Brutal.borderWidth),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => off(s)
            ? (on(s) ? p.disabledOn : p.disabledOff)
            : (on(s) ? p.done : p.surface),
      ),
      checkColor: WidgetStatePropertyAll(p.onAccent),
      side: WidgetStateBorderSide.resolveWith(
        (s) => BorderSide(
          color: off(s) ? p.disabledText : p.ink,
          width: Brutal.borderWidth,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => dark && on(s) ? p.onAccent : p.ink,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => on(s) ? p.done : p.surface,
      ),
      trackOutlineColor: WidgetStatePropertyAll(p.ink),
      trackOutlineWidth: const WidgetStatePropertyAll(Brutal.borderWidth),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      selectedColor: p.select,
      checkmarkColor: p.onAccent,
      side: p.border,
      shape: p.shape,
      labelStyle: text.labelLarge,
      secondaryLabelStyle: text.labelLarge?.copyWith(color: p.onAccent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => on(s) ? p.select : p.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => on(s) ? p.onAccent : p.ink,
        ),
        side: WidgetStatePropertyAll(p.border),
        shape: buttonShape,
        textStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      border: p.inputBorder(),
      enabledBorder: p.inputBorder(),
      focusedBorder: p.inputBorder(p.action),
      labelStyle: text.titleSmall,
      floatingLabelStyle: text.titleSmall,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.ink,
      selectionColor: p.select.withValues(alpha: 0.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: p.shape,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: p.paper),
      shape: p.shape,
      behavior: SnackBarBehavior.floating,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: p.surface,
      shape: p.shape,
      dialBackgroundColor: p.paper,
      dialHandColor: p.select,
      dialTextColor: p.ink,
      hourMinuteColor: p.appBar,
      hourMinuteTextColor: p.onAccent,
      dayPeriodColor: p.select,
      dayPeriodTextColor: p.onAccent,
      dayPeriodBorderSide: p.border,
      hourMinuteShape: p.shape,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: p.surface,
      shape: p.shape,
      headerBackgroundColor: p.appBar,
      headerForegroundColor: p.onAccent,
      todayBorder: p.border,
      todayForegroundColor: WidgetStatePropertyAll(p.ink),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => on(s) ? p.select : null,
      ),
      dayForegroundColor: WidgetStateProperty.resolveWith(
        (s) => on(s) ? p.onAccent : p.ink,
      ),
    ),
  );
}

/// A flat box with a thick outline and a hard offset shadow. Taps ink inside
/// the box, so it works as a list tile or a button surface. [color] defaults
/// to the theme's surface color.
class BrutalCard extends StatelessWidget {
  const BrutalCard({
    super.key,
    required this.child,
    this.color,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 20, 12),
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final p = Brutal.of(context);
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Brutal.radius),
          boxShadow: p.shadow,
        ),
        child: Material(
          color: color ?? p.surface,
          shape: p.shape,
          clipBehavior: Clip.antiAlias,
          // Text on the accent colors stays dark in both themes.
          child: DefaultTextStyle.merge(
            style: TextStyle(color: color == null ? p.ink : p.onAccent),
            child: IconTheme.merge(
              data: IconThemeData(color: color == null ? p.ink : p.onAccent),
              child: ListTileTheme.merge(
                textColor: color == null ? p.ink : p.onAccent,
                iconColor: color == null ? p.ink : p.onAccent,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gives a button the hard offset shadow. Pass it a button whose own shape
/// is the theme's so the shadow follows the outline.
class BrutalShadow extends StatelessWidget {
  const BrutalShadow({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Brutal.radius),
        boxShadow: Brutal.of(context).shadow,
      ),
      child: child,
    );
  }
}
