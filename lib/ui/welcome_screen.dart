import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/currencies.dart';
import 'currency_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// What a new user sees: four pages about the app and one to start from.
/// The choice of currency comes after them.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _pages = [
    _Page(
      title: 'Know what’s\nsafe to spend.',
      text: 'Magpence shows how much you can use each day and stay in budget.',
      color: Brand.gold,
      ink: Brand.ink,
      button: Brand.ink,
      picture: _BirdPicture.new,
    ),
    _Page(
      title: 'See where\nit goes.',
      text: 'Your spending by category, for any month, any year or all time.',
      color: Brand.blue,
      ink: Color(0xFF071A33),
      button: Brand.ink,
      picture: _TowersPicture.new,
    ),
    _Page(
      title: 'Your bills,\nremembered.',
      text:
          'Rent, subscriptions and salary come up on their day. One tap adds '
          'them.',
      color: Brand.white,
      ink: Brand.ink,
      button: Brand.ink,
      picture: _CalendarPicture.new,
    ),
    _Page(
      title: 'It’s yours\nalone.',
      text:
          'No sign-up. Your records stay on this phone, and you can back them '
          'up.',
      color: Brand.deepBlue,
      ink: Brand.white,
      button: Brand.gold,
      picture: _ShieldPicture.new,
    ),
    _Page(
      title: 'Ready when\nyou are.',
      text: 'One quick question, then it’s all yours.',
      color: Brand.ink,
      ink: Brand.white,
      button: Brand.gold,
      picture: _StartPicture.new,
      start: true,
    ),
  ];

  final _controller = PageController();
  int _page = 0;

  /// Runs while a page comes in, so that a double tap goes one page further
  /// and not two.
  Timer? _turning;

  bool get _isTurning => _turning?.isActive ?? false;

  void _startTurning() => setState(() {
    _turning?.cancel();
    _turning = Timer(_turnTime, () => setState(() {}));
  });

  bool get _last => _page == _pages.length - 1;

  @override
  void dispose() {
    _turning?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _go(int page) {
    _startTurning();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: _turnTime,
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Goes to the next page, or on to the question from the last one.
  void _next() {
    if (_isTurning) return;
    if (!_last) return _go(_page + 1);
    _startTurning();
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const _CurrencyStep()));
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];
    final safe = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(_page - 1);
      },
      child: AnnotatedRegion(
        value: _barsOver(page.color),
        child: Scaffold(
          backgroundColor: page.color,
          body: Stack(
            children: [
              // A tap anywhere turns the page too, up to the last one. Only its
              // button goes on to the question.
              GestureDetector(
                onTap: _last ? null : _next,
                excludeFromSemantics: true,
                // A touch would stop the page halfway.
                child: AbsorbPointer(
                  absorbing: _isTurning,
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: _pages,
                  ),
                ),
              ),
              if (!_last)
                Positioned(
                  top: 35 + _below(safe.top),
                  right: safe.right + 14,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: page.ink,
                      minimumSize: const Size(48, 48),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _go(_pages.length - 1),
                    child: const Text('Skip'),
                  ),
                ),
              Positioned(
                right: safe.right + 24,
                bottom: safe.bottom + _buttonGap,
                child: _RingButton(
                  page: _page,
                  count: _pages.length,
                  color: page.button,
                  rest: page.button == Brand.ink
                      ? Brand.ink.withValues(alpha: 0.22)
                      : Brand.white.withValues(alpha: 0.3),
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clear bars at the top and bottom, with icons that show up on [color].
SystemUiOverlayStyle _barsOver(Color color, {Color? bottom}) {
  Brightness icons(Color behind) =>
      ThemeData.estimateBrightnessForColor(behind) == Brightness.dark
      ? Brightness.light
      : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons(color),
    statusBarBrightness: ThemeData.estimateBrightnessForColor(color),
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    systemNavigationBarIconBrightness: icons(bottom ?? color),
  );
}

/// How much further down the top of a page starts under a tall status bar.
double _below(double statusBar) => max(0, statusBar - 24);

const _turnTime = Duration(milliseconds: 350);
const _buttonSize = 76.0;
const _buttonGap = 30.0;
const _startLabel = 'Start using Magpence';
const _startStyle = TextStyle(
  fontSize: 18,
  height: 1.2,
  fontWeight: FontWeight.w700,
);

bool _sideways(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.landscape;

/// How large the button is on the last page. It gets taller with large text.
Size _startSize(BuildContext context) {
  final media = MediaQuery.of(context);
  final width = _sideways(context)
      ? media.size.width / 2 - media.padding.right - 48
      : media.size.width - 48;
  final label = TextPainter(
    text: TextSpan(
      text: _startLabel,
      style: DefaultTextStyle.of(context).style.merge(_startStyle),
    ),
    textScaler: media.textScaler,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width - 56);
  final height = max(_buttonSize, label.height + 36);
  label.dispose();
  return Size(width, height);
}

/// A round button with an arrow, in a ring that fills up page by page. On the
/// last page it stretches to say what it does.
class _RingButton extends StatelessWidget {
  const _RingButton({
    required this.page,
    required this.count,
    required this.color,
    required this.rest,
    required this.onPressed,
  });

  final int page;
  final int count;
  final Color color;

  /// The part of the ring that is not filled yet.
  final Color rest;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final last = page == count - 1;
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 400);
    const curve = Cubic(0.3, 1, 0.4, 1);
    final ink = color == Brand.ink ? Brand.gold : Brand.ink;
    final size = last ? _startSize(context) : const Size.square(_buttonSize);
    final button = Material(
      color: color,
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        // As wide as it will be, so the words do not move while it stretches.
        child: OverflowBox(
          minWidth: 0,
          minHeight: 0,
          maxWidth: last ? size.width - 56 : null,
          child: last
              ? Text(
                  _startLabel,
                  textAlign: TextAlign.center,
                  style: _startStyle.copyWith(color: ink),
                )
              : MagIcon('next', size: 28, weight: 2.4, color: ink),
        ),
      ),
    );
    return AnimatedContainer(
      duration: time,
      curve: curve,
      width: size.width,
      height: size.height,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: AnimatedOpacity(
              duration: time,
              opacity: last ? 0 : 1,
              child: TweenAnimationBuilder(
                duration: time,
                curve: Curves.ease,
                tween: Tween<double>(end: (page + 1) / count),
                builder: (_, filled, _) => CustomPaint(
                  size: const Size.square(_buttonSize),
                  painter: _RingPainter(filled, color, rest),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Semantics(
                button: true,
                value: 'Page ${page + 1} of $count',
                child: last
                    ? button
                    : Tooltip(message: 'Next page', child: button),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.filled, this.color, this.rest);

  final double filled;
  final Color color;
  final Color rest;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(4);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawOval(box, line..color = rest)
      ..drawArc(box, -pi / 2, 2 * pi * filled, false, line..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.filled != filled || old.color != color || old.rest != rest;
}

/// A headline and a sentence, with a large picture below them. On a phone on
/// its side the picture is next to them.
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.text,
    required this.color,
    required this.ink,
    required this.button,
    required this.picture,
    this.start = false,
  });

  final String title;
  final String text;
  final Color color;
  final Color ink;
  final Color button;
  final _Picture Function(double buttonRoom) picture;

  /// Whether the button is stretched on this page.
  final bool start;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final buttonHeight = start ? _startSize(context).height : _buttonSize;
    final buttonRoom = safe.bottom + _buttonGap + buttonHeight + 8;
    final sideways = _sideways(context);
    return ColoredBox(
      color: color,
      child: LayoutBuilder(
        builder: (context, box) {
          final short = box.maxHeight < 700;
          final titleSize = sideways
              ? 36.0
              : short
              ? 40.0
              : 50.0;
          final words = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Semantics(
                header: true,
                // Keeps its two lines on a narrow phone.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    semanticsLabel: title.replaceAll('\n', ' '),
                    // It is large already, and more would split its words.
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3),
                    style: TextStyle(
                      fontSize: titleSize,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.035 * titleSize,
                      color: ink,
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.textScalerOf(context).scale(320),
                ),
                child: Text(
                  text,
                  style: TextStyle(fontSize: 18, height: 1.4, color: ink),
                ),
              ),
            ],
          );
          final art = ClipRect(
            child: CustomPaint(
              // On its side, the button is under the words.
              painter: picture(sideways && !start ? 0 : buttonRoom),
              size: Size.infinite,
            ),
          );
          final top = (short ? 72 : 96) + _below(safe.top);
          if (sideways) {
            return Row(
              children: [
                Expanded(child: art),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: safe.right,
                      bottom: buttonRoom,
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(28, top, 28, 0),
                      child: words,
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: box.maxHeight - buttonRoom,
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(28, top, 28, 24),
                  child: words,
                ),
              ),
              Expanded(child: art),
            ],
          );
        },
      ),
    );
  }
}

