import 'package:material_ui/material_ui.dart';

/// The colours of one theme, in light or dark.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.card,
    required this.ink,
    required this.mute,
    required this.line,
    required this.bar,
    required this.hero,
    required this.heroInk,
    required this.heroMute,
    required this.main,
    required this.onMain,
    required this.link,
    required this.tint,
    required this.income,
    required this.expense,
    required this.incomeBar,
    required this.expenseBar,
    required this.logoBg,
    required this.logoWing,
  });

  /// The screen behind the cards, the cards, and the text on both.
  final Color bg, card, ink, mute, line, bar;

  /// The one strong card at the top of Home.
  final Color hero, heroInk, heroMute;

  /// Buttons, links and selected rows.
  final Color main, onMain, link, tint;

  /// Income and expenses, as text and as bars.
  final Color income, expense, incomeBar, expenseBar;

  final Color logoBg, logoWing;

  Palette _with({
    Color? bg,
    Color? card,
    Color? line,
    Color? bar,
    Color? hero,
    Color? heroInk,
    Color? heroMute,
    Color? main,
    Color? onMain,
    Color? link,
    Color? tint,
    Color? logoBg,
    Color? logoWing,
  }) => Palette(
    bg: bg ?? this.bg,
    card: card ?? this.card,
    ink: ink,
    mute: mute,
    line: line ?? this.line,
    bar: bar ?? this.bar,
    hero: hero ?? this.hero,
    heroInk: heroInk ?? this.heroInk,
    heroMute: heroMute ?? this.heroMute,
    main: main ?? this.main,
    onMain: onMain ?? this.onMain,
    link: link ?? this.link,
    tint: tint ?? this.tint,
    income: income,
    expense: expense,
    incomeBar: incomeBar,
    expenseBar: expenseBar,
    logoBg: logoBg ?? this.logoBg,
    logoWing: logoWing ?? this.logoWing,
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

const _light = Palette(
  bg: Color(0xFFEEF4FB),
  card: Color(0xFFFFFFFF),
  ink: Color(0xFF14171C),
  mute: Color(0xFF5B626C),
  line: Color(0xFFD8E2EE),
  bar: Color(0xFFE1E9F3),
  hero: Color(0xFF14171C),
  heroInk: Color(0xFFFFFFFF),
  heroMute: Color(0xFFB4BBC6),
  main: Color(0xFF6AABF1),
  onMain: Color(0xFF071A33),
  link: Color(0xFF1264D1),
  tint: Color(0xFFDCEBFF),
  income: Color(0xFF008038),
  expense: Color(0xFFD3222E),
  incomeBar: Color(0xFF1FC46B),
  expenseBar: Color(0xFFF04848),
  logoBg: Color(0xFFDCEBFF),
  logoWing: Color(0xFF6AABF1),
);

const _dark = Palette(
  bg: Color(0xFF0D0F12),
  card: Color(0xFF191D23),
  ink: Color(0xFFF3F5F7),
  mute: Color(0xFFA3ABB7),
  line: Color(0xFF2D333C),
  bar: Color(0xFF2A3038),
  hero: Color(0xFF1259B8),
  heroInk: Color(0xFFFFFFFF),
  heroMute: Color(0xFFD5E6FF),
  main: Color(0xFF6AABF1),
  onMain: Color(0xFF0D0F12),
  link: Color(0xFF6AABF1),
  tint: Color(0xFF1A3354),
  income: Color(0xFF5BD391),
  expense: Color(0xFFFF8F85),
  incomeBar: Color(0xFF4CC985),
  expenseBar: Color(0xFFEA625C),
  logoBg: Color(0xFFDCEBFF),
  logoWing: Color(0xFF6AABF1),
);

/// The themes, by the name they are saved under: a light and a dark palette.
final Map<String, (Palette, Palette)> palettes = {
  'magpie': (_light, _dark),
  'cobalt': _pair(
    hero: const Color(0xFF1F4FFF),
    heroMute: const Color(0xFFDBE4FF),
    logoBg: const Color(0xFFC9D6FF),
    logoWing: const Color(0xFF1F4FFF),
    light: _light._with(
      bg: const Color(0xFFF2F4F8),
      main: const Color(0xFF1F4FFF),
      onMain: const Color(0xFFFFFFFF),
      link: const Color(0xFF1F4FFF),
      tint: const Color(0xFFE3EAFF),
    ),
    dark: _dark._with(
      main: const Color(0xFF86A4FF),
      link: const Color(0xFF86A4FF),
      tint: const Color(0xFF222D4D),
    ),
  ),
  'plum': _pair(
    hero: const Color(0xFF74145F),
    heroMute: const Color(0xFFF3C4EA),
    logoBg: const Color(0xFFF6CFE8),
    logoWing: const Color(0xFFA83593),
    light: _light._with(
      bg: const Color(0xFFF8F3F7),
      main: const Color(0xFFA81F94),
      onMain: const Color(0xFFFFFFFF),
      link: const Color(0xFFA81F94),
      tint: const Color(0xFFFFE3F9),
    ),
    dark: _dark._with(
      bg: const Color(0xFF140E13),
      card: const Color(0xFF221920),
      line: const Color(0xFF3B2C38),
      bar: const Color(0xFF352832),
      main: const Color(0xFFFF8FE6),
      onMain: const Color(0xFF1D0F1A),
      link: const Color(0xFFFF8FE6),
      tint: const Color(0xFF3D1D37),
    ),
  ),
  'marigold': _pair(
    hero: const Color(0xFFFFC72E),
    heroInk: const Color(0xFF1D1A12),
    heroMute: const Color(0xFF4F430F),
    logoBg: const Color(0xFFFFC72E),
    logoWing: const Color(0xFF7D7460),
    light: _light._with(
      bg: const Color(0xFFF4F4F2),
      main: const Color(0xFF1D1A12),
      onMain: const Color(0xFFFFC72E),
      link: const Color(0xFF1D1A12),
      tint: const Color(0xFFFFEDB5),
    ),
    dark: _dark._with(
      bg: const Color(0xFF0F0F0D),
      card: const Color(0xFF1D1C19),
      line: const Color(0xFF35332C),
      bar: const Color(0xFF302E28),
      main: const Color(0xFFFFC72E),
      onMain: const Color(0xFF1D1A12),
      link: const Color(0xFFFFC72E),
      tint: const Color(0xFF3B3112),
    ),
  ),
  'midnight': _pair(
    hero: const Color(0xFF4A2BE0),
    heroMute: const Color(0xFFE0DBFF),
    logoBg: const Color(0xFFCFC7FF),
    logoWing: const Color(0xFF5A3DF0),
    light: _light._with(
      bg: const Color(0xFFF4F3FA),
      main: const Color(0xFF5A3DF0),
      onMain: const Color(0xFFFFFFFF),
      link: const Color(0xFF5A3DF0),
      tint: const Color(0xFFEBE6FF),
    ),
    dark: _dark._with(
      bg: const Color(0xFF0E0C1D),
      card: const Color(0xFF1A1730),
      line: const Color(0xFF302B52),
      bar: const Color(0xFF2B2749),
      main: const Color(0xFFA99BFF),
      onMain: const Color(0xFF0E0C1D),
      link: const Color(0xFFA99BFF),
      tint: const Color(0xFF2B2559),
    ),
  ),
};

(Palette, Palette) _pair({
  required Color hero,
  required Color heroMute,
  required Color logoBg,
  required Color logoWing,
  required Palette light,
  required Palette dark,
  Color heroInk = const Color(0xFFFFFFFF),
}) {
  Palette finish(Palette p) => p._with(
    hero: hero,
    heroInk: heroInk,
    heroMute: heroMute,
    logoBg: logoBg,
    logoWing: logoWing,
  );
  return (finish(light), finish(dark));
}

extension PaletteOf on BuildContext {
  Palette get colors => Theme.of(this).extension<Palette>()!;
}

ThemeData buildTheme(Palette p, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: p.main, brightness: brightness)
      .copyWith(
        primary: p.link,
        onPrimary: p.card,
        surface: p.card,
        onSurface: p.ink,
        onSurfaceVariant: p.mute,
        outline: p.mute,
        outlineVariant: p.line,
        error: p.expense,
      );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    textTheme: _closeSet(ThemeData(brightness: brightness).textTheme)
        .apply(bodyColor: p.ink, displayColor: p.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: p.ink,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: p.card,
      hintStyle: TextStyle(color: p.mute),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(p.line),
      enabledBorder: border(p.line),
      focusedBorder: border(p.link, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.main,
        foregroundColor: p.onMain,
        minimumSize: const Size(64, 50),
        shape: rounded,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.link,
        minimumSize: const Size(48, 44),
        shape: rounded,
        textStyle: buttonText,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(color: p.bg, fontSize: 15),
      actionTextColor: p.bg,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
  );
}

/// Material spaces its body text out. Magpence keeps it tight.
TextTheme _closeSet(TextTheme t) => t.copyWith(
  bodyLarge: t.bodyLarge?.copyWith(letterSpacing: 0),
  bodyMedium: t.bodyMedium?.copyWith(letterSpacing: 0),
  bodySmall: t.bodySmall?.copyWith(letterSpacing: 0),
  labelLarge: t.labelLarge?.copyWith(letterSpacing: 0),
);
