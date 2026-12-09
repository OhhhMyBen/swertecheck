import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/swerte_widgets.dart';

class LuckyPicksScreen extends StatelessWidget {
  final SwerteAppState state;

  const LuckyPicksScreen({super.key, required this.state});

  static const _games = [
    ('6/58', 'Ultra Lotto 6/58'),
    ('6/55', 'Grand Lotto 6/55'),
    ('6/49', 'Super Lotto 6/49'),
    ('6/45', 'Mega Lotto 6/45'),
    ('6/42', 'Lotto 6/42'),
    ('6D', '6D Lotto'),
    ('3D', '3D Lotto (Swertres)'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final tl = state.isTagalog;
    final is3D = state.predictorGame == '3D';
    final sets = state.luckySets;
    final hotCold = state.hotCold;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text(
          tl ? 'Katulong sa Swerte Picks' : 'Lucky Picks Helper',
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
              ? 'Mga mungkahing numero batay sa ${state.predictorSampleCount} kamakailang bola'
              : 'Suggested sets based on ${state.predictorSampleCount} recent PCSO draws',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.onSurfaceSecondary,
          ),
        ),
        const SizedBox(height: 16),

        // Game Selection Card
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tl ? '1. Pumili ng Larong Lotto:' : '1. Pick a Lotto Game:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Column(
                children: List.generate(_games.length, (i) {
                  final (code, title) = _games[i];
                  final active = state.predictorGame == code;
                  return Padding(
                    padding: EdgeInsets.only(bottom: i < _games.length - 1 ? 8 : 0),
                    child: InkWell(
                      onTap: () => state.setPredictorGame(code),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: active ? p.primaryTint : p.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active ? p.primary : p.outline,
                            width: active ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: active ? p.primary : p.onSurface,
                                ),
                              ),
                            ),
                            Icon(
                              active ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: active ? p.primary : p.onSurfaceMuted,
                              size: 24,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: state.generateLuckySets,
                icon: const Icon(Icons.auto_awesome, size: 22),
                label: Text(tl ? '2. Magpakita ng 3 Swerte Set' : '2. Show 3 Lucky Sets'),
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Suggested Lucky Sets Card
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(sets.length, (idx) {
              final set = sets[idx];
              final isLast = idx == sets.length - 1;
              return Container(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                margin: EdgeInsets.only(bottom: isLast ? 0 : 14),
                decoration: isLast
                    ? null
                    : BoxDecoration(border: Border(bottom: BorderSide(color: p.outline))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          set.label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.primary,
                          ),
                        ),
                        InkWell(
                          onTap: () => state.toggleSaveLuckySet(idx),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: set.isSaved ? p.emeraldTint : p.primaryTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              set.isSaved
                                  ? (tl ? 'Naka-save' : 'Saved')
                                  : (tl ? '+ I-save' : '+ Save'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: set.isSaved ? p.onEmeraldTint : p.onPrimaryTint,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (is3D)
                      DigitTileRow(
                        digits: set.numbers,
                        palette: p,
                        tileColor: p.surfaceCard,
                        textColor: p.onSurface,
                        scale: state.uiScale,
                      )
                    else
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: set.numbers
                              .map(
                                (n) => Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: LottoBall(
                                    number: n,
                                    style: LottoBallStyle.primaryOutlined,
                                    palette: p,
                                    scale: state.uiScale,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),

        // Hot & Cold Numbers Row
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.hotTint,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.hotOrange, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.local_fire_department, color: p.onHotTint, size: 20),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tl ? 'Madalas (Hot)' : 'Often Drawn (Hot)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: p.onHotTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: hotCold.hotNumbers
                              .map(
                                (n) => Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: LottoBall(
                                    number: n,
                                    style: LottoBallStyle.hot,
                                    palette: p,
                                    size: 42,
                                    scale: state.uiScale,
                                    padZero: !is3D,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.coldTint,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.coldSky, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.schedule, color: p.onColdTint, size: 20),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tl ? 'Matagal Na (Cold)' : 'Due Soon (Cold)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: p.onColdTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: hotCold.coldNumbers
                              .map(
                                (n) => Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: LottoBall(
                                    number: n,
                                    style: LottoBallStyle.cold,
                                    palette: p,
                                    size: 42,
                                    scale: state.uiScale,
                                    padZero: !is3D,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text(
          tl
              ? 'Para sa libangan at ideya lamang. Ang bawat bola ng lotto ay nakabase sa tsamba.'
              : 'For fun and number ideas only. Every lotto draw is based on chance.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: p.onSurfaceMuted,
          ),
        ),
      ],
    );
  }
}
