import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Where the system puts a top bar in this window, as the bar's top in points
/// (`UIView.edgeInsets(for: .bar(onEdge: .top))`, iOS 27.1). Null before the
/// first reading and below iOS 27.1, where the safe area top is used instead.
///
/// On the open iPhone Duo in portrait it is above the safe area, so the bar
/// shares the status island's row like the system's own bars. The island covers
/// the right of that row, and more of it with every Live Activity, so [right]
/// says how far in from the right edge the bar ends
/// (the same insets' right).
abstract final class SystemTopBar {
  static const EventChannel _channel = EventChannel(
    'adaptive_platform_ui/top_bar',
  );
  static final ValueNotifier<double?> _top = ValueNotifier(null);
  static final ValueNotifier<double?> _right = ValueNotifier(null);
  static StreamSubscription<Object?>? _sub;

  static ValueListenable<double?> get top {
    _listen();
    return _top;
  }

  static ValueListenable<double?> get right {
    _listen();
    return _right;
  }

  static void _listen() {
    _sub ??= _channel.receiveBroadcastStream().listen((value) {
      final (:top, :right) = parse(value);
      _top.value = top;
      _right.value = right;
    }, onError: (Object _) {});
  }

  /// Reads the plugin's `{top, right}`; anything else, such as "unsupported"
  /// below iOS 27.1, has neither.
  @visibleForTesting
  static ({double? top, double? right}) parse(Object? value) {
    if (value case {'top': final num top, 'right': final num right}) {
      return (top: top.toDouble(), right: right.toDouble());
    }
    return (top: null, right: null);
  }
}

/// The top bar position the host decided, for the pages below it.
class TopBarScope extends InheritedWidget {
  const TopBarScope({
    super.key,
    required this.top,
    this.right,
    required super.child,
  });

  /// Null where the bar sits at the safe area top.
  final double? top;

  /// How far in from the right edge the bar ends, clear of the status island
  /// on the open iPhone Duo in portrait. Null wherever [top] is.
  final double? right;

  static double? maybeTopOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TopBarScope>()?.top;

  static double? maybeRightOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TopBarScope>()?.right;

  @override
  bool updateShouldNotify(TopBarScope oldWidget) =>
      top != oldWidget.top || right != oldWidget.right;
}
