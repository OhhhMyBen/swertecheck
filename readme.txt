================================================================================
SWERTECHECK  -  PCSO Lotto Results Checker & Lucky Picks Helper
================================================================================

WHAT IS THIS APP?
-----------------
SwerteCheck is a Flutter mobile app (Android / iOS / Web / Windows) designed for
older adults in the Philippines to easily check PCSO lotto results, check their
saved "alaga" number combinations automatically, browse past draws, and get
lucky-pick suggestions based on recent draw history.

Design goals (from the Stitch project "SwerteCheck Lotto App"):
  - Large text, large touch targets (48px+), oversized lottery balls
  - High contrast, 5 selectable color modes
  - English / Tagalog language switch
  - No login or account needed - everything is stored on the device

Design source : Stitch project "SwerteCheck Lotto App"
Logo          : logo.jpeg (used in the Today header and as the launcher icon)


THE 5 TABS (BOTTOM NAVIGATION)
------------------------------
  1. Today        - latest PCSO winning numbers + ticket match alert
  2. My Numbers   - saved favorite combinations, auto-checked after each draw
  3. Past Draws   - searchable archive of previous draws (cached offline)
  4. Lucky Picks  - predicted number sets for every game (list view)
  5. Display      - text size, color mode, language, notifications, game order


PROJECT STRUCTURE  (all app code is under lib/)
-----------------------------------------------

lib/main.dart
    App entry point. Creates SwerteAppState, calls initialize(), applies the
    selected theme + global text scale (MediaQuery), and builds SwerteShell:
    an IndexedStack of the 5 screens with the bottom navigation bar.

lib/models/lotto_models.dart
    Plain data classes:
      - LottoDraw          one official draw (game, numbers, date, jackpot...)
      - SavedTicket        a user's saved combination
      - TicketMatchResult  result of checking a ticket against draws
      - LuckyPickSet       one predicted set (Set A / B / C) + saved flag
      - HotColdInsights    top 3 hot and top 3 cold numbers
      - DrawCategory       enum: jackpot (6-ball) or daily (3D/2D/4D/6D)
    Each model that is stored locally has toMap()/fromMap() for SQLite.

lib/state/app_state.dart   (SwerteAppState - the "brain" of the app)
    A ChangeNotifier that every screen listens to. It owns:
      - current tab, text scale (100%-150%), color mode, language, notifications
      - Today's draws, saved tickets, past-draw results, lucky pick sets
      - lotto game display order (drag & drop hierarchy)
    Key actions: initialize(), refreshTodaysResults(), searchPastDraws(),
    syncAllGamesHistory(), speakTodaysResults(), addSavedTicket(),
    deleteSavedTicket(), toggleSaveLuckySetForGame(), reorderGame(),
    setColorMode(), setLanguage(), toggleNotify().
    Settings are persisted with shared_preferences. Startup and network errors
    are caught so the UI never stays blank (falls back to in-memory data).

lib/theme/swerte_theme.dart
    SwertePalette (all colors) and the 5 color modes:
    Daylight Crisp, Warm Paper, Midnight Slate, High-Contrast Gold, Soft Sage.
    SwerteTheme.buildTheme() converts a palette into a Flutter ThemeData.

lib/widgets/swerte_widgets.dart
    Shared UI building blocks:
      - SwerteCard       rounded white card used everywhere
      - LottoBall        circular ball (blue 3D, emerald matched, hot, cold...)
      - DigitTileRow     square digit tiles for 3D / 2D / 4D / 6D
      - SwerteBottomNav  flexible 5-tab bottom navigation bar


SCREENS  (lib/screens/)
-----------------------

today_screen.dart                (Tab 1 - Today)
    - Header with logo, "last updated" time and an Update button
    - "Read Winning Numbers Aloud" button (on-device text-to-speech)
    - Green ticket-match banner when a saved ticket matches (match count,
      estimated prize, claim location, button to open My Numbers)
    - Filter pills: All Games / 6-Ball Lotto / 3D & 2D Daily
    - Draw cards (balls or digit tiles + jackpot / winners), sorted by the
      user's game order. If there is no draw yet today, the latest results are
      shown with an info banner.

my_numbers_screen.dart           (Tab 2 - My Numbers)
    - "+ Add My Favorite Numbers" opens a tap-to-pick number pad
      (01-58 for 6-ball games, 0-9 for digit games) with a custom label
    - Each saved ticket shows matched numbers in emerald green, match count,
      prize guide and "Lotto Outlet" / "PCSO Branch" claim hint
    - Slide a card to the left to delete; both swipe and the Delete button
      show a confirmation dialog first

