import 'package:flutter/material.dart';
import '../models/lotto_models.dart';
import '../state/app_state.dart';
import '../theme/swerte_theme.dart';
import '../widgets/swerte_widgets.dart';

class MyNumbersScreen extends StatefulWidget {
  final SwerteAppState state;

  const MyNumbersScreen({super.key, required this.state});

  @override
  State<MyNumbersScreen> createState() => _MyNumbersScreenState();
}

class _MyNumbersScreenState extends State<MyNumbersScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const _drawerGames = [
    ('all', 'All Lotto Games', 'Show all saved bets'),
    ('6/58', 'Ultra Lotto 6/58', 'Tue, Fri, Sun • 9:00 PM'),
    ('6/55', 'Grand Lotto 6/55', 'Mon, Wed, Sat • 9:00 PM'),
    ('6/49', 'Super Lotto 6/49', 'Tue, Thu, Sun • 9:00 PM'),
    ('6/45', 'Mega Lotto 6/45', 'Mon, Wed, Fri • 9:00 PM'),
    ('6/42', 'Lotto 6/42', 'Tue, Thu, Sat • 9:00 PM'),
    ('6D', '6D Lotto', 'Tue, Thu, Sat • 9:00 PM'),
    ('4D', '4D Lotto', 'Mon, Wed, Fri • 9:00 PM'),
    ('3D', '3D Lotto (Swertres)', 'Daily 2PM, 5PM, 9PM'),
    ('2D', '2D Lotto (EZ2)', 'Daily 2PM, 5PM, 9PM'),
  ];

  void _showTapToPickModal(BuildContext context, {String? initialGame}) {
    final game = initialGame ??
        (widget.state.selectedBetGame == 'all' ? '6/55' : widget.state.selectedBetGame);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.state.palette.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _TapToPickNumberPadSheet(
        state: widget.state,
        initialGame: game,
      ),
    );
  }

  Future<bool> _showDeleteConfirmDialog(BuildContext context, SavedTicket ticket) async {
    final p = widget.state.palette;
    final tl = widget.state.isTagalog;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          tl ? 'Burahin ang Tiket?' : 'Delete Saved Ticket?',
          style: TextStyle(color: p.onSurface, fontWeight: FontWeight.w800),
        ),
        content: Text(
          tl
              ? 'Sigurado ka bang gusto mong burahin ang "${ticket.title}"?'
              : 'Are you sure you want to delete "${ticket.title}"?',
          style: TextStyle(fontSize: 17, color: p.onSurfaceSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
            child: Text(tl ? 'Huwag' : 'Cancel', style: const TextStyle(fontSize: 16)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              minimumSize: const Size(100, 48),
            ),
            child: Text(tl ? 'Burahin' : 'Delete', style: const TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _confirmDelete(BuildContext context, SavedTicket ticket) async {
    final confirmed = await _showDeleteConfirmDialog(context, ticket);
    if (confirmed) {
      await widget.state.deleteSavedTicket(ticket.id);
    }
  }

  String _selectedGameLabel() {
    for (final g in _drawerGames) {
      if (g.$1.toLowerCase() == widget.state.selectedBetGame.toLowerCase()) {
        return g.$2;
      }
    }
    return 'All Lotto Games';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final tl = widget.state.isTagalog;
    final matches = widget.state.filteredTicketMatches;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: p.surface,
      drawer: Drawer(
        backgroundColor: p.surfaceCard,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tl ? 'Piliin ang Larong Tinayaan' : 'Choose Lotto Game',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: p.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tl
                          ? 'Awtomatikong mag-a-update kapag may resulta na'
                          : 'Your bets update automatically when results arrive',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _drawerGames.length,
                  itemBuilder: (ctx, i) {
                    final (code, title, schedule) = _drawerGames[i];
                    final selected =
                        widget.state.selectedBetGame.toLowerCase() == code.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        onTap: () {
                          widget.state.setSelectedBetGame(code);
                          Navigator.of(ctx).pop();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? p.primaryTint : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: selected ? Border.all(color: p.primary, width: 1.5) : null,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: selected ? p.primary : p.onSurface,
                                      ),
                                    ),
                                    Text(
                                      schedule,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: p.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected) Icon(Icons.check_circle, color: p.primary, size: 22),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _showTapToPickModal(context);
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(tl ? 'Maglagay ng Taya' : 'Place New Bet'),
                  style: FilledButton.styleFrom(
                    backgroundColor: p.emeraldDeep,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                icon: Icon(Icons.menu, color: p.onSurface, size: 28),
                tooltip: tl ? 'Piliin ang Laro' : 'Choose Lotto Game',
                style: IconButton.styleFrom(
                  backgroundColor: p.surfaceCard,
                  side: BorderSide(color: p.outline),
                  minimumSize: const Size(48, 48),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tl ? 'Mga Naka-save Kong Numero' : 'My Saved Numbers',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: p.onSurface,
                        letterSpacing: -0.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tl
                          ? 'Awtomatikong tinitingnan pagkatapos ng bawat draw'
                          : 'Automatically checked after every draw',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.onSurfaceSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Active Bet Game Chip + Quick Refresh
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _scaffoldKey.currentState?.openDrawer(),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.primaryTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.outline),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.confirmation_number, size: 18, color: p.onPrimaryTint),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${tl ? "Laro:" : "Game:"} ${_selectedGameLabel()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.onPrimaryTint,
                            ),
                          ),
                        ),
                        Icon(Icons.arrow_drop_down, color: p.onPrimaryTint),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: widget.state.isFetchingToday
                    ? null
                    : () => widget.state.refreshTodaysResults(),
                icon: widget.state.isFetchingToday
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: p.primary),
                      )
                    : Icon(Icons.refresh, size: 18, color: p.primary),
                label: Text(
                  tl ? 'Suriin' : 'Check',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.primary),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(84, 44),
                  side: BorderSide(color: p.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Full-Width Tap-to-Pick Add Button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _showTapToPickModal(context),
              icon: const Icon(Icons.add_circle, size: 22),
              label: Text(tl ? '+ Magdagdag ng Paboritong Numero' : '+ Add My Favorite Numbers'),
              style: FilledButton.styleFrom(
                backgroundColor: p.emeraldDeep,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (matches.isEmpty)
            SwerteCard(
              palette: p,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  tl
                      ? 'Wala pang naka-save na taya para sa larong ito.'
                      : 'No saved bets for this game yet. Tap above to add one!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, color: p.onSurfaceMuted),
                ),
              ),
            )
          else
            for (final match in matches) ...[
              Dismissible(
                key: ValueKey('saved-${match.ticket.id}'),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _showDeleteConfirmDialog(context, match.ticket),
                onDismissed: (_) => widget.state.deleteSavedTicket(match.ticket.id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.delete_outline, color: Colors.white, size: 26),
                      const SizedBox(width: 8),
                      Text(
                        tl ? 'Burahin' : 'Delete',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                child: _SavedTicketCard(
                  match: match,
                  palette: p,
                  isTagalog: tl,
                  ballScale: widget.state.uiScale,
                  onDelete: () => _confirmDelete(context, match.ticket),
                ),
              ),
              const SizedBox(height: 16),
            ],
        ],
      ),
    );
  }
}

