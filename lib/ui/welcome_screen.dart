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

/// What a new user sees: five pages about the app and one to start from.
/// The choice of currency comes after them.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _pages = [
    _Page(
      title: 'Keep an eye on\nyour money.',
      text: 'Magpence tracks what you spend, earn and keep.',
      color: Brand.gold,
      ink: Brand.ink,
      button: Brand.ink,
      picture: _BirdPicture.new,
      textWidth: 310,
    ),
    _Page(
      title: 'Know what’s\nsafe to spend.',
      text: 'Set a budget for the month and see how much you can use each day.',
      color: Brand.blue,
      ink: Color(0xFF071A33),
      button: Brand.ink,
      picture: _JarPicture.new,
    ),
    _Page(
      title: 'Bills that add\nthemselves.',
      text: 'Set up rent or salary once. Each one can wait for your OK.',
      color: Brand.white,
      ink: Brand.ink,
      button: Brand.ink,
      picture: _CalendarPicture.new,
    ),
    _Page(
      title: 'See where\nit goes.',
      text:
          'Compare your months and categories, and find your most expensive '
          'days.',
      color: Brand.gold,
      ink: Brand.ink,
      button: Brand.ink,
      picture: _LensPicture.new,
    ),
    _Page(
      title: 'It stays on\nyour phone.',
      text: 'No sign-up, and it works without the internet.',
      color: Brand.deepBlue,
      ink: Brand.white,
      button: Brand.gold,
      picture: _PhonePicture.new,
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
    this.textWidth = 320,
    this.start = false,
  });

  final String title;
  final String text;
  final Color color;
  final Color ink;
  final Color button;
  final _Picture Function(double buttonRoom) picture;

  /// How wide the sentence gets, for where its line breaks.
  final double textWidth;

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
                  maxWidth: MediaQuery.textScalerOf(context).scale(textWidth),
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
              painter: picture(buttonRoom),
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

  /// What the button takes up at the bottom.
  final double buttonRoom;

  static const _width = 390.0;
  static const _height = 844.0;

  /// Where the drawings start.
  static const _top = 310.0;

  /// Smaller than this they are not worth showing.
  static const _smallest = 0.45;

  void draw(Canvas canvas);

  double scaleFor(Size size) =>
      min(size.width / _width, size.height / (_height - _top));

  @override
  void paint(Canvas canvas, Size size) {
    final scale = scaleFor(size);
    if (scale < _smallest) return;
    canvas
      ..translate(0, size.height - _height * scale)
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

  /// Draws a bar of a chart from [at] down to [bottom].
  void bar(Canvas canvas, Offset at, double width, double bottom, Color color) {
    final corner = Radius.circular(width / 5);
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        at.dx,
        at.dy,
        at.dx + width,
        bottom,
        topLeft: corner,
        topRight: corner,
      ),
      Paint()..color = color,
    );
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

/// A jar of coins with a dashed line for the limit, and a coin about to drop.
class _JarPicture extends _Picture {
  const _JarPicture(super.buttonRoom);

  @override
  void draw(Canvas canvas) {
    const glass = Rect.fromLTWH(-60, 462, 322, 440);
    outlined(canvas, glass, 58, Brand.white, null);
    // The coins do not lie quite straight.
    const shifts = [4.0, -3.0, 2.0, 5.0, 6.0, -1.0];
    for (final (left, coins, first) in const [
      (-46.0, 11, 4),
      (50.0, 9, 5),
      (146.0, 10, 0),
    ]) {
      for (var i = 0; i < coins; i++) {
        final shift = shifts[(first + i) % shifts.length];
        outlined(
          canvas,
          Rect.fromLTWH(left + shift, 858 - 26.0 * i, 92, 32),
          10,
          Brand.gold,
          6,
        );
      }
    }
    for (var x = -60.0; x < glass.right; x += 34) {
      canvas.drawRect(
        Rect.fromLTRB(x, 562.5, min(x + 20, glass.right), 569.5),
        Paint()..color = Brand.deepBlue,
      );
    }
    outlined(canvas, glass, 58, null, 10);
    outlined(
      canvas,
      const Rect.fromLTWH(-40, 424, 282, 50),
      20,
      Brand.white,
      10,
    );
    dollar(canvas, const Offset(150, 360), 46, -14);
  }
}

/// A calendar with a coin that comes back every month.
class _CalendarPicture extends _Picture {
  const _CalendarPicture(super.buttonRoom);

  static const _page = Rect.fromLTWH(-70, 366, 410, 346);
  static final _heads = parsePath(
    'M236 558L276 566L270 526ZM142 608L102 600L108 640Z',
  );
  static final _arcs = parsePath(
    'M121.5 550A75 75 0 0 1 258 554M256.5 616A75 75 0 0 1 120 612',
  );

  /// Where the drawing ends, with a little room below it.
  static const _bottom = 724.0;

  /// How large it can be next to the button.
  double _besideButton(Size size) =>
      (size.width - _buttonSize - 32) / (_page.right + 5);

  /// Next to the button or above it, whichever leaves it larger.
  @override
  double scaleFor(Size size) => min(
    super.scaleFor(size),
    max(_besideButton(size), (size.height - buttonRoom) / (_bottom - 330)),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final scale = scaleFor(size);
    if (scale <= 0) return;
    // Kept above the button, which is higher up on some phones.
    if (scale > _besideButton(size)) {
      final gap = (_Picture._height - _bottom) * scale;
      canvas.translate(0, -max(0.0, buttonRoom - gap));
    }
    super.paint(canvas, size);
  }