/// A picture designed for the lower part of a phone screen of 390 by 844.
/// It grows and shrinks with the room there is, from the bottom left corner.
abstract class _Picture extends CustomPainter {
  const _Picture(this.buttonRoom);

  /// What the button takes up at the bottom, or 0 when it is elsewhere.
  final double buttonRoom;

  static const _width = 390.0;
  static const _height = 844.0;

  /// Where the drawings start.
  static const _top = 310.0;

  /// Smaller than this they are not worth showing.
  static const _smallest = 0.45;

  void draw(Canvas canvas);

  /// Where the drawing itself starts.
  double get top => _top;

  /// The corners of the drawing that must stay out of the button: each one is
  /// left of it or above it.
  List<Offset> get corners => const [];

  /// How much higher than in the design it is drawn, to stay above the button,
  /// which is higher up on some phones.
  double _lift(Size size, double scale) {
    if (buttonRoom == 0) return 0;
    final left = size.width - 24 - _buttonSize;
    return corners
        .where((c) => c.dx * scale > left)
        .fold(
          0,
          (lift, c) => max(lift, buttonRoom - 8 - (_height - c.dy) * scale),
        );
  }

  /// How large it is drawn, and how much higher than in the design. Null when
  /// there is no room worth using.
  (double, double)? _fit(Size size) {
    for (
      var scale = min(size.width / _width, size.height / (_height - _top));
      scale >= _smallest;
      scale -= 0.01
    ) {
      final lift = _lift(size, scale);
      if ((_height - top) * scale + lift <= size.height) return (scale, lift);
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fit = _fit(size);
    if (fit == null) return;
    final (scale, lift) = fit;
    canvas
      ..translate(0, size.height - _height * scale - lift)
      ..scale(scale);
    draw(canvas);
  }

  /// Draws the magpie at [at], as wide as [width].
  void bird(Canvas canvas, Offset at, double width) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(width / 548)
      ..translate(70, -92);
    paintMagpie(canvas);
    canvas.restore();
  }

