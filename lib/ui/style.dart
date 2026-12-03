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