past_draws_screen.dart           (Tab 3 - Past Draws)
    - Game dropdown (All, 6/58, 6/55, 6/49, 6/45, 6/42, 6D, 4D, 3D, 2D)
    - Date-range picker + "Show Past Results" (cached results show instantly,
      then refresh from the network in the background)
    - "Sync Full History" button (6/58, 6/55, 6/49, 6/45, 6/42, 6D) with a
      12-second timeout so it can never spin forever

lucky_picks_screen.dart          (Tab 4 - Lucky Picks)
    - One list: every game (6/58, 6/55, 6/49, 6/45, 6/42, 6D, 3D) already
      shows its Set A / Set B / Set C, a "+ Save" button per set, how many
      recent draws were analyzed, and Hot / Cold numbers
    - "Generate New Lucky Picks" regenerates all games at once
    - Games follow the same order set on the Display tab

display_comfort_screen.dart      (Tab 5 - Display)
    - Text & Number Size slider (100%-150%) with -/+ buttons and live preview
    - 5 color modes
    - "Lotto Display Order": drag & drop list to put games at the top/bottom
      (affects Today and Lucky Picks), with a Reset button
    - English / Tagalog switch
    - Notification toggle (alerts after the 2 PM, 5 PM and 9 PM draws)


SERVICES  (lib/services/)
-------------------------

pcso_service.dart
    Gets results. Tries pcso.gov.ph/SearchLottoResult.aspx first (it is usually
    blocked with 403 by Akamai for apps), then falls back to the PhilNews
    WordPress JSON API (category "PCSO Lotto Result") and parses the posts into
    LottoDraw objects (6/58, 6/55, 6/49, 6/45, 6/42, 6D, 4D, 3D, 2D).
    Also contains fetchAllGamesHistory() for the history sync.

database_service.dart
    Local SQLite database (sqflite). Tables:
      - saved_tickets   the user's saved combinations
      - draw_results    cached draws (offline history, feeds Lucky Picks)
    Seeds real Dec 7-8 2026 PCSO draws on first launch. getTodaysDraws() falls
    back to the latest draw per game when today has no draws yet.

prize_matcher.dart
    Compares saved tickets with the draws: match count, estimated prize and
    where to claim (Lotto Outlet for small prizes, PCSO Branch for large ones).

tts_service.dart
    On-device text-to-speech (flutter_tts), English or Tagalog, slow speed.

notification_service.dart
    Local notifications (flutter_local_notifications): daily alerts after the
    2 PM, 5 PM and 9 PM draws, plus an immediate alert when a ticket matches.

predictor_engine.dart
    Thin wrapper that forwards to the prediction algorithm below.


PREDICTION ALGORITHM  (lib/predictor/)  <-- EDIT THIS TO CHANGE PREDICTIONS
---------------------------------------------------------------------------

lotto_prediction_algorithm.dart
    The file that decides how the next numbers are guessed. Draws are passed
    in NEWEST FIRST. At the top of the file are tunable weights:
        baseWeight, frequencyWeight, recencyWeight, overdueGapWeight,
        minOddCount, maxOddCount, minSumRatio, maxSumRatio
    Main functions:
        computeNumberWeights()  score every number from recent draws
        computeHotCold()        top 3 hot (frequent) / top 3 cold (overdue)
        predictNextSets()       build Set A / B / C using weighted random
                                picks + odd/even balance + sum range rules
    Note: lotto draws are random; the predictions are for fun only.


OTHER FILES
-----------
pubspec.yaml          dependencies, assets (logo.jpeg), launcher icon config
logo.jpeg             app logo / launcher icon source
test/widget_test.dart unit + widget tests (prize matcher, predictor, parsers,
                      reordering, all 5 tabs, Tagalog switch)
android/app/build.gradle.kts
                      compileSdk 37 + core library desugaring (required by
                      flutter_local_notifications)
android/app/src/main/AndroidManifest.xml
                      INTERNET and POST_NOTIFICATIONS permissions


DATA FLOW (SIMPLE VIEW)
-----------------------
  PhilNews / PCSO  -->  pcso_service  -->  database_service (SQLite cache)
                                                  |
                                                  v
  screens  <--  app_state (SwerteAppState)  <--  prize_matcher / predictor
     |                    |
     |                    +--> tts_service, notification_service
     +--> swerte_widgets + swerte_theme (look and feel)


KEY PACKAGES
------------
http, html           network requests and HTML parsing
sqflite              local database (sqflite_common_ffi is dev-only, for tests)
shared_preferences   saved settings (scale, color mode, language, order)
flutter_tts          text to speech
flutter_local_notifications, timezone   draw alerts
flutter_launcher_icons (dev)            generates icons from logo.jpeg


RUN / TEST
----------
  flutter pub get
  flutter run                     (use a full restart after big changes)
  flutter analyze
  flutter test
  flutter build apk --debug


DISCLAIMER
----------
Lucky Picks are suggestions for fun only. Every lotto draw is random and based
on chance. Always verify official results with PCSO (pcso.gov.ph).
================================================================================
