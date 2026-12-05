import 'package:flutter_riverpod/flutter_riverpod.dart';

const double floatingNavDockHeight = 60.0;
const double floatingNavDockBottomMargin = 12.0;
const double floatingNavDockClearance = 84.0;

class TabRetapEvent {
  final int tabIndex;
  final int tick;

  const TabRetapEvent({
    required this.tabIndex,
    required this.tick,
  });
}

class TabRetapNotifier extends Notifier<TabRetapEvent> {
  @override
  TabRetapEvent build() => const TabRetapEvent(tabIndex: -1, tick: 0);

  void trigger(int tabIndex) {
    state = TabRetapEvent(tabIndex: tabIndex, tick: state.tick + 1);
  }
}

final tabRetapProvider =
    NotifierProvider<TabRetapNotifier, TabRetapEvent>(TabRetapNotifier.new);
