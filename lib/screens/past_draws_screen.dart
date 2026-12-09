import 'package:flutter/material.dart';
import '../models/lotto_models.dart';
import '../state/app_state.dart';
import '../theme/swerte_theme.dart';
import '../widgets/swerte_widgets.dart';

class PastDrawsScreen extends StatefulWidget {
  final SwerteAppState state;

  const PastDrawsScreen({super.key, required this.state});

  @override
  State<PastDrawsScreen> createState() => _PastDrawsScreenState();
}

class _PastDrawsScreenState extends State<PastDrawsScreen> {
  late String _pendingGame;
  late DateTime _pendingStart;
  late DateTime _pendingEnd;

  @override
  void initState() {
    super.initState();
    _pendingGame = widget.state.pastGameFilter;
    _pendingStart = widget.state.pastStartDate;
    _pendingEnd = widget.state.pastEndDate;
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2027, 12, 31),
      initialDateRange: DateTimeRange(start: _pendingStart, end: _pendingEnd),
    );
    if (picked != null) {
      setState(() {
        _pendingStart = picked.start;
        _pendingEnd = picked.end;
      });
    }
  }

  String _formatDateRange(DateTime start, DateTime end) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[start.month - 1]} ${start.day} to ${months[end.month - 1]} ${end.day}, ${end.year}';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final tl = widget.state.isTagalog;
    final draws = widget.state.filteredPastDraws;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text(
          tl ? 'Mga Nakaraang Bola' : 'Past Lotto Draws',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: p.onSurface,
            letterSpacing: -0.25,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tl ? 'Opisyal na talaan mula sa pcso.gov.ph' : 'Official records from pcso.gov.ph',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.onSurfaceSecondary,
          ),
        ),
        const SizedBox(height: 16),

        // Simple Search Filter Card
        SwerteCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _pendingGame,
                isExpanded: true,
                dropdownColor: p.surfaceCard,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.onSurface,
                ),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  filled: true,
                  fillColor: p.surfaceCard,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.outlineStrong, width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.primary, width: 2),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('Game: All Lotto Games')),
                  DropdownMenuItem(value: '6/58', child: Text('Game: Ultra Lotto 6/58')),
                  DropdownMenuItem(value: '6/55', child: Text('Game: Grand Lotto 6/55')),
                  DropdownMenuItem(value: '6/49', child: Text('Game: Super Lotto 6/49')),
                  DropdownMenuItem(value: '6/45', child: Text('Game: Mega Lotto 6/45')),
                  DropdownMenuItem(value: '6/42', child: Text('Game: Lotto 6/42')),
                  DropdownMenuItem(value: '6D', child: Text('Game: 6D Lotto')),
                  DropdownMenuItem(value: '4D', child: Text('Game: 4D Lotto')),
                  DropdownMenuItem(value: '3D', child: Text('Game: 3D Lotto')),
                  DropdownMenuItem(value: '2D', child: Text('Game: 2D Lotto')),
                ],
                onChanged: (val) {
                  if (val == null) return;
                  setState(() => _pendingGame = val);
                },
              ),
              const SizedBox(height: 12),

              // Date range picker button
              InkWell(
                onTap: _pickDateRange,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.outlineStrong, width: 1),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, size: 20, color: p.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formatDateRange(_pendingStart, _pendingEnd),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Icon(Icons.expand_more, size: 22, color: p.onSurfaceMuted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: widget.state.isSearchingPast
                    ? null
                    : () => widget.state.searchPastDraws(
                          gameCode: _pendingGame,
                          startDate: _pendingStart,
                          endDate: _pendingEnd,
                        ),
                icon: widget.state.isSearchingPast
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: p.onPrimary),
                      )
                    : const Icon(Icons.search, size: 22),
                label: Text(tl ? 'Ipakita ang Nakaraang Resulta' : 'Show Past Results'),
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),

              // Full History Sync Button (6/58, 6/55, 6/49, 6/45, 6/42, 6D)
              OutlinedButton.icon(
                onPressed: widget.state.isSyncingHistory
                    ? null
                    : () => widget.state.syncAllGamesHistory(pagesPerGame: 3),
                icon: widget.state.isSyncingHistory
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: p.primary),
                      )
                    : Icon(Icons.cloud_download_outlined, color: p.primary),
                label: Text(
                  widget.state.isSyncingHistory
                      ? (widget.state.historySyncStatus ?? 'Syncing...')
                      : (tl
                          ? 'I-sync ang Buong Kasaysayan (${widget.state.cachedDrawCount})'
                          : 'Sync Full History 6/58–6D (${widget.state.cachedDrawCount} cached)'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.primary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: BorderSide(color: p.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (widget.state.historySyncStatus != null && !widget.state.isSyncingHistory) ...[
                const SizedBox(height: 8),
                Text(
                  widget.state.historySyncStatus!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.emeraldDeep),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (draws.isEmpty)
          SwerteCard(
            palette: p,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                tl
                    ? 'Walang nahanap na resulta para sa petsang ito.'
                    : 'No cached draws found for this game and date range.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: p.onSurfaceMuted),
              ),
            ),
          )
        else
          for (final draw in draws) ...[
            _PastDrawCard(draw: draw, palette: p, ballScale: widget.state.uiScale),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _PastDrawCard extends StatelessWidget {
  final LottoDraw draw;
  final SwertePalette palette;
  final double ballScale;

  const _PastDrawCard({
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
            runSpacing: 4,
            children: [
              Text(
                draw.gameName,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: isJackpot ? palette.primary : palette.indigoBadge,
                ),
              ),
              Text(
                draw.dateLabel,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: palette.onSurfaceSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
                children: draw.numbers
                    .map(
                      (n) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: LottoBall(
                          number: n,
                          style: LottoBallStyle.subtleOutlined,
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
              textColor: palette.onIndigoTint,
              alignment: MainAxisAlignment.start,
              scale: ballScale,
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 10),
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