  /// Draws a rounded box, with an ink line as wide as [line] on its edge.
  void outlined(
    Canvas canvas,
    Rect box,
    double radius,
    Color? fill,
    double? line,
  ) {
    final shape = RRect.fromRectAndRadius(box, Radius.circular(radius));
    if (fill != null) canvas.drawRRect(shape, Paint()..color = fill);
    if (line == null) return;
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..color = Brand.ink,
    );
  }

  /// Draws a round badge with an icon in it.
  void badge(
    Canvas canvas,
    Offset at,
    double radius,
    String icon, {
    Color fill = Brand.white,
    Color ink = Brand.ink,
  }) {
    canvas
      ..drawCircle(at, radius + 4, Paint()..color = Brand.ink)
      ..drawCircle(at, radius - 4, Paint()..color = fill);
    final size = radius * 1.1;
    paintIcon(canvas, icon, at - Offset(size / 2, size / 2), size, ink, 1.9);
  }

  /// Draws a coin with a dollar sign, turned by [degrees].
  void dollar(Canvas canvas, Offset at, double radius, double degrees) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(degrees * pi / 180)
      ..drawCircle(Offset.zero, radius + 3.5, Paint()..color = Brand.ink)
      ..drawCircle(Offset.zero, radius - 3.5, Paint()..color = Brand.gold)
      ..drawCircle(
        Offset.zero,
        radius * 0.72,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Brand.white.withValues(alpha: 0.6),
      );
    final sign = TextPainter(
      text: TextSpan(
        text: r'$',
        style: TextStyle(
          fontSize: radius * 1.085,
          height: 1,
          fontWeight: FontWeight.w900,
          color: Brand.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sign
      ..paint(canvas, Offset(-sign.width / 2, -sign.height / 2))
      ..dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Picture old) => old.buttonRoom != buttonRoom;
}

/// The magpie, larger than the screen.
class _BirdPicture extends _Picture {
  const _BirdPicture(super.buttonRoom);

  @override
  void draw(Canvas canvas) => bird(canvas, const Offset(-254, 322), 590);
}

/// Three towers of coins, for what went to transport, food and home.
class _TowersPicture extends _Picture {
  const _TowersPicture(super.buttonRoom);

  @override
  double get top => 400;

  // They run off the bottom, so they can only be left of the button.
  @override
  List<Offset> get corners => const [Offset(279, double.infinity)];

  @override
  void draw(Canvas canvas) {
    // The coins do not lie quite straight.
    const shifts = [4.0, -3.0, 2.0, 5.0, 6.0, -1.0];
    for (final (left, coins, first) in const [
      (10.0, 8, 0),
      (101.0, 15, 1),
      (192.0, 11, 3),
    ]) {
      for (var i = 0; i < coins; i++) {
        final shift = shifts[(first + i) % shifts.length];
        outlined(
          canvas,
          Rect.fromLTWH(left + shift, 858 - 26.0 * i, 78, 32),
          10,
          Brand.gold,
          6,
        );
      }
    }
    badge(canvas, const Offset(51, 624), 37, 'bus');
    badge(
      canvas,
      const Offset(142, 442),
      37,
      'food',
      fill: Brand.deepBlue,
      ink: Brand.white,
    );
    badge(canvas, const Offset(233, 546), 37, 'house');
  }
}

/// The first of the month, with the rent on it and a big tick.
class _CalendarPicture extends _Picture {
  const _CalendarPicture(super.buttonRoom);

  static const _page = Rect.fromLTWH(-70, 384, 334, 392);

  @override
  double get top => 354;

  @override
  List<Offset> get corners => const [Offset(269, 781), Offset(331, 737)];

  @override
  void draw(Canvas canvas) {
    final ink = Paint()..color = Brand.ink;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(_page, const Radius.circular(44)))
      ..drawRect(_page, Paint()..color = Brand.white)
      ..drawRect(
        const Rect.fromLTRB(-70, 384, 264, 472),
        Paint()..color = Brand.deepBlue,
      )
      ..restore()
      ..drawRect(const Rect.fromLTRB(-70, 467, 264, 477), ink);
    outlined(canvas, _page, 44, null, 10);
    for (final left in const [22.0, 178.0]) {
      outlined(canvas, Rect.fromLTWH(left, 354, 24, 62), 12, Brand.ink, null);
    }
    final day = TextPainter(
      text: const TextSpan(
        text: '1',
        style: TextStyle(
          fontSize: 250,
          height: 1,
          fontWeight: FontWeight.w900,
          color: Brand.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final line = day.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    day
      ..paint(canvas, Offset(70 - day.width / 2, 716 - line))
      ..dispose();
    badge(canvas, const Offset(186, 556), 48, 'house', fill: Brand.blue);
    const tick = Offset(266, 672);
    canvas
      ..drawCircle(tick, 65, ink)
      ..drawCircle(tick, 55, Paint()..color = Brand.gold)
      ..drawPath(
        Path()
          ..moveTo(240.8, 674.4)
          ..lineTo(260, 693.6)
          ..lineTo(293, 654),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Brand.ink,
      );
  }
}

/// A phone with a coin and a chart in it, in front of a large shield.
class _ShieldPicture extends _Picture {
  const _ShieldPicture(super.buttonRoom);

  static final _shield = parsePath(
    'M100 0C130 22 162 32 200 34V112C200 176 158 216 100 240'
    'C42 216 0 176 0 112V34C38 32 70 22 100 0Z',
  );
  static final _shade = parsePath('M100 0H210V250H60C112 180 128 90 100 0Z');

  @override
  double get top => 330;

  // Along its round side, down to the tip.
  @override
  List<Offset> get corners => const [
    Offset(319, 560),
    Offset(301, 640),
    Offset(270, 700),
    Offset(214, 750),
    Offset(133, 788),
  ];

  @override
  void draw(Canvas canvas) {
    canvas
      ..save()
      ..translate(-58, 336)
      ..scale(1.86)
      ..drawPath(_shield, Paint()..color = Brand.white)
      ..save()
      ..clipPath(_shield)
      ..drawPath(_shade, Paint()..color = Brand.blue)
      ..restore()
      ..drawPath(
        _shield,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.4
          ..strokeJoin = StrokeJoin.round
          ..color = Brand.ink,
      )
      ..restore();
    outlined(
      canvas,
      const Rect.fromLTWH(58, 414, 140, 254),
      30,
      Brand.gold,
      10,
    );
    outlined(canvas, const Rect.fromLTWH(106, 430, 44, 13), 6, Brand.ink, null);
    dollar(canvas, const Offset(128, 506), 36, -10);
    for (final (left, top, color) in const [
      (76.0, 594.0, Brand.white),
      (103.0, 566.0, Brand.deepBlue),
      (130.0, 608.0, Brand.white),
      (157.0, 584.0, Brand.white),
    ]) {
      outlined(
        canvas,
        Rect.fromLTRB(left, top, left + 22, 646),
        6,
        color,
        null,
      );
    }
  }
}

/// The magpie on a large coin, in the middle of the room above the button.
class _StartPicture extends _Picture {
  const _StartPicture(super.buttonRoom);

  static final _spark = parsePath(
    'M12 0C13 8 16 11 24 12C16 13 13 16 12 24C11 16 8 13 0 12C8 11 11 8 12 0Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    const area = Rect.fromLTRB(16, 330, 374, 676);
    final height = max(0.0, size.height - buttonRoom);
    final scale = min(size.width / _Picture._width, height / area.height);
    if (scale < _Picture._smallest) return;
    canvas
      ..translate(size.width / 2, height / 2)
      ..scale(scale)
      ..translate(-area.center.dx, -area.center.dy);
    draw(canvas);
  }

  @override
  void draw(Canvas canvas) {
    const middle = Offset(195, 510);
    canvas
      ..drawCircle(middle, 164, Paint()..color = const Color(0xFFFFE08A))
      ..drawCircle(middle, 150, Paint()..color = Brand.gold)
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: middle, radius: 150)));
    bird(canvas, const Offset(-7, 400), 330);
    canvas.restore();
    for (final (at, size, color) in const [
      (Offset(322, 330), 46.0, Brand.white),
      (Offset(22, 620), 34.0, Brand.blue),
      (Offset(44, 350), 20.0, Brand.gold),
    ]) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(size / 24)
        ..drawPath(_spark, Paint()..color = color)
        ..restore();
    }
  }
}

