import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

/// Magpence's own line icons, drawn on a 24 by 24 grid.
const _paths = <String, String>{
  // Categories and accounts
  'food': 'M7 3v8M4.5 3v4.5a2.5 2.5 0 0 0 5 0V3M7 11v10M17 3c-2 1-3 3.5-3 6.5V13h3m0-10v18',
  'cart': 'M3 10h18l-2 10H5L3 10zM8 10l3-6M16 10l-3-6',
  'bus': 'M5 4h14v13H5zM5 11h14M8 17v3M16 17v3',
  'house': 'M3 11l9-7 9 7M6 9.5V20h12V9.5M10 20v-5h4v5',
  'sofa': 'M5 11V8a3 3 0 0 1 3-3h8a3 3 0 0 1 3 3v3M3 13a2 2 0 0 1 4 0v2h10v-2a2 2 0 0 1 4 0v5H3zM6 18v2M18 18v2',
  'play': 'M3 5h18v14H3zM10 9l5 3-5 3z',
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
  'grip': 'M9 5.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM9 11.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM9 17.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM15 5.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM15 11.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6zM15 17.2a.8.8 0 1 0 0 1.6.8.8 0 0 0 0-1.6z',
  'chart': 'M5 20v-8M12 20V4M19 20v-5',
  'sliders': 'M4 7h10M18 7h2M4 17h2M10 17h10M16 9.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM8 19.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z',
  'search': 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM16 16l5 5',
  'widgets': 'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',
  'filter': 'M4 6h16M7 12h10M10 18h4',
  'plus': 'M12 5v14M5 12h14',
  'close': 'M6 6l12 12M18 6L6 18',
  'pause': 'M9 5v14M15 5v14',
  'left': 'M15 5l-7 7 7 7',
  'right': 'M9 5l7 7-7 7',
  'next': 'M4 12h16M13 5l7 7-7 7',
  'down': 'M6 9l6 6 6-6',
  'check': 'M5 12l5 5 9-10',
  'edit': 'M4 20l1-5L16 4l4 4L9 19z',
  'note': 'M5 4h14v16H5zM9 9h6M9 13h6',
  'trash': 'M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5',
  'restore': 'M4 12a8 8 0 1 0 3-6.2M4 4v4h4',
  'swap': 'M4 8h15l-4-4M20 16H5l4 4',
  'currency': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM15 9c-1-1.5-5.5-1.5-5.5.8 0 2.4 5 1.4 5 4 0 2.4-4.5 2.4-5.5.7M12 6.5v11',
  'code': 'M8 7l-5 5 5 5M16 7l5 5-5 5M13.5 5l-3 14',
  'up': 'M12 15V4M7.5 8.5L12 4l4.5 4.5M4 15v5h16v-5',
  'into': 'M12 4v11M7.5 10.5L12 15l4.5-4.5M4 15v5h16v-5',
  'save': 'M5 4h11l3 3v13H5zM8 4v5h7V4M8 20v-6h8v6',
  'date': 'M4 6h16v14H4zM4 10h16M8 3v5M16 3v5',
  'time': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2',
  'info': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 11v5M12 8h.01',
  'palette': 'M12 3a9 9 0 1 0 0 18c1.6 0 2.1-1.1 1.7-2.3-.5-1.5.3-2.7 1.9-2.7H18a3 3 0 0 0 3-3c0-5.6-4-10-9-10zM7.5 12h.01M9.5 8h.01M14.5 8h.01',
  'gauge': 'M4 18a8 8 0 1 1 16 0M12 18l4-6',
  'repeat':
      'M5 11a7 7 0 0 1 12-4l2 2M19 5v4h-4M19 13a7 7 0 0 1-12 4l-2-2M5 19v-4h4',
  'minus': 'M5 12h14',
  'box':
      'M5 11l7 2.4 7-2.4v7.2L12 21l-7-2.8zM12 13.4V21M5 11L2.4 8.3l6.9-2.1'
      'L12 8.3l2.7-2.1 6.9 2.1L19 11M12 8.3L5 11M12 8.3L19 11M9.6 4.5V3.3'
      'M12 3.9V1.8M14.4 4.5V3.3',
  'archive': 'M3 5h18v4H3zM5 9v11h14V9M10 13h4',
};

