import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../widgets/dial.dart';

/// A short notice at the top of the screen, under the status bar, with at
/// most one button: what a snackbar says, where it covers no controls. The
/// sections keep their buttons at the bottom, by the thumb; a notice there
/// hid them for seconds just when they were wanted.
///
/// One at a time: a new one takes the place of the one shown. It goes by
/// itself after [NoticeHost.duration], with its button too, or with a swipe
/// up.
class NoticeHost extends StatefulWidget {
  const NoticeHost({super.key, required this.child});

  final Widget child;

  /// How long a notice stays, as a snackbar's default.
  static const duration = Duration(seconds: 4);

  /// The host above [context]: every screen of the app has one.
  static NoticeHostState of(BuildContext context) =>
      context.findAncestorStateOfType<NoticeHostState>()!;

  @override
  State<NoticeHost> createState() => NoticeHostState();
}

/// One notice on screen.
class Notice {
  Notice._(this.message, this.actionLabel, this.onAction);

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class NoticeHostState extends State<NoticeHost> {
  Notice? _shown;
  Timer? _timer;

  /// Shows [message], with a button [actionLabel] that runs [onAction].
  Notice show(String message, {String? actionLabel, VoidCallback? onAction}) {
    final notice = Notice._(message, actionLabel, onAction);
    _timer?.cancel();
    _timer = Timer(NoticeHost.duration, () => hide(notice));
    setState(() => _shown = notice);
    return notice;
  }

  /// Takes [notice] (or whatever is shown) off the screen.
  void hide([Notice? notice]) {
    final shown = _shown;
    if (shown == null || (notice != null && notice != shown)) return;
    _timer?.cancel();
    if (mounted) setState(() => _shown = null);
  }

  void _act(Notice notice) {
    _timer?.cancel();
    setState(() => _shown = null);
    notice.onAction?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = _shown;
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        widget.child,
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          child: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: still ? Duration.zero : Durations.medium1,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -0.3),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: notice == null
                  ? const SizedBox.shrink()
                  : _NoticeCard(
                      key: ObjectKey(notice),
                      notice: notice,
                      onAction: () => _act(notice),
                      onDismissed: () => hide(notice),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    super.key,
    required this.notice,
    required this.onAction,
    required this.onDismissed,
  });

  final Notice notice;
  final VoidCallback onAction, onDismissed;

  /// The settings button in the top corner, with its margin.
  static const _cornerButton = 48.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final snack = theme.snackBarTheme;
    final ink = snack.contentTextStyle?.color ?? scheme.onInverseSurface;
    final label = notice.actionLabel;
    // Sideways, over the column of controls on the right rather than over
    // the dial (26 December 2026): it covered the top of the circle.
    final sideways = DialLayout.isLandscape(context);
    return Align(
      alignment: sideways ? AlignmentDirectional.topEnd : Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: sideways
              ? math.max(
                  DialLayout.columnMinWidth,
                  MediaQuery.sizeOf(context).width / 2,
                )
              : 600,
        ),
        // The margin outside what a swipe or a touch catches: the settings
        // button stays reachable beside it.
        child: Padding(
          // Sideways, clear of the settings button in the corner.
          padding: EdgeInsetsDirectional.fromSTEB(
            16,
            8,
            sideways ? 16 + _cornerButton : 16,
            0,
          ),
          child: Dismissible(
            key: ObjectKey(notice),
            direction: DismissDirection.up,
            onDismissed: (_) => onDismissed(),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Material(
                key: const Key('notice'),
                color: snack.backgroundColor ?? scheme.inverseSurface,
                elevation: snack.elevation ?? 6,
                shape:
                    snack.shape ??
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: 16,
                    end: label == null ? 16 : 8,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Text(
                              notice.message,
                              style:
                                  snack.contentTextStyle ??
                                  theme.textTheme.bodyMedium?.copyWith(
                                    color: ink,
                                  ),
                            ),
                          ),
                        ),
                        if (label != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor:
                                  snack.actionTextColor ??
                                  scheme.inversePrimary,
                            ),
                            onPressed: onAction,
                            child: Text(label),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
