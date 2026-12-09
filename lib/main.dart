import 'package:flutter/material.dart';
import 'screens/display_comfort_screen.dart';
import 'screens/lucky_picks_screen.dart';
import 'screens/my_numbers_screen.dart';
import 'screens/past_draws_screen.dart';
import 'screens/today_screen.dart';
import 'state/app_state.dart';
import 'theme/swerte_theme.dart';
import 'widgets/swerte_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SwerteCheckApp());
}

class SwerteCheckApp extends StatefulWidget {
  final SwerteAppState? state;
  final bool fetchRemoteOnStart;

  const SwerteCheckApp({
    super.key,
    this.state,
    this.fetchRemoteOnStart = true,
  });

  @override
  State<SwerteCheckApp> createState() => _SwerteCheckAppState();
}

class _SwerteCheckAppState extends State<SwerteCheckApp> {
  late final SwerteAppState _state;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.state == null;
    _state = widget.state ?? SwerteAppState();
    _state.initialize(fetchRemoteOnStart: widget.fetchRemoteOnStart);
  }

  @override
  void dispose() {
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final palette = _state.palette;
        return MaterialApp(
          title: 'SwerteCheck',
          debugShowCheckedModeBanner: false,
          theme: SwerteTheme.buildTheme(palette),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(_state.textScaleFactor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SwerteShell(state: _state),
        );
      },
    );
  }
}

class SwerteShell extends StatelessWidget {
  final SwerteAppState state;

  const SwerteShell({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final palette = state.palette;
    final screens = [
      TodayScreen(state: state),
      MyNumbersScreen(state: state),
      PastDrawsScreen(state: state),
      LuckyPicksScreen(state: state),
      DisplayComfortScreen(state: state),
    ];

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: IndexedStack(
              index: state.currentTabIndex,
              children: screens,
            ),
          ),
        ),
      ),
      bottomNavigationBar: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SwerteBottomNav(
            currentIndex: state.currentTabIndex,
            onTap: state.setTabIndex,
            palette: palette,
            isTagalog: state.isTagalog,
          ),
        ),
      ),
    );
  }
}
