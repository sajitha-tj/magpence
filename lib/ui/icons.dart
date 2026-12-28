import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

/// Magpence's own line icons, drawn on a 24 by 24 grid.
const _paths = <String, String>{
  // Categories and accounts
  'food': 'M7 3v8M4.5 3v4.5a2.5 2.5 0 0 0 5 0V3M7 11v10M17 3c-2 1-3 3.5-3 6.5V13h3m0-10v18',
  'cart': 'M3 10h18l-2 10H5L3 10zM8 10l3-6M16 10l-3-6',
  'bus': 'M5 4h14v13H5zM5 11h14M8 17v3M16 17v3',
  'house': 'M3 11l9-7 9 7M6 9.5V20h12V9.5M10 20v-5h4v5',
  'bolt': 'M13 3L5 14h6l-1 7 8-11h-6l1-7z',
  'heart':
      'M12 20s-8-5-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 9c0 6-8 11-8 11z',
  'bag': 'M5 8h14l1 13H4L5 8zM9 8V6a3 3 0 0 1 6 0v2',
  'ticket': 'M3 7h18v4a2 2 0 0 0 0 4v3H3v-3a2 2 0 0 0 0-4V7zM14 7v11',
  'book': 'M4 5c3-1 6-1 8 1 2-2 5-2 8-1v14c-3-1-6-1-8 1-2-2-5-2-8-1V5zM12 6v14',
  'case': 'M3 8h18v12H3zM9 8V5h6v3M3 13h18',
  'laptop': 'M5 5h14v10H5zM2 19h20',
  'percent': 'M6 18L18 6M7.5 9a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM16.5 18a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3z',
  'gift': 'M4 11h16v9H4zM3 7h18v4H3zM12 7v13M12 7c-5 0-5-4-3-4s3 4 3 4 1-4 3-4 2 4-3 4',
  'coffee': 'M5 9h12v6a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5zM17 10h2a2 2 0 0 1 0 5h-2M9 3v3M13 3v3',
  'car': 'M4 16v-4l2-6h12l2 6v4zM4 12h16M6 16v3M18 16v3M7.5 14h.01M16.5 14h.01',
  'fuel': 'M5 21V4h9v17M3 21h13M5 10h9M14 12h2a2 2 0 0 1 2 2v2a1.5 1.5 0 0 0 3 0V9l-3-3',
  'plane': 'M21 4L3 11l6 3 3 6 9-16zM9 14l5-4',
  'phone': 'M7 3h10v18H7zM11 18h2',
  'paw': 'M12 12c-3 0-5 3-5 5.5S9 20 12 20s5 0 5-2.5S15 12 12 12zM6 10h.01M10 6h.01M14 6h.01M18 10h.01',
  'dumbbell': 'M3 10v4M6 7v10M18 7v10M21 10v4M6 12h12',
  'shield': 'M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z',
  'star':
      'M12 3l2.7 5.7 6.3.8-4.6 4.3 1.2 6.2L12 17l-5.6 3 1.2-6.2L3 9.5l6.3-.8z',
  'wrench': 'M14 7a4 4 0 0 1 5-3.8L16.5 6l1.5 1.5L20.8 5A4 4 0 0 1 15 10.5L7 19a2 2 0 0 1-3-3z',
  'tag': 'M4 4h8l8 8-8 8-8-8V4zM8 8h.01',
  'dots': 'M5 12h.01M12 12h.01M19 12h.01',
  'wallet': 'M4 7h15v12H4zM4 7l11-3v3M15 13h.01',
  'bank': 'M3 9l9-5 9 5zM5 9v8M10 9v8M14 9v8M19 9v8M3 20h18',
  'card': 'M3 6h18v13H3zM3 10h18M7 15h3',
  'coins': 'M9 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10zM16.5 9.2A6 6 0 1 1 9.2 16.5',
  // The app itself
  'home': 'M3 11l9-7 9 7M6 9.5V20h12V9.5',
  'list': 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  'sliders': 'M4 7h10M18 7h2M4 17h2M10 17h10M16 9.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM8 19.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z',
  'search': 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM16 16l5 5',
  'filter': 'M4 6h16M7 12h10M10 18h4',
  'plus': 'M12 5v14M5 12h14',
  'close': 'M6 6l12 12M18 6L6 18',
  'left': 'M15 5l-7 7 7 7',
  'right': 'M9 5l7 7-7 7',
  'down': 'M6 9l6 6 6-6',
  'check': 'M5 12l5 5 9-10',
  'trash': 'M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5',
  'restore': 'M4 12a8 8 0 1 0 3-6.2M4 4v4h4',
  'swap': 'M4 8h15l-4-4M20 16H5l4 4',
  'currency': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM15 9c-1-1.5-5.5-1.5-5.5.8 0 2.4 5 1.4 5 4 0 2.4-4.5 2.4-5.5.7M12 6.5v11',
  'archive': 'M3 5h18v4H3zM5 9v11h14V9M10 13h4',
};