/// The icons offered for a category or an account.
const pickableIcons = [
  'food', 'cart', 'coffee', 'bus', 'car', 'fuel', 'plane', 'house', 'bolt',
  'sofa', 'phone', 'heart', 'dumbbell', 'bag', 'gift', 'ticket', 'play',
  'star', 'book',
  'paw', 'wrench', 'shield', 'case', 'laptop', 'percent', 'coins', 'tag',
  'dots', //
];
const accountIcons = [
  'wallet', 'bank', 'card', 'phone', 'coins', 'shield', 'star', 'house', //
];

class MagIcon extends StatelessWidget {
  const MagIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
    this.weight = 1.8,
  });

  final String name;
  final double size;

  /// How thick the lines are, on the grid.
  final double weight;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StrokePainter(
      _pathFor(name),
      color ?? IconTheme.of(context).color ?? context.defaultInk,
      weight,
    ),
  );
}

extension on BuildContext {
  Color get defaultInk => Theme.of(this).colorScheme.onSurface;
}

final _cache = <String, Path>{};

Path _pathFor(String name) =>
    _cache.putIfAbsent(name, () => parsePath(_paths[name] ?? _paths['tag']!));

/// Draws the icon [name] at [at] in a larger picture.
void paintIcon(
  Canvas canvas,
  String name,
  Offset at,
  double size,
  Color color,
  double weight,
) {
  canvas
    ..save()
    ..translate(at.dx, at.dy);
  _StrokePainter(
    _pathFor(name),
    color,
    weight,
  ).paint(canvas, Size.square(size));
  canvas.restore();
}

/// The lines of an icon for Android to draw: only absolute M, L, C and Z, on
/// the grid of 24 by 24.
String iconLines(String name) {
  final sink = _LineSink();
  writeSvgPathDataToPath(_paths[name] ?? _paths['tag']!, sink);
  return sink.parts.join(' ');
}

class _LineSink extends PathProxy {
  final parts = <String>[];

  void _add(String letter, List<double> numbers) => parts.add(
    '$letter${numbers.map((n) => (n * 100).round() / 100).join(',')}',
  );

  @override
  void moveTo(double x, double y) => _add('M', [x, y]);

  @override
  void lineTo(double x, double y) => _add('L', [x, y]);

  @override
  void cubicTo(double a, double b, double c, double d, double x, double y) =>
      _add('C', [a, b, c, d, x, y]);

  @override
  void close() => parts.add('Z');
}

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
  _StrokePainter(this.path, this.color, this.weight);

  final Path path;
  final Color color;
  final double weight;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = weight
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.path != path || old.color != color || old.weight != weight;
}

/// The portrait of a magpie that is also the icon of the app.
class MagpieLogo extends StatelessWidget {
  const MagpieLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Magpence logo',
    image: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: CustomPaint(
        size: Size.square(size),
        painter: const _LogoPainter(),
      ),
    ),
  );
}

/// The colours of the magpie and its background, the same in every theme.
abstract final class Brand {
  static const ink = Color(0xFF14171C);
  static const white = Color(0xFFFFFFFF);
  static const gold = Color(0xFFFFC21F);
  static const blue = Color(0xFF6AABF1);
  static const deepBlue = Color(0xFF1259B8);
}

Path parsePath(String data) {
  final sink = _PathSink();
  writeSvgPathDataToPath(data, sink);
  return sink.path;
}

/// Draws the magpie without a background. It fills a 512 by 512 square, and
/// goes past its left and bottom edges.
void paintMagpie(Canvas canvas) {
  for (final (color, path) in _LogoPainter._shapes) {
    canvas.drawPath(path, Paint()..color = color);
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  /// From back to front.
  static final _shapes = [
    (
      Brand.ink,
      parsePath(
        'M-70 640C-60 600 -30 510 0 350C30 190 116 92 236 92'
        'C312 92 366 138 384 198C424 206 462 226 482 252'
        'C446 268 412 276 378 280C366 344 372 420 404 512L448 640Z',
      ),
    ),
    (
      Brand.white,
      parsePath(
        'M89 624L96 512C104 400 168 326 270 318C262 400 214 470 180 512'
        'L89 640Z',
      ),
    ),
    (
      Brand.blue,
      parsePath(
        'M76 640L180 512C214 470 262 400 270 318C318 372 322 450 306 512'
        'L273 640Z',
      ),
    ),
    (
      Brand.white,
      parsePath('M268 194A24 24 0 1 0 316 194A24 24 0 1 0 268 194Z'),
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = Brand.gold)
      ..scale(size.width / 512);
    paintMagpie(canvas);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