  @override
  void draw(Canvas canvas) {
    final blue = Paint()..color = Brand.deepBlue;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(_page, const Radius.circular(46)))
      ..drawRect(_page, Paint()..color = Brand.white);
    for (final top in const [488.0, 558.0, 628.0]) {
      for (var left = -34.0; left < _page.right; left += 66) {
        outlined(
          canvas,
          Rect.fromLTWH(left, top, 50, 50),
          14,
          const Color(0xFFD3E5FB),
          null,
        );
      }
    }
    canvas
      ..drawRect(const Rect.fromLTRB(-70, 366, 340, 460), blue)
      ..restore();
    outlined(canvas, _page, 46, null, 10);
    canvas.drawRect(
      const Rect.fromLTRB(-70, 455, 340, 465),
      Paint()..color = Brand.ink,
    );
    for (final left in const [56.0, 226.0]) {
      outlined(canvas, Rect.fromLTWH(left, 336, 24, 62), 12, Brand.ink, null);
    }
    const middle = Offset(189, 583);
    canvas
      ..drawCircle(middle, 98, Paint()..color = Brand.white)
      ..drawPath(
        _arcs,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15
          ..strokeCap = StrokeCap.round
          ..color = Brand.deepBlue,
      )
      ..drawPath(_heads, blue)
      ..drawPath(
        _heads,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeJoin = StrokeJoin.round
          ..color = Brand.deepBlue,
      );
    dollar(canvas, middle, 48, 0);
  }
}

/// A magnifying glass over a bar chart.
class _LensPicture extends _Picture {
  const _LensPicture(super.buttonRoom);

  @override
  void draw(Canvas canvas) {
    for (final (left, top) in const [
      (-22.0, 640.0),
      (38.0, 550.0),
      (98.0, 680.0),
      (158.0, 600.0),
      (218.0, 510.0),
    ]) {
      bar(canvas, Offset(left, top), 42, 870, Brand.white);
    }
    const middle = Offset(176, 514);
    canvas
      ..drawLine(
        const Offset(84, 616),
        const Offset(-24, 736),
        Paint()
          ..strokeWidth = 46
          ..strokeCap = StrokeCap.round
          ..color = Brand.ink,
      )
      ..drawCircle(middle, 146, Paint()..color = Brand.ink)
      ..drawCircle(middle, 126, Paint()..color = Brand.white)
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: middle, radius: 126)));
    bar(canvas, const Offset(62, 490), 60, 600, Brand.blue);
    bar(canvas, const Offset(146, 424), 60, 600, Brand.deepBlue);
    bar(canvas, const Offset(230, 520), 60, 600, Brand.blue);
    canvas.restore();
  }
}

/// A phone with a coin and a chart in it, behind a shield.
class _PhonePicture extends _Picture {
  const _PhonePicture(super.buttonRoom);

  static final _shield = parsePath(
    'M100 0C130 22 162 32 200 34V112C200 176 158 216 100 240'
    'C42 216 0 176 0 112V34C38 32 70 22 100 0Z',
  );
  static final _shade = parsePath('M100 0H210V250H60C112 180 128 90 100 0Z');
  static final _keyhole = parsePath(
    'M0 -26a19 19 0 0 1 10 35.2l5 25a5 5 0 0 1 -5 6h-20a5 5 0 0 1 -5 -6'
    'l5 -25A19 19 0 0 1 0 -26Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (scaleFor(size) < _Picture._smallest) return;
    super.paint(canvas, size);
    // Kept above the button, which is higher up on some phones.
    const shieldBottom = 738.0;
    final room = buttonRoom / scaleFor(size);
    final lift = max(0.0, shieldBottom - (_Picture._height - room));
    canvas
      ..translate(176, 518 - lift)
      ..scale(0.88)
      ..drawPath(_shield, Paint()..color = Brand.white)
      ..drawPath(
        _shield,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18.2
          ..strokeJoin = StrokeJoin.round
          ..color = Brand.white,
      )
      ..save()
      ..clipPath(_shield)
      ..drawPath(_shade, Paint()..color = Brand.blue)
      ..restore()
      ..translate(100, 116)
      ..scale(1.15)
      ..drawPath(_keyhole, Paint()..color = Brand.ink);
  }

  @override
  void draw(Canvas canvas) {
    final phone = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-110, 312, 382, 700),
      const Radius.circular(62),
    );
    final glass = phone.deflate(10);
    canvas
      ..drawRRect(phone, Paint()..color = Brand.ink)
      ..drawRRect(glass, Paint()..color = Brand.gold)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(35, 337, 92, 26),
          const Radius.circular(13),
        ),
        Paint()..color = Brand.ink,
      )
      ..save()
      ..clipRRect(glass);
    for (final (left, top, color) in const [
      (-20.0, 700.0, Brand.white),
      (38.0, 624.0, Brand.white),
      (96.0, 674.0, Brand.deepBlue),
      (154.0, 766.0, Brand.white),
      (212.0, 798.0, Brand.white),
    ]) {
      bar(canvas, Offset(left, top), 42, 870, color);
    }
    canvas.restore();
    dollar(canvas, const Offset(92, 498), 60, -14);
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
