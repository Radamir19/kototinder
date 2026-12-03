import 'package:flutter/material.dart';

const paper = Color(0xfffaf7f0);
const sheet = Color(0xfffffdf7);
const ink = Color(0xff203d34);
const muted = Color(0xff53675e);
const rule = Color(0xffd5ddcf);
const sage = Color(0xffe6ecdf);
const rust = Color(0xffa64633);

TextStyle titleStyle(double size) => TextStyle(
  fontFamily: 'Spectral',
  fontSize: size,
  height: 1.13,
  fontWeight: FontWeight.w500,
  color: ink,
  letterSpacing: -.6,
);

ThemeData atlasTheme() {
  final colors = ColorScheme.fromSeed(seedColor: ink).copyWith(
    primary: ink,
    onPrimary: Colors.white,
    surface: paper,
    onSurface: ink,
    secondary: rust,
    error: rust,
    outline: muted,
    outlineVariant: rule,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: paper,
    dividerColor: rule,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: ink,
        side: const BorderSide(color: rule),
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
      ),
    ),
  );
}

class Marker extends StatelessWidget {
  const Marker(this.id, {required this.child, super.key});
  final String id;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    container: true,
    child: KeyedSubtree(key: ValueKey(id), child: child),
  );
}

class PageWidth extends StatelessWidget {
  const PageWidth({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: child,
    ),
  );
}

class AtlasMark extends StatelessWidget {
  const AtlasMark({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 44,
    child: CustomPaint(painter: _AtlasMarkPainter()),
  );
}

class _AtlasMarkPainter extends CustomPainter {
  const _AtlasMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 128, size.height / 128);
    canvas.drawRRect(
      RRect.fromLTRBR(0, 0, 128, 128, const Radius.circular(31)),
      Paint()..color = ink,
    );
    const cream = Color(0xfff8efd9);
    const gold = Color(0xfff2b56c);
    void line(List<Offset> points, Color color, double width) {
      final path = Path()..addPolygon(points, false);
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    line(
      const [
        Offset(22, 84),
        Offset(22, 49),
        Offset(39, 58),
        Offset(43, 38),
        Offset(58, 48),
        Offset(70, 48),
        Offset(85, 38),
        Offset(89, 58),
        Offset(106, 49),
        Offset(106, 84),
        Offset(85, 86),
        Offset(64, 97),
        Offset(43, 86),
        Offset(22, 84),
      ],
      cream,
      4,
    );
    line(const [Offset(23, 56), Offset(44, 62), Offset(54, 71)], cream, 3);
    line(const [Offset(105, 56), Offset(84, 62), Offset(74, 71)], cream, 3);
    line(const [Offset(64, 96), Offset(64, 80)], cream, 3);
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(55, 72),
        Offset(73, 72),
        Offset(64, 81),
      ], true),
      Paint()..color = gold,
    );
    line(const [Offset(32, 73), Offset(45, 76)], gold, 2.4);
    line(const [Offset(96, 73), Offset(83, 76)], gold, 2.4);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AtlasMarkPainter previous) => false;
}