/// The one question: which currency to use.
class _CurrencyStep extends StatefulWidget {
  const _CurrencyStep();

  @override
  State<_CurrencyStep> createState() => _CurrencyStepState();
}

class _CurrencyStepState extends State<_CurrencyStep>
    with OneAtATime<_CurrencyStep> {
  late Currency _currency = currencyForCountry(
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );

  Future<void> _confirm() async {
    final navigator = Navigator.of(context);
    await context.readStore.setCurrency(_currency.code);
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final sideways = _sideways(context);
    final typing = media.viewInsets.bottom > 0;
    final room = media.size.height - media.viewInsets.bottom;
    // Whether the keyboard leaves too little room for more than the search.
    final tight = typing && room <= media.textScaler.scale(360);
    final answer = SafeArea(
      top: sideways,
      left: !sideways,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          typing ? 12 : 18,
          16,
          typing ? 12 : 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Expanded(
              child: CurrencyList(
                fromRegion: true,
                selected: _currency,
                onPick: (picked) => setState(() => _currency = picked),
              ),
            ),
            if (!tight)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(64, 58),
                  backgroundColor: Brand.gold,
                  foregroundColor: Brand.ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => once(_confirm),
                child: Text(
                  'Confirm ${_currency.name}',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
    return AnnotatedRegion(
      value: _barsOver(Brand.gold, bottom: context.colors.bg),
      child: Scaffold(
        body: sideways
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 4, child: _Question(_currency)),
                  Expanded(flex: 6, child: answer),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Only the words are left while typing, or not even those.
                  if (tight)
                    ColoredBox(
                      color: Brand.gold,
                      child: SizedBox(height: media.padding.top),
                    )
                  else if (typing)
                    _Question(_currency, wordsOnly: true)
                  else
                    SizedBox(
                      height: min(296, room * 0.36) + _below(media.padding.top),
                      child: _Question(_currency),
                    ),
                  Expanded(child: answer),
                ],
              ),
      ),
    );
  }
}

