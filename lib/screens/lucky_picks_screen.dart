import 'package:flutter/material.dart';
import '../services/predictor_engine.dart';
import '../state/app_state.dart';
import '../theme/swerte_theme.dart';
import '../widgets/swerte_widgets.dart';

class LuckyPicksScreen extends StatelessWidget {
  final SwerteAppState state;

  const LuckyPicksScreen({super.key, required this.state});

  static String _gameTitle(String code) {
    return switch (code) {
      '6/58' => 'Ultra Lotto 6/58',
      '6/55' => 'Grand Lotto 6/55',
      '6/49' => 'Super Lotto 6/49',
      '6/45' => 'Mega Lotto 6/45',
      '6/42' => 'Lotto 6/42',
      '6D' => '6D Lotto',
      '3D' => '3D Lotto (Swertres)',
      _ => code,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final tl = state.isTagalog;
    final games = state.orderedPredictorGames;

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
              ? 'Mga mungkahing numero batay sa kamakailang bola ng PCSO'
              : 'Predicted sets for every game based on recent PCSO draws',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.onSurfaceSecondary,
          ),
        ),
        const SizedBox(height: 16),

        // Prediction Algorithm Selector (Gemini, Claude, ChatGPT, Grok)
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tl ? 'Pumili ng Algorithm:' : 'Prediction Algorithm:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < PredictionAlgorithmType.values.length; i++) ...[
                _AlgorithmOptionTile(
                  type: PredictionAlgorithmType.values[i],
                  label: PredictorEngine.algorithmDisplayName(PredictionAlgorithmType.values[i]),
                  selected: state.selectedAlgorithm == PredictionAlgorithmType.values[i],
                  palette: p,
                  onTap: () => state.setPredictionAlgorithm(PredictionAlgorithmType.values[i]),
                ),
                if (i < PredictionAlgorithmType.values.length - 1) const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Top Generate New Sets button (refreshes all games at once)
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: state.generateLuckySets,
            icon: const Icon(Icons.auto_awesome, size: 22),
            label: Text(tl ? 'Maglabas ng Bagong Swerte Picks' : 'Generate New Lucky Picks'),
            style: FilledButton.styleFrom(
              backgroundColor: p.primary,
              foregroundColor: p.onPrimary,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Direct vertical list of all lotto games and their predicted sets
        for (final gameCode in games) ...[
          _GameLuckyPicksCard(
            gameCode: gameCode,
            title: _gameTitle(gameCode),
            state: state,
            palette: p,
            isTagalog: tl,
          ),
          const SizedBox(height: 16),
        ],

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

class _GameLuckyPicksCard extends StatelessWidget {
  final String gameCode;
  final String title;
  final SwerteAppState state;
  final SwertePalette palette;
  final bool isTagalog;

  const _GameLuckyPicksCard({
    required this.gameCode,
    required this.title,
    required this.state,
    required this.palette,
    required this.isTagalog,
  });

  @override
  Widget build(BuildContext context) {
    final sets = state.luckySetsFor(gameCode);
    final hotCold = state.hotColdFor(gameCode);
    final sampleCount = state.sampleCountFor(gameCode);
    final isDigitGame = gameCode == '3D' || gameCode == '6D';

    return SwerteCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: palette.onSurface,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.primaryTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isTagalog ? '$sampleCount kamakailang bola' : '$sampleCount recent draws',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.onPrimaryTint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          for (var idx = 0; idx < sets.length; idx++) ...[
            Container(
              padding: EdgeInsets.only(bottom: idx < sets.length - 1 ? 12 : 0),
              margin: EdgeInsets.only(bottom: idx < sets.length - 1 ? 12 : 0),
              decoration: idx < sets.length - 1
                  ? BoxDecoration(border: Border(bottom: BorderSide(color: palette.outline)))
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          sets[idx].label,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: palette.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => state.toggleSaveLuckySetForGame(gameCode, idx),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: sets[idx].isSaved ? palette.emeraldTint : palette.primaryTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            sets[idx].isSaved
                                ? (isTagalog ? 'Naka-save' : 'Saved')
                                : (isTagalog ? '+ I-save' : '+ Save'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: sets[idx].isSaved ? palette.onEmeraldTint : palette.onPrimaryTint,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (isDigitGame)
                    DigitTileRow(
                      digits: sets[idx].numbers,
                      palette: palette,
                      tileColor: palette.surfaceCard,
                      textColor: palette.onSurface,
                      alignment: MainAxisAlignment.start,
                      scale: state.uiScale,
                    )
                  else
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: sets[idx]
                            .numbers
                            .map(
                              (n) => Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 3),
                                child: LottoBall(
                                  number: n,
                                  style: LottoBallStyle.primaryOutlined,
                                  palette: palette,
                                  scale: state.uiScale,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
          ],

          if (hotCold.hotNumbers.isNotEmpty || hotCold.coldNumbers.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: palette.hotTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.hotOrange),
                    ),
                    child: Text(
                      'Hot: ${hotCold.hotNumbers.map((n) => isDigitGame ? '$n' : n.toString().padLeft(2, '0')).join(', ')}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.onHotTint,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: palette.coldTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.coldSky),
                    ),
                    child: Text(
                      'Cold: ${hotCold.coldNumbers.map((n) => isDigitGame ? '$n' : n.toString().padLeft(2, '0')).join(', ')}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.onColdTint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AlgorithmOptionTile extends StatelessWidget {
  final PredictionAlgorithmType type;
  final String label;
  final bool selected;
  final SwertePalette palette;
  final VoidCallback onTap;

  const _AlgorithmOptionTile({
    required this.type,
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? palette.primaryTint : palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? palette.primary : palette.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: selected ? palette.primary : palette.onSurface,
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
