import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../audio/audio_scope.dart';
import '../features/harmony/harmony_panel.dart';
import '../features/metronome/metronome_screen.dart';
import '../features/player/player_panel.dart';
import '../features/tuner/tuner_panel.dart';
import '../l10n/app_localizations.dart';
import '../widgets/dial.dart';
import '../widgets/flip_detector.dart';
import '../widgets/navigation_edge.dart';
import '../widgets/section_float.dart';
import '../widgets/section_icons.dart';
import 'app_navigation.dart';
import 'install_button.dart';
import 'notice.dart';
import 'settings.dart';
import 'settings_page.dart';
import 'style.dart';
import 'system_io.dart'
    if (dart.library.js_interop) 'system_web.dart'
    as system;
import 'theme.dart';
import 'welcome.dart';

/// Main screen with bottom navigation between the app's sections.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// One per [AppSection], in the same order.
  static const _screens = [
    MetronomeScreen(),
    HarmonyPanel(),
    PlayerPanel(),
    TunerPanel(),
  ];

  /// Swiping moves between the sections; a tap on a tab or an action link
  /// moves the page to match.
  /// Made at the first build, on the section the app opens on.
  late final _pages = PageController(
    initialPage: AudioScope.of(context).navigation.section.index,
  );

  /// The scroll of each section's page, for the disc under them.
  final _scrolls = SectionScrolls();

  /// Keeps the sections' state when the phone turns and the pages move from
  /// under the bottom bar to beside the rail.
  final _pagesKey = GlobalKey();

  /// True while the page slides to a section chosen elsewhere, so that the
  /// sections it crosses are not opened one after the other.
  var _sliding = false;

  /// True while the welcome of the first launch is open.
  var _guideOpen = false;

  /// The web page is opening again under its service worker, once the
  /// first-launch question closed: nothing more is shown on this one.
  var _pageGoing = false;

  /// What this screen follows, out of its build: the section chosen
  /// elsewhere (the page slides to it) and the settings (the swipe hint).
  AppNavigation? _navigation;
  AppSettings? _settings;

  @override
  void initState() {
    super.initState();
    // The first time, what the player came for (the guide to the gestures
    // is a tap away there).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = AudioScope.of(context).settings;
      if (settings.seenGuide) return;
      // A link (a shortcut on the launcher icon) that already opened another
      // section has answered the question.
      if (AudioScope.of(context).navigation.section != AppSection.harmony) {
        settings.markGuideSeen();
        return;
      }
      // The swipe hint waits for the guide to close, then still comes the
      // first time the phone is sideways (see [_hintSwipe]).
      // Seen once closed: on the web the page may reload itself under its
      // service worker meanwhile, and the question would be lost with it;
      // the reload waits for it.
      _guideOpen = true;
      system.holdPageReload(true);
      showWelcome(context).whenComplete(() {
        settings.markGuideSeen();
        // A page about to open again shows its hint once it has.
        _pageGoing = system.holdPageReload(false);
        _guideOpen = false;
        // A phone already sideways gets its hint now.
        if (mounted) _hintSwipe();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The settings page or a dialog on top hides the tuner, and the
    // microphone must stop with it (see AppNavigation.tunerVisible).
    final route = ModalRoute.of(context);
    final scope = AudioScope.of(context);
    final navigation = scope.navigation;
    // Not while building, since the tuner's own widgets listen to the
    // change; read again then, in case the page came and went meanwhile.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) navigation.setCovered(!(route?.isCurrent ?? true));
    });
    if (navigation != _navigation) {
      _navigation?.removeListener(_followSection);
      _navigation = navigation..addListener(_followSection);
    }
    if (scope.settings != _settings) {
      _settings?.removeListener(_hintSwipe);
      _settings = scope.settings..addListener(_hintSwipe);
    }
    // Also when the phone turns: this reads the screen's size.
    _hintSwipe();
  }

  @override
  void dispose() {
    _navigation?.removeListener(_followSection);
    _settings?.removeListener(_hintSwipe);
    _pages.dispose();
    _scrolls.dispose();
    super.dispose();
  }

  /// A section chosen elsewhere (a tab, a flick, an action link): once the
  /// screen is built again for it, the page slides there.
  void _followSection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigation = _navigation;
      if (mounted && navigation != null) _showSection(navigation.section);
    });
  }

  Future<void> _showSection(AppSection section) async {
    if (!_pages.hasClients) return;
    final page = _pages.page?.round() ?? 0;
    if (page == section.index) return;
    // With the animations turned off (Windows "Animation effects", Android
    // "Remove animations") the page jumps: a slide of no length never
    // moves at all.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(section.index);
      return;
    }
    _sliding = true;
    try {
      await _pages.animateToPage(
        section.index,
        duration: Durations.medium1,
        curve: Easing.standard,
      );
    } finally {
      _sliding = false;
    }
  }

  /// A vertical flick in landscape: [direction] +1 is the next section.
  void _flip(int direction) {
    final navigation = AudioScope.of(context).navigation;
    final i = navigation.section.index + direction;
    if (i < 0 || i >= AppSection.values.length) return;
    navigation.open(AppSection.values[i]);
  }

  /// The first time the phone is turned sideways, says once how to change
  /// section there: the guide shown at the first launch was read with the
  /// phone upright, where the swipe is the other way. Asked when the phone
  /// turns, when the settings change (gestures unlocked) and when the guide
  /// closes.
  void _hintSwipe() {
    if (!_mayHintSwipe) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Asked again: a song whose link opened the app has its page by now.
      if (!_mayHintSwipe) return;
      _settings!.markSwipeHintSeen();
      NoticeHost.of(context).show(AppLocalizations.of(context).swipeHint);
    });
  }

  bool get _mayHintSwipe {
    final settings = _settings;
    return mounted &&
        settings != null &&
        DialLayout.isLandscape(context) &&
        !settings.gesturesLocked &&
        !_guideOpen &&
        !_pageGoing &&
        // The page of a song is over the sections: the next time, then.
        !AudioScope.of(context).songs.editing &&
        !settings.seenSwipeHint &&
        // Not at the very first launch: the guide opens then.
        settings.seenGuide;
  }

  /// A tap on a tab goes to its section; what plays is started and stopped
  /// from the section itself (the middle of its dial).
  void _onDestination(int i) =>
      AudioScope.of(context).navigation.open(AppSection.values[i]);

  /// The sections, one page each, over the still disc.
  Widget _sectionPages({
    required AppNavigation navigation,
    required bool landscape,
    required bool locked,
  }) {
    final section = navigation.section;
    return Stack(
      children: [
        // The disc stays still under the pages: moving between sections
        // only the ring and the controls come and go over it.
        Positioned.fill(
          child: DialBackdrop(
            pages: _pages,
            scrolls: _scrolls,
            landscape: landscape,
            disc: LowEndColors.of(context).disc,
            hub: Theme.of(context).colorScheme.surface,
          ),
        ),
        // Tells the app when the sections stop sliding (see
        // AppNavigation.sliding); the pages' own scrolls are deeper.
        NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.depth == 0) {
              if (n is ScrollStartNotification) {
                navigation.sliding.value = true;
              } else if (n is ScrollEndNotification) {
                navigation.sliding.value = false;
              }
            }
            return false;
          },
          child: PageView(
            key: _pagesKey,
            controller: _pages,
            // Landscape: the tabs are a column, so the sections follow
            // vertically, by a flick on the dial or the rail (see
            // FlipDetector), not on the rows, which scroll.
            scrollDirection: landscape ? Axis.vertical : Axis.horizontal,
            physics: landscape || locked
                ? const NeverScrollableScrollPhysics()
                : null,
            onPageChanged: (i) {
              if (!_sliding) navigation.open(AppSection.values[i]);
            },
            children: [
              for (var i = 0; i < _screens.length; i++)
                SectionFloat(
                  pages: _pages,
                  index: i,
                  scrolls: _scrolls,
                  child: _KeepAlive(
                    // The page view slides its pages; they stay in place
                    // and float (see [SectionFloat.page]).
                    child: SectionFloat.page(
                      pages: _pages,
                      index: i,
                      axis: landscape ? Axis.vertical : Axis.horizontal,
                      direction: Directionality.of(context),
                      // The sections out of sight keep their state but
                      // not their animations: a metronome playing behind
                      // the tuner runs no frames for a ring nobody sees.
                      child: TickerMode(
                        enabled: i == section.index,
                        child: _screens[i],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AudioScope.of(context);
    final navigation = scope.navigation;
    return ListenableBuilder(
      listenable: Listenable.merge([navigation, scope.settings]),
      builder: (context, _) {
        final section = navigation.section;
        final landscape = DialLayout.isLandscape(context);
        final locked = scope.settings.gesturesLocked;
        final pages = _sectionPages(
          navigation: navigation,
          landscape: landscape,
          locked: locked,
        );
        final tabs = _tabs(AppLocalizations.of(context));
        return Scaffold(
          appBar: AppBar(
            key: const Key('appFrame'),
            toolbarHeight: LowEndShape.navigationBaseLine,
            automaticallyImplyLeading: false,
            backgroundColor: LowEndColors.of(context).navigationBackground,
            foregroundColor: LowEndColors.of(context).navigationInk,
            systemOverlayStyle: LowEndTheme.systemBars.copyWith(
              systemNavigationBarIconBrightness:
                  !landscape &&
                      ThemeData.estimateBrightnessForColor(
                            LowEndColors.of(context).bottomNavigationBackground,
                          ) ==
                          Brightness.light
                  ? Brightness.dark
                  : Brightness.light,
            ),
          ),
          body: Stack(
            children: [
              SectionFlip(
                onFlip: locked ? null : _flip,
                child: SafeArea(
                  bottom: false,
                  child: landscape
                      ? Row(
                          children: [
                            _TabRail(
                              tabs: tabs,
                              selected: section,
                              onSelected: _onDestination,
                            ),
                            Expanded(child: pages),
                          ],
                        )
                      : pages,
                ),
              ),
              _InstallButton(landscape: landscape),
              const _SettingsButton(),
            ],
          ),
          // The tabs only go to a section; each one starts and stops its own
          // sound (the middle of the dial).
          bottomNavigationBar: landscape
              ? null
              : _TabBar(
                  tabs: tabs,
                  selected: section,
                  onSelected: _onDestination,
                ),
        );
      },
    );
  }
}

/// A tab: its section, its icons and its name.
typedef _Tab = ({
  AppSection section,
  Widget icon,
  Widget selectedIcon,
  String label,
});

/// The tabs, in the order of AppSection.
List<_Tab> _tabs(AppLocalizations l10n) => [
  (
    section: AppSection.metronome,
    icon: const SectionIcon(SectionGlyph.metronome),
    selectedIcon: const SectionIcon(SectionGlyph.metronome, filled: true),
    label: l10n.metronomeTab,
  ),
  (
    section: AppSection.harmony,
    icon: const SectionIcon(SectionGlyph.piano),
    selectedIcon: const SectionIcon(SectionGlyph.piano, filled: true),
    label: l10n.harmonyTab,
  ),
  // The Player's tab has a Material icon: headphones.
  (
    section: AppSection.player,
    icon: const Icon(Icons.headphones_outlined),
    selectedIcon: const Icon(Icons.headphones),
    label: l10n.playerTab,
  ),
  (
    section: AppSection.tuner,
    icon: const SectionIcon(SectionGlyph.tuningFork),
    selectedIcon: const SectionIcon(SectionGlyph.tuningFork, filled: true),
    label: l10n.tunerTab,
  ),
];

/// The tabs in landscape: a rail on the left, with their names, where a
/// vertical flick also changes section.
class _TabRail extends StatelessWidget {
  const _TabRail({
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<_Tab> tabs;
  final AppSection selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return FlipDetector(
      child: Container(
        width: LowEndShape.railWidth,
        // The accent line that parts the tabs from the dial, fading into
        // the ground, as above the bottom bar.
        padding: const EdgeInsetsDirectional.only(
          end: LowEndShape.navigationLine,
        ),
        decoration: NavigationEdge(
          ground: LowEndColors.of(context).bottomNavigationBackground,
          accent: LowEndColors.of(context).bottomNavigationBorder,
          side: NavigationEdgeSide.end,
        ),
        child: NavigationRail(
          key: const Key('tabRail'),
          // The frame paints the ground and the glow.
          backgroundColor: Colors.transparent,
          selectedIndex: selected.index,
          onDestinationSelected: onSelected,
          labelType: NavigationRailLabelType.all,
          groupAlignment: 0,
          destinations: [
            for (final t in tabs)
              NavigationRailDestination(
                icon: _TabIcon(section: t.section, icon: t.icon),
                selectedIcon: _TabIcon(
                  section: t.section,
                  icon: _ShadowedIcon(icon: t.selectedIcon),
                ),
                label: FittedBox(fit: BoxFit.scaleDown, child: Text(t.label)),
              ),
          ],
        ),
      ),
    );
  }
}

/// The tabs upright: icons only, in a bar at the bottom.
class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<_Tab> tabs;
  final AppSection selected;
  final ValueChanged<int> onSelected;

  /// The bottom bar built by [bar] at the height it gets. Over three-button
  /// navigation (or no system bar) it is [LowEndShape.navigationBarHeight]
  /// above the system's inset. With gesture navigation its icons centre in
  /// the whole band down to the edge, part of it over the home strip (which
  /// is only swiped): the band is lower and the icons do not float high.
  static Widget _gestureBar(
    BuildContext context,
    Widget Function(double height) bar,
  ) {
    final inset = MediaQuery.paddingOf(context).bottom;
    if (inset == 0 || inset >= kMinInteractiveDimension) {
      return bar(LowEndShape.navigationBarHeight);
    }
    return MediaQuery.removePadding(
      context: context,
      // The screen's whole padding reaches here, the status bar's too.
      removeTop: true,
      removeBottom: true,
      child: bar(
        math.max(
          LowEndShape.navigationBarHeight,
          LowEndShape.navigationBarHeight +
              inset -
              LowEndShape.navigationGestureOverlap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('bottomNavigationFrame'),
      margin: const EdgeInsets.only(top: 8),
      // A thin accent line over the tabs, fading down into the ground: the
      // only edge between the controls and the bar.
      padding: const EdgeInsets.only(top: LowEndShape.navigationLine),
      decoration: NavigationEdge(
        ground: LowEndColors.of(context).bottomNavigationBackground,
        accent: LowEndColors.of(context).bottomNavigationBorder,
        side: NavigationEdgeSide.top,
      ),
      child: _gestureBar(
        context,
        (height) => NavigationBar(
          height: height,
          // The frame paints the ground and the glow under it.
          backgroundColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
          animationDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : Durations.medium1,
          selectedIndex: selected.index,
          onDestinationSelected: onSelected,
          destinations: [
            for (final t in tabs)
              NavigationDestination(
                icon: _TabIcon(section: t.section, icon: t.icon),
                selectedIcon: _TabIcon(
                  section: t.section,
                  icon: _ShadowedIcon(icon: t.selectedIcon),
                ),
                label: t.label,
              ),
          ],
        ),
      ),
    );
  }
}

/// "Install the app", only in a browser tab of the web app that can
/// install it: a phone with an arrow, or a screen on a computer. Top left;
/// beside the settings in landscape, where the tabs are on the left.
class _InstallButton extends StatelessWidget {
  const _InstallButton({required this.landscape});

  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final install = AudioScope.of(context).install;
    return ListenableBuilder(
      listenable: install,
      builder: (context, _) {
        if (!install.offered) return const SizedBox.shrink();
        return PositionedDirectional(
          top: 0,
          start: landscape ? null : 0,
          end: landscape ? kMinInteractiveDimension : null,
          child: SafeArea(
            bottom: false,
            child: IconButton(
              key: const Key('installApp'),
              style: IconButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size.square(kMinInteractiveDimension),
              ),
              icon: Icon(installIcon(install)),
              tooltip: AppLocalizations.of(context).installButton,
              onPressed: () => installLowEndFrom(context, install),
            ),
          ),
        );
      },
    );
  }
}

/// The gear, top right: opens the settings.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: 0,
      end: 0,
      child: SafeArea(
        bottom: false,
        child: IconButton(
          style: IconButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size.square(kMinInteractiveDimension),
          ),
          icon: const Icon(Icons.settings_outlined),
          tooltip: AppLocalizations.of(context).settingsTitle,
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
        ),
      ),
    );
  }
}

/// The open tab's filled icon over a dark copy of itself, a little down and
/// to the right: a shadow, as Threads marks its open tab (no pill).
class _ShadowedIcon extends StatelessWidget {
  const _ShadowedIcon({required this.icon});

  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: const Offset(
            LowEndShape.tabShadowOffset,
            LowEndShape.tabShadowOffset,
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              color: LowEndColors.of(context).bottomNavigationShadow,
            ),
            child: icon,
          ),
        ),
        icon,
      ],
    );
  }
}