/// The question, with the symbol of [currency] as large as it goes and the
/// magpie looking at it.
class _Question extends StatelessWidget {
  const _Question(this.currency, {this.wordsOnly = false});

  final Currency currency;
  final bool wordsOnly;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final short = wordsOnly || MediaQuery.sizeOf(context).height < 700;
    final words = Padding(
      padding: EdgeInsets.fromLTRB(
        safe.left + 12,
        short ? safe.top + 8 : 40 + _below(safe.top),
        16,
        wordsOnly ? 8 : 0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            onPressed: () => Navigator.of(context).pop(),
            icon: const MagIcon('left', size: 26, color: Brand.ink),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Which currency do you use?',
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.3),
                style: const TextStyle(
                  fontSize: 25,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.75,
                  color: Brand.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return ColoredBox(
      color: Brand.gold,
      child: wordsOnly
          ? words
          : Column(
              children: [
                words,
                // The button below says the name of the currency.
                Expanded(
                  child: ExcludeSemantics(
                    child: LayoutBuilder(
                      builder: (_, box) => _symbol(box, safe.left),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _symbol(BoxConstraints box, double left) {
    // The design leaves 208 for these.
    final scale = min(1.0, box.maxHeight / 208);
    final size = (currency.symbol.length > 2 ? 92 : 150) * scale;
    return ClipRect(
      child: CustomPaint(
        painter: _LookingBackPainter(scale),
        child: Container(
          alignment: Alignment.bottomLeft,
          padding: EdgeInsets.only(
            left: left + 24,
            right: 158 * scale,
            bottom: 6 * scale,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              currency.symbol,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: size,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.05 * size,
                color: Brand.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The magpie at the right edge, facing left.
class _LookingBackPainter extends CustomPainter {
  const _LookingBackPainter(this.scale);

  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width + 78 * scale, size.height - 190 * scale)
      ..scale(-230 / 548 * scale, 230 / 548 * scale)
      ..translate(70, -92);
    paintMagpie(canvas);
  }

  @override
  bool shouldRepaint(_LookingBackPainter old) => old.scale != scale;
}
