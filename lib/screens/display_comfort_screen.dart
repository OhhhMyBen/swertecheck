import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/swerte_theme.dart';
import '../widgets/swerte_widgets.dart';

class DisplayComfortScreen extends StatelessWidget {
  final SwerteAppState state;

  const DisplayComfortScreen({super.key, required this.state});

  static const _modeOptions = [
    (
      SwerteColorMode.daylightCrisp,
      '1. Daylight Crisp (Default)',
      Color(0xFFFFFFFF),
      Color(0xFF1D4ED8),
    ),
    (
      SwerteColorMode.warmPaper,
      '2. Warm Paper (Eye Comfort)',
      Color(0xFFFAF3E0),
      Color(0xFF4A321F),
    ),
    (
      SwerteColorMode.midnightSlate,
      '3. Midnight Slate (Dark Mode)',
      Color(0xFF0F172A),
      Color(0xFF38BDF8),
    ),
    (
      SwerteColorMode.highContrastGold,
      '4. High-Contrast Gold (Low Vision)',
      Color(0xFF000000),
      Color(0xFFFACC15),
    ),
    (
      SwerteColorMode.softSage,
      '5. Soft Sage (Glare-Free)',
      Color(0xFFE6F4EA),
      Color(0xFF14532D),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final tl = state.isTagalog;
    final activeStep = state.textScaleStepIndex;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text(
          tl ? 'Hitsura at Laki ng Teksto' : 'Display & Text Size',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: p.onSurface,
            letterSpacing: -0.25,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tl
              ? 'Ibagay ang laki ng letra at kulay para madaling basahin'
              : 'Adjust text size and colors for easy reading',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.onSurfaceSecondary,
          ),
        ),
        const SizedBox(height: 16),

        // Card 1: Live Text & Ball Size Slider (100% to 150%)
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    tl ? 'Laki ng Teksto at Numero' : 'Text & Number Size',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: p.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.primaryTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      state.textScaleBadgeLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.onPrimaryTint,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Thick Slider + - / + step buttons (100% to 150%)
              Row(
                children: [
                  _SquareStepButton(
                    label: '−',
                    palette: p,
                    onTap: () => state.setTextScaleStep(activeStep - 1),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 8,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13),
                      ),
                      child: Slider(
                        value: state.uiScale,
                        min: 1.0,
                        max: 1.5,
                        divisions: 10,
                        activeColor: p.primary,
                        inactiveColor: p.surfaceSubtle,
                        onChanged: (v) => state.setUiScale(v),
                      ),
                    ),
                  ),
                  _SquareStepButton(
                    label: '+',
                    palette: p,
                    onTap: () => state.setTextScaleStep(activeStep + 1),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Step Labels
              Row(
                children: [
                  _StepLabel('Normal', 0, activeStep, p),
                  _StepLabel('Large', 1, activeStep, p),
                  _StepLabel('Extra Large', 2, activeStep, p),
                  _StepLabel('Max', 3, activeStep, p),
                ],
              ),
              const SizedBox(height: 14),

              // Live Preview Box (scales both text and lottery balls)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.outline),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text(
                      'Grand Lotto 6/55',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: p.onSurface,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LottoBall(
                          number: 8,
                          style: LottoBallStyle.primarySolid,
                          palette: p,
                          scale: state.uiScale,
                        ),
                        const SizedBox(width: 6),
                        LottoBall(
                          number: 24,
                          style: LottoBallStyle.primarySolid,
                          palette: p,
                          scale: state.uiScale,
                        ),
                        const SizedBox(width: 6),
                        LottoBall(
                          number: 49,
                          style: LottoBallStyle.primarySolid,
                          palette: p,
                          scale: state.uiScale,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Card 2: 5 High-Readability Color Modes
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tl ? 'Kulay ng Screen' : 'Color Mode',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: p.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _modeOptions.length; i++) ...[
                _ColorModeTile(
                  label: _modeOptions[i].$2,
                  swatchBg: _modeOptions[i].$3,
                  swatchAccent: _modeOptions[i].$4,
                  selected: state.colorMode == _modeOptions[i].$1,
                  palette: p,
                  onTap: () => state.setColorMode(_modeOptions[i].$1),
                ),
                if (i < _modeOptions.length - 1) const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Card 3: Lotto Display Order (Drag-and-Drop Hierarchy Canvas)
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tl ? 'Pagkakasunod-sunod ng Lotto' : 'Lotto Display Order',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: p.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tl
                              ? 'I-drag pataas o pababa ang gusto mong mauna'
                              : 'Drag any lotto game up or down to set top or bottom',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: p.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: state.resetGameOrder,
                    child: Text(
                      tl ? 'I-reset' : 'Reset',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: state.gameOrder.length,
                onReorderItem: state.reorderGame,
                proxyDecorator: (child, index, animation) {
                  return Material(
                    elevation: 6,
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: child,
                  );
                },
                itemBuilder: (context, index) {
                  final code = state.gameOrder[index];
                  final label = _gameLabel(code);
                  final isTop = index == 0;
                  return Container(
                    key: ValueKey('order-$code'),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isTop ? p.primaryTint : p.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isTop ? p.primary : p.outline,
                        width: isTop ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isTop ? p.primary : p.surfaceSubtle,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isTop ? p.onPrimary : p.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: p.onSurface,
                            ),
                          ),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.drag_indicator,
                              color: isTop ? p.primary : p.onSurfaceMuted,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Card 4: Language & Draw Alerts
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tl ? 'Wika' : 'Language',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: p.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _LangButton(
                      label: 'English',
                      selected: state.language == 'en',
                      palette: p,
                      onTap: () => state.setLanguage('en'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _LangButton(
                      label: 'Tagalog',
                      selected: state.language == 'tl',
                      palette: p,
                      onTap: () => state.setLanguage('tl'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.only(top: 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.outline)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tl
                            ? 'Abisuhan ako kapag may bagong resulta (2PM, 5PM, 9PM)'
                            : 'Notify me when new results arrive (2PM, 5PM, 9PM)',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: state.notifyOnNewResults,
                      onChanged: (_) => state.toggleNotify(),
                      activeThumbColor: Colors.white,
                      activeTrackColor: p.emeraldDeep,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _gameLabel(String code) {
    return switch (code) {
      '6/58' => 'Ultra Lotto 6/58',
      '6/55' => 'Grand Lotto 6/55',
      '6/49' => 'Super Lotto 6/49',
      '6/45' => 'Mega Lotto 6/45',
      '6/42' => 'Lotto 6/42',
      '6D' => '6D Lotto',
      '4D' => '4D Lotto',
      '3D' => '3D Lotto (Swertres)',
      '2D' => '2D Lotto (EZ2)',
      _ => code,
    };
  }
}

class _SquareStepButton extends StatelessWidget {
  final String label;
  final SwertePalette palette;
  final VoidCallback onTap;

  const _SquareStepButton({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.outlineStrong),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: palette.onSurface,
          ),
        ),
      ),
    );
  }
}

class _StepLabel extends StatelessWidget {
  final String text;
  final int index;
  final int activeIndex;
  final SwertePalette palette;

  const _StepLabel(this.text, this.index, this.activeIndex, this.palette);

  @override
  Widget build(BuildContext context) {
    final active = index == activeIndex;
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: active ? palette.primary : palette.onSurfaceMuted,
        ),
      ),
    );
  }
}

class _ColorModeTile extends StatelessWidget {
  final String label;
  final Color swatchBg;
  final Color swatchAccent;
  final bool selected;
  final SwertePalette palette;
  final VoidCallback onTap;

  const _ColorModeTile({
    required this.label,
    required this.swatchBg,
    required this.swatchAccent,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? palette.primaryTint : palette.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? palette.primary : palette.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 28,
              child: Stack(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: swatchBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.outlineStrong),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: swatchAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.surfaceCard, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? palette.primary : palette.onSurfaceMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _LangButton extends StatelessWidget {
  final String label;
  final bool selected;
  final SwertePalette palette;
  final VoidCallback onTap;

  const _LangButton({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: selected ? null : Border.all(color: palette.outline),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: selected ? palette.onPrimary : palette.onSurface,
          ),
        ),
      ),
    );
  }
}
