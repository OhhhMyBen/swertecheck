import 'package:flutter/material.dart';
import '../models/lotto_models.dart';
import '../state/app_state.dart';
import '../theme/swerte_theme.dart';
import '../widgets/swerte_widgets.dart';

class TodayScreen extends StatelessWidget {
  final SwerteAppState state;

  const TodayScreen({super.key, required this.state});

  void _openPinBetModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: state.palette.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _TodayBetPickerSheet(state: state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final tl = state.isTagalog;
    final draws = state.filteredTodaysDraws;
    final topWin = state.topWinningMatch;
    final pinnedResults = state.pinnedTodayBetResults;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        // Top Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'logo.jpeg',
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tl ? 'PCSO Lotto Ngayon' : 'PCSO Lotto Today',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: p.onSurface,
                      letterSpacing: -0.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.lastUpdatedLabel,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: p.onSurfaceSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () => _openPinBetModal(context),
              icon: Icon(Icons.add, color: p.onPrimary, size: 26),
              tooltip: tl ? 'Ilagay ang Taya Ngayon' : "Add Today's Bet",
              style: IconButton.styleFrom(
                backgroundColor: p.emeraldDeep,
                minimumSize: const Size(48, 48),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: state.isFetchingToday
                  ? null
                  : () async {
                      await state.refreshTodaysResults();
                      if (!context.mounted) return;
                      final msg = state.fetchStatusMessage ??
                          (tl ? 'Na-update ang mga resulta!' : 'Results updated!');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
                      );
                    },
              icon: state.isFetchingToday
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: p.onPrimary),
                    )
                  : const Icon(Icons.refresh, size: 20),
              label: Text(tl ? 'I-update' : 'Update'),
              style: FilledButton.styleFrom(
                backgroundColor: p.primary,
                foregroundColor: p.onPrimary,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Giant Voice Readout Button (On-device TTS)
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () async {
              await state.speakTodaysResults();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    tl
                        ? 'Binabasa nang malakas ang mga panalong numero...'
                        : 'Reading winning numbers aloud...',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(Icons.volume_up, size: 26),
            label: Text(
              tl ? 'Basahin nang Malakas ang Numero' : 'Read Winning Numbers Aloud',
              textAlign: TextAlign.center,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: p.primary,
              foregroundColor: p.onPrimary,
              minimumSize: const Size(double.infinity, 56),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Pinned Today's Bet Cards (supports multiple bets for the same game)
        for (final pinnedResult in pinnedResults) ...[
          _PinnedTodayBetCard(
            result: pinnedResult,
            palette: p,
            isTagalog: tl,
            ballScale: state.uiScale,
            onAddAnother: () => _openPinBetModal(context),
            onClear: () => state.removePinnedTodayBet(pinnedResult.ticket.id),
          ),
          const SizedBox(height: 16),
        ],

        // Instant Ticket Check Alert Card (cross-checked against saved tickets)
        if (topWin != null) ...[
          SwerteCard(
            palette: p,
            backgroundColor: p.emeraldTint,
            borderColor: p.emeraldWin,
            borderWidth: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, color: p.emeraldDeep, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tl
                                ? 'Magandang Balita! Tumama ng ${topWin.matchCount} Numero sa ${topWin.ticket.gameCode}!'
                                : 'Good News! Your Ticket Matched ${topWin.matchCount} Numbers in ${topWin.ticket.gameCode}!',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: p.onEmeraldTint,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tl
                                ? 'Tinatayang Premyo: ${topWin.prizeFormatted} • Kunin sa ${topWin.claimLocation}'
                                : 'Estimated Prize: ${topWin.prizeFormatted} • Claim at any ${topWin.claimLocation}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: p.onEmeraldTint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => state.setTabIndex(1),
                  icon: Icon(Icons.confirmation_number, color: p.onEmeraldTint),
                  label: Text(
                    tl ? 'Tingnan ang Tumamang Numero' : 'View My Matched Numbers',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.onEmeraldTint,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: p.surfaceCard,
                    side: BorderSide(color: p.emeraldWin, width: 2),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Category Filter Tabs
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterPill(
              label: tl ? 'Lahat ng Laro' : 'All Games',
              selected: state.todayFilter == 'all',
              palette: p,
              onTap: () => state.setTodayFilter('all'),
            ),
            _FilterPill(
              label: '6-Ball Lotto',
              selected: state.todayFilter == 'jackpot',
              palette: p,
              onTap: () => state.setTodayFilter('jackpot'),
            ),
            _FilterPill(
              label: tl ? '3D & 2D Araw-araw' : '3D & 2D Daily',
              selected: state.todayFilter == 'daily',
              palette: p,
              onTap: () => state.setTodayFilter('daily'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Result Cards
        if (!state.initialized && draws.isEmpty)
          SwerteCard(
            palette: p,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  CircularProgressIndicator(color: p.primary),
                  const SizedBox(height: 12),
                  Text(
                    tl ? 'Kinukuha ang pinakabagong resulta...' : 'Loading latest PCSO results...',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.onSurfaceMuted),
                  ),
                ],
              ),
            ),
          )
        else if (draws.isEmpty)
          SwerteCard(
            palette: p,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Text(
                    tl ? 'Walang resulta para sa napiling kategorya.' : 'No draws found for this filter.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.onSurfaceMuted),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      state.setTodayFilter('all');
                      state.refreshTodaysResults();
                    },
                    style: FilledButton.styleFrom(backgroundColor: p.primary, foregroundColor: p.onPrimary),
                    child: Text(tl ? 'Ipakita Lahat at I-update' : 'Show All & Refresh'),
                  ),
                ],
              ),
            ),
          )
        else ...[
          if (!_hasDrawFromToday(draws))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: p.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.outline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 20, color: p.onPrimaryTint),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tl
                            ? 'Wala pang bola ngayon — ipinapakita ang pinakabagong resulta.'
                            : "No draw results for today yet — showing latest PCSO results.",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.onPrimaryTint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (final draw in draws) ...[
            _TodayDrawCard(draw: draw, palette: p, ballScale: state.uiScale),
            const SizedBox(height: 16),
          ],
        ],
      ],
    );
  }

  bool _hasDrawFromToday(List<LottoDraw> draws) {
    final now = DateTime.now();
    return draws.any(
      (d) => d.drawDate.year == now.year && d.drawDate.month == now.month && d.drawDate.day == now.day,
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final SwertePalette palette;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.surfaceCard,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: palette.outline, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: selected ? palette.onPrimary : palette.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayDrawCard extends StatelessWidget {
  final LottoDraw draw;
  final SwertePalette palette;
  final double ballScale;

  const _TodayDrawCard({
    required this.draw,
    required this.palette,
    required this.ballScale,
  });

  @override
  Widget build(BuildContext context) {
    final isJackpot = draw.category == DrawCategory.jackpot;
    return SwerteCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isJackpot ? palette.primary : palette.indigoBadge,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  draw.gameName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isJackpot ? palette.onPrimary : palette.onIndigoBadge,
                  ),
                ),
              ),
              Text(
                isJackpot ? draw.drawTimeLabel : draw.dateLabel,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: palette.onSurfaceSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isJackpot)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: draw.numbers
                    .map(
                      (n) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: LottoBall(
                          number: n,
                          style: LottoBallStyle.blue3D,
                          palette: palette,
                          scale: ballScale,
                        ),
                      ),
                    )
                    .toList(),
              ),
            )
          else
            DigitTileRow(
              digits: draw.numbers,
              palette: palette,
              tileColor: palette.indigoTint,
              textColor: palette.onSurface,
              scale: ballScale,
            ),
          const SizedBox(height: 16),
          if (isJackpot)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: palette.hotAmberTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    draw.prizeLabel,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.onHotAmberTint,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (draw.winnersLabel != null)
                    Text(
                      draw.winnersLabel!,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.onHotAmberTint,
                      ),
                    ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: palette.outline)),
              ),
              child: Text(
                draw.prizeLabel,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: palette.onSurfaceSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PinnedTodayBetCard extends StatelessWidget {
  final TicketMatchResult result;
  final SwertePalette palette;
  final bool isTagalog;
  final double ballScale;
  final VoidCallback onAddAnother;
  final VoidCallback onClear;

  const _PinnedTodayBetCard({
    required this.result,
    required this.palette,
    required this.isTagalog,
    required this.ballScale,
    required this.onAddAnother,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final bet = result.ticket;
    final status = result.betStatus;
    final isJackpot = bet.category == DrawCategory.jackpot;

    final Color bg = switch (status) {
      BetStatus.won => palette.emeraldTint,
      BetStatus.missed => const Color(0xFFFEF2F2),
      BetStatus.waiting => palette.primaryTint,
    };

    final Color border = switch (status) {
      BetStatus.won => palette.emeraldWin,
      BetStatus.missed => const Color(0xFFDC2626),
      BetStatus.waiting => palette.primary,
    };

    final Color badgeBg = switch (status) {
      BetStatus.won => palette.emeraldDeep,
      BetStatus.missed => const Color(0xFFDC2626),
      BetStatus.waiting => palette.primary,
    };

    return SwerteCard(
      palette: palette,
      backgroundColor: bg,
      borderColor: border,
      borderWidth: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.push_pin, size: 20, color: border),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  bet.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: status == BetStatus.missed
                        ? const Color(0xFF7F1D1D)
                        : status == BetStatus.won
                            ? palette.onEmeraldTint
                            : palette.onPrimaryTint,
                  ),
                ),
              ),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(minimumSize: const Size(48, 36)),
                child: Text(
                  isTagalog ? 'Alisin' : 'Clear',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: border),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isJackpot)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: bet.numbers.map((n) {
                  final matched = result.matchedNumbers.contains(n);
                  final ballStyle = matched
                      ? LottoBallStyle.emeraldMatched
                      : (status == BetStatus.missed
                          ? LottoBallStyle.missed
                          : LottoBallStyle.primarySolid);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: LottoBall(
                      number: n,
                      style: ballStyle,
                      palette: palette,
                      scale: ballScale,
                    ),
                  );
                }).toList(),
              ),
            )
          else
            DigitTileRow(
              digits: bet.numbers,
              palette: palette,
              tileColor: status == BetStatus.won
                  ? palette.emeraldTint
                  : (status == BetStatus.missed
                      ? const Color(0xFFFEE2E2)
                      : palette.surfaceCard),
              textColor: status == BetStatus.won
                  ? palette.onEmeraldTint
                  : (status == BetStatus.missed
                      ? const Color(0xFF991B1B)
                      : palette.onSurface),
              scale: ballScale,
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isTagalog ? result.statusTextTagalog : result.statusText,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onAddAnother,
                style: OutlinedButton.styleFrom(
                  backgroundColor: palette.surfaceCard,
                  side: BorderSide(color: border),
                  minimumSize: const Size(80, 40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  isTagalog ? '+ Dagdag' : '+ Add Bet',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: border),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayBetPickerSheet extends StatefulWidget {
  final SwerteAppState state;

  const _TodayBetPickerSheet({required this.state});

  @override
  State<_TodayBetPickerSheet> createState() => _TodayBetPickerSheetState();
}

class _TodayBetPickerSheetState extends State<_TodayBetPickerSheet> {
  static const _games = ['6/58', '6/55', '6/49', '6/45', '6/42', '6D', '4D', '3D', '2D'];
  String _selectedGame = '6/55';
  final List<int> _picked = [];

  int get _requiredCount => switch (_selectedGame) {
        '6D' => 6,
        '4D' => 4,
        '3D' => 3,
        '2D' => 2,
        _ => 6,
      };

  int get _maxNum => switch (_selectedGame) {
        '6/58' => 58,
        '6/55' => 55,
        '6/49' => 49,
        '6/45' => 45,
        '6/42' => 42,
        _ => 9,
      };

  bool get _isDigitGame =>
      _selectedGame == '6D' ||
      _selectedGame == '4D' ||
      _selectedGame == '3D' ||
      _selectedGame == '2D';

  void _toggleNumber(int n) {
    setState(() {
      if (_isDigitGame) {
        if (_picked.length < _requiredCount) {
          _picked.add(n);
        }
      } else {
        if (_picked.contains(n)) {
          _picked.remove(n);
        } else if (_picked.length < _requiredCount) {
          _picked.add(n);
          _picked.sort();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final tl = widget.state.isTagalog;
    final minNum = _isDigitGame ? 0 : 1;
    final totalTiles = _maxNum - minNum + 1;
    final ready = _picked.length == _requiredCount;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: p.outlineStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tl ? 'Ilagay ang Taya Ngayon' : "Pin Today's Bet",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.onSurface),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _games.map((g) {
                  final active = _selectedGame == g;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(g),
                      selected: active,
                      selectedColor: p.primary,
                      backgroundColor: p.surface,
                      labelStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: active ? p.onPrimary : p.onSurface,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedGame = g;
                          _picked.clear();
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.outline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _picked.isEmpty
                          ? (tl
                              ? 'Pumili ng $_requiredCount numero sa ibaba'
                              : 'Tap $_requiredCount numbers below')
                          : _picked
                              .map((e) => _isDigitGame ? '$e' : e.toString().padLeft(2, '0'))
                              .join(' - '),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _picked.isEmpty ? p.onSurfaceMuted : p.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (_picked.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _picked.clear()),
                      child: Text(tl ? 'Ulitin' : 'Clear'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                controller: scrollCtrl,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _isDigitGame ? 5 : 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: totalTiles,
                itemBuilder: (ctx, i) {
                  final numVal = minNum + i;
                  final selected = !_isDigitGame && _picked.contains(numVal);
                  return InkWell(
                    onTap: () => _toggleNumber(numVal),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? p.emeraldDeep : p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? p.emeraldDeep : p.outlineStrong,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        _isDigitGame ? '$numVal' : numVal.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: selected ? Colors.white : p.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: ready
                  ? () async {
                      await widget.state.addPinnedTodayBet(
                        gameCode: _selectedGame,
                        numbers: List<int>.from(_picked),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    }
                  : null,
              icon: const Icon(Icons.push_pin),
              label: Text(
                ready
                    ? (tl ? 'I-pin ang Taya sa Ngayon' : 'Pin Bet on Today')
                    : (tl
                        ? 'Pumili pa ng ${_requiredCount - _picked.length}'
                        : 'Pick ${_requiredCount - _picked.length} more'),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: p.emeraldDeep,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
