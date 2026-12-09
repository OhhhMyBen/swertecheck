import 'package:flutter/material.dart';
import '../theme/swerte_theme.dart';

enum LottoBallStyle {
  blue3D,
  emeraldMatched,
  missed,
  subtle,
  subtleOutlined,
  primaryOutlined,
  primarySolid,
  hot,
  cold,
}

class SwerteCard extends StatelessWidget {
  final Widget child;
  final SwertePalette palette;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;

  const SwerteCard({
    super.key,
    required this.child,
    required this.palette,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? palette.outline,
          width: borderWidth,
        ),
      ),
      child: child,
    );
  }
}

class LottoBall extends StatelessWidget {
  final int number;
  final LottoBallStyle style;
  final SwertePalette palette;
  final double size;
  final double scale;
  final bool padZero;

  const LottoBall({
    super.key,
    required this.number,
    required this.style,
    required this.palette,
    this.size = 44,
    this.scale = 1.0,
    this.padZero = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveSize = (size * scale).clamp(36.0, 62.0);
    final text = padZero ? number.toString().padLeft(2, '0') : number.toString();

    BoxDecoration decoration;
    Color textColor;

    switch (style) {
      case LottoBallStyle.blue3D:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.36, -0.44),
            radius: 0.9,
            colors: [
              Color(0xFF3B82F6),
              Color(0xFF1D4ED8),
              Color(0xFF1E3A8A),
            ],
            stops: [0.0, 0.65, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1D4ED8).withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );
        textColor = Colors.white;
        break;
      case LottoBallStyle.emeraldMatched:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.emeraldDeep,
        );
        textColor = palette.onPrimary;
        break;
      case LottoBallStyle.missed:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFEE2E2),
          border: Border.all(color: const Color(0xFFDC2626), width: 1.5),
        );
        textColor = const Color(0xFF991B1B);
        break;
      case LottoBallStyle.subtle:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceSubtle,
        );
        textColor = palette.onSurface;
        break;
      case LottoBallStyle.subtleOutlined:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceSubtle,
          border: Border.all(color: palette.outlineStrong, width: 1),
        );
        textColor = palette.onSurface;
        break;
      case LottoBallStyle.primaryOutlined:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceCard,
          border: Border.all(color: palette.primary, width: 2),
        );
        textColor = palette.onSurface;
        break;
      case LottoBallStyle.primarySolid:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.primary,
        );
        textColor = palette.onPrimary;
        break;
      case LottoBallStyle.hot:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceCard,
          border: Border.all(color: palette.hotOrange, width: 1.5),
        );
        textColor = palette.onHotTint;
        break;
      case LottoBallStyle.cold:
        decoration = BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceCard,
          border: Border.all(color: palette.coldSky, width: 1.5),
        );
        textColor = palette.onColdTint;
        break;
    }

    return Container(
      width: effectiveSize,
      height: effectiveSize,
      decoration: decoration,
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          fontSize: effectiveSize * 0.46,
          fontWeight: FontWeight.w800,
          color: textColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class DigitTileRow extends StatelessWidget {
  final List<int> digits;
  final SwertePalette palette;
  final Color tileColor;
  final Color textColor;
  final MainAxisAlignment alignment;
  final double scale;

  const DigitTileRow({
    super.key,
    required this.digits,
    required this.palette,
    required this.tileColor,
    required this.textColor,
    this.alignment = MainAxisAlignment.center,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final tileSize = digits.length > 4 ? 44.0 : (54.0 * scale).clamp(48.0, 68.0);
    final children = <Widget>[];
    for (var i = 0; i < digits.length; i++) {
      if (i > 0) {
        children.add(
          Padding(
            padding: EdgeInsets.symmetric(horizontal: digits.length > 4 ? 4 : 8),
            child: Text(
              '—',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: palette.onSurfaceMuted,
              ),
            ),
          ),
        );
      }
      children.add(
        Container(
          width: tileSize,
          height: tileSize,
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.outlineStrong, width: 1),
          ),
          alignment: Alignment.center,
          child: Text(
            digits[i].toString(),
            style: TextStyle(
              fontSize: tileSize * 0.45,
              fontWeight: FontWeight.w800,
              color: textColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      );
    }

    return Wrap(
      alignment: alignment == MainAxisAlignment.start ? WrapAlignment.start : WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      children: children,
    );
  }
}

class SwerteBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final SwertePalette palette;
  final bool isTagalog;

  const SwerteBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.palette,
    this.isTagalog = false,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, Icons.home, isTagalog ? 'Ngayon' : 'Today'),
      (Icons.confirmation_number_outlined, Icons.confirmation_number, isTagalog ? 'Mga Numero' : 'My Numbers'),
      (Icons.history_outlined, Icons.history, isTagalog ? 'Nakaraan' : 'Past Draws'),
      (Icons.auto_awesome_outlined, Icons.auto_awesome, isTagalog ? 'Swerte' : 'Lucky Picks'),
      (Icons.palette_outlined, Icons.palette, isTagalog ? 'Hitsura' : 'Display'),
    ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        border: Border(top: BorderSide(color: palette.outline, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.of(context).textScaler.clamp(
                  minScaleFactor: 1.0,
                  maxScaleFactor: 1.15,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: List.generate(items.length, (idx) {
                    final (icon, activeIcon, label) = items[idx];
                    final active = idx == currentIndex;
                    return Expanded(
                      child: InkWell(
                        onTap: () => onTap(idx),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                          decoration: BoxDecoration(
                            color: active ? palette.primaryTint : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                active ? activeIcon : icon,
                                size: 24,
                                color: active ? palette.primary : palette.onSurfaceSecondary,
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: active ? palette.primary : palette.onSurfaceSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