/// The icon of a tab, with a dot while its section plays: from the tuner or
/// the other section, the click, the harmony or the track going on is seen,
/// not only heard. The tuner's dot is its tuning fork sounding.
class _TabIcon extends StatelessWidget {
  const _TabIcon({required this.section, required this.icon});

  final AppSection section;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final scope = AudioScope.of(context);
    final Listenable sound = switch (section) {
      AppSection.metronome => scope.metronome,
      AppSection.harmony => scope.harmony,
      AppSection.player => scope.player,
      AppSection.tuner => scope.referenceTone,
    };
    // Only the icon listens: the bar is not built again on every change.
    return ListenableBuilder(
      listenable: sound,
      builder: (context, _) {
        final playing = switch (section) {
          AppSection.metronome => scope.metronome.isPlaying,
          AppSection.harmony => scope.harmony.isPlaying,
          AppSection.player => scope.player.isPlaying,
          AppSection.tuner => scope.referenceTone.isPlaying,
        };
        return Semantics(
          value: playing ? AppLocalizations.of(context).sectionPlaying : null,
          child: Badge(
            isLabelVisible: playing,
            // A dot ringed in the ground, to stand off the icon.
            backgroundColor: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.all(2),
            largeSize: 10,
            offset: const Offset(5, -4),
            label: const _PlayingDot(),
            child: icon,
          ),
        );
      },
    );
  }
}

/// The dot of a section that is playing.
class _PlayingDot extends StatelessWidget {
  const _PlayingDot();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 6,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).badgeTheme.backgroundColor,
      ),
    ),
  );
}

/// Keeps a section alive while it is off screen (its state, and the
/// microphone and sound it manages, must not restart on every swipe).
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