/// The icons offered for a category or an account.
const pickableIcons = [
  'food', 'cart', 'coffee', 'bus', 'car', 'fuel', 'plane', 'house', 'bolt',
  'phone', 'heart', 'dumbbell', 'bag', 'gift', 'ticket', 'star', 'book',
  'paw', 'wrench', 'shield', 'case', 'laptop', 'percent', 'coins', 'tag',
  'dots', //
];
const accountIcons = [
  'wallet', 'bank', 'card', 'phone', 'coins', 'shield', 'star', 'house', //
];

class MagIcon extends StatelessWidget {
  const MagIcon(this.name, {super.key, this.size = 22, this.color});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StrokePainter(
      _pathFor(name),
      color ?? IconTheme.of(context).color ?? context.defaultInk,
    ),
  );
}

extension on BuildContext {
  Color get defaultInk => Theme.of(this).colorScheme.onSurface;
}

final _cache = <String, Path>{};

Path _pathFor(String name) => _cache.putIfAbsent(name, () {
  final sink = _PathSink();
  writeSvgPathDataToPath(_paths[name] ?? _paths['tag'], sink);
  return sink.path;
});

class _PathSink extends PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => path.close();
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.path, this.color);

  final Path path;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.path != path || old.color != color;
}

/// The magpie with a coin in its beak.
class MagpieLogo extends StatelessWidget {
  const MagpieLogo({
    super.key,
    this.size = 44,
    required this.background,
    required this.wing,
  });

  final double size;
  final Color background;
  final Color wing;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Magpence logo',
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(background, wing),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.background, this.wing);

  final Color background;
  final Color wing;

  static Path _parse(String data) {
    final sink = _PathSink();
    writeSvgPathDataToPath(data, sink);
    return sink.path;
  }

  static final _tail = _parse('M4 43 L20 25 L27 32 Z');
  static final _body = _parse(
    'M15 29 C14 18 22 9 31 10 C38 11 40 18 36 24 C32 32 22 37 15 29Z',
  );
  static final _belly = _parse('M24 34 C32 33 37 27 37 21 C33 21 27 24 24 34Z');
  static final _wing = _parse('M16 28 C18 21 23 19 28 20 C27 26 22 30 16 28Z');
  static final _beak = _parse('M37 14 L44 17 L37 19Z');

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    Paint fill(Color c) => Paint()..color = c;
    const black = Color(0xFF14171C);
    const white = Color(0xFFFFFFFF);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 48, 48),
          const Radius.circular(14),
        ),
        fill(background),
      )
      ..drawPath(_tail, fill(black))
      ..drawPath(_body, fill(black))
      ..drawPath(_belly, fill(white))
      ..drawPath(_wing, fill(wing))
      ..drawPath(_beak, fill(black))
      ..drawCircle(const Offset(32, 15), 1.7, fill(white))
      ..drawCircle(const Offset(42, 20), 3.8, fill(const Color(0xFFFFD257)));
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.background != background || old.wing != wing;
}