class _SavedTicketCard extends StatelessWidget {
  final TicketMatchResult match;
  final SwertePalette palette;
  final bool isTagalog;
  final double ballScale;
  final VoidCallback onDelete;

  const _SavedTicketCard({
    required this.match,
    required this.palette,
    required this.isTagalog,
    required this.ballScale,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ticket = match.ticket;
    final isJackpot = ticket.category == DrawCategory.jackpot;
    final status = match.betStatus;

    final Color cardBg = switch (status) {
      BetStatus.won => palette.emeraldTint,
      BetStatus.missed => const Color(0xFFFEF2F2),
      BetStatus.waiting => palette.surfaceCard,
    };

    final Color cardBorder = switch (status) {
      BetStatus.won => palette.emeraldWin,
      BetStatus.missed => const Color(0xFFDC2626),
      BetStatus.waiting => palette.outline,
    };

    final double borderWidth = status == BetStatus.waiting ? 1 : 2;

    return SwerteCard(
      palette: palette,
      backgroundColor: cardBg,
      borderColor: cardBorder,
      borderWidth: borderWidth,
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
                ticket.title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: status == BetStatus.missed
                      ? const Color(0xFF7F1D1D)
                      : status == BetStatus.won
                          ? palette.onEmeraldTint
                          : palette.onSurfaceCard,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isJackpot ? palette.primaryTint : palette.indigoTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  ticket.gameName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isJackpot ? palette.onPrimaryTint : palette.onIndigoTint,
                  ),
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
                children: ticket.numbers.map((n) {
                  final matched = match.matchedNumbers.contains(n);
                  final ballStyle = matched
                      ? LottoBallStyle.emeraldMatched
                      : (status == BetStatus.missed
                          ? LottoBallStyle.missed
                          : LottoBallStyle.subtle);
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
              digits: ticket.numbers,
              palette: palette,
              tileColor: status == BetStatus.won
                  ? palette.emeraldTint
                  : (status == BetStatus.missed
                      ? const Color(0xFFFEE2E2)
                      : palette.surfaceSubtle),
              textColor: status == BetStatus.won
                  ? palette.onEmeraldTint
                  : (status == BetStatus.missed
                      ? const Color(0xFF991B1B)
                      : palette.onSurface),
              scale: ballScale,
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: cardBorder.withValues(alpha: 0.4))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: switch (status) {
                          BetStatus.won => palette.emeraldDeep,
                          BetStatus.missed => const Color(0xFFDC2626),
                          BetStatus.waiting => palette.surfaceSubtle,
                        },
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isTagalog ? match.statusTextTagalog : match.statusText,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: status == BetStatus.waiting ? palette.onSurface : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, size: 20, color: palette.onSurfaceSecondary),
                  label: Text(
                    isTagalog ? 'Burahin' : 'Delete',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.onSurfaceSecondary,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: palette.surfaceCard,
                    minimumSize: const Size(88, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    side: BorderSide(color: palette.outline),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TapToPickNumberPadSheet extends StatefulWidget {
  final SwerteAppState state;
  final String initialGame;

  const _TapToPickNumberPadSheet({
    required this.state,
    required this.initialGame,
  });

  @override
  State<_TapToPickNumberPadSheet> createState() => _TapToPickNumberPadSheetState();
}

class _TapToPickNumberPadSheetState extends State<_TapToPickNumberPadSheet> {
  static const _games = ['6/58', '6/55', '6/49', '6/45', '6/42', '6D', '4D', '3D', '2D'];
  late String _selectedGame;
  final List<int> _picked = [];
  late final TextEditingController _labelCtrl;

  @override
  void initState() {
    super.initState();
    _selectedGame = _games.contains(widget.initialGame) ? widget.initialGame : '6/55';
    _labelCtrl = TextEditingController(text: 'My Lucky Numbers');
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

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
      initialChildSize: 0.88,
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
              tl ? 'Pindutin ang Iyong mga Numero' : 'Tap to Pick Your Numbers',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.onSurface),
            ),
            const SizedBox(height: 10),

            // Game selector chips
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

            TextField(
              controller: _labelCtrl,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.onSurface),
              decoration: InputDecoration(
                labelText: tl ? 'Pangalan ng Tiket (hal. Numero ni Tatay)' : 'Label (e.g. Dad\'s Lucky Set)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
            const SizedBox(height: 10),

            // Selected numbers preview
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
                          : _picked.map((e) => _isDigitGame ? '$e' : e.toString().padLeft(2, '0')).join(' - '),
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

            // Oversized Tap-to-Pick Grid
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
                      await widget.state.addSavedTicket(
                        title: _labelCtrl.text.trim().isEmpty
                            ? 'My Lucky $_selectedGame'
                            : _labelCtrl.text.trim(),
                        gameCode: _selectedGame,
                        numbers: List<int>.from(_picked),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    }
                  : null,
              icon: const Icon(Icons.check_circle),
              label: Text(
                ready
                    ? (tl ? 'I-save ang Tiket' : 'Save Ticket')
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
