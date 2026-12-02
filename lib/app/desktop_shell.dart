import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class ShellDestination {
  const ShellDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.page,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Widget page;
}

class DesktopShell extends StatefulWidget {
  const DesktopShell({
    super.key,
    required this.index,
    required this.onSelected,
    required this.destinations,
    required this.body,
  });

  final int index;
  final ValueChanged<int> onSelected;
  final List<ShellDestination> destinations;
  final Widget body;

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  final _navigation = GlobalKey<fluent.NavigationViewState>();

  void _select(int index) {
    _navigation.currentState?.closePane();
    widget.onSelected(index);
  }

  static const _keys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
  ];

  static const _icons = [
    fluent.WindowsIcons.microphone,
    fluent.WindowsIcons.list,
    fluent.WindowsIcons.history,
    fluent.WindowsIcons.library,
    fluent.WindowsIcons.settings,
  ];

  fluent.PaneItem _item(int position) => fluent.PaneItem(
    key: ValueKey(position),
    icon: Icon(_icons[position]),
    title: Text(widget.destinations[position].label),
    body: const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      for (final (position, key) in _keys.indexed)
        SingleActivator(key, control: true): () => _select(position),
    },
    child: Focus(
      autofocus: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final mode = switch (width) {
            <= 640 => fluent.PaneDisplayMode.minimal,
            >= 1008 => fluent.PaneDisplayMode.expanded,
            _ => fluent.PaneDisplayMode.compact,
          };
          return fluent.NavigationView(
            key: _navigation,
            pane: fluent.NavigationPane(
              selected: widget.index,
              onChanged: _select,
              displayMode: mode,
              size: const fluent.NavigationPaneSize(openWidth: 224),
              toggleButton: mode == fluent.PaneDisplayMode.expanded
                  ? null
                  : const fluent.PaneToggleButton(),
              items: [
                for (var i = 0; i < widget.destinations.length - 1; i++)
                  _item(i),
              ],
              footerItems: [_item(widget.destinations.length - 1)],
            ),
            paneBodyBuilder: (_, _) => fluent.ScaffoldPage(
              padding: const EdgeInsets.only(top: 16),
              header: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: fluent.PageHeader(
                  title: Text(widget.destinations[widget.index].label),
                ),
              ),
              content: widget.body,
            ),
          );
        },
      ),
    ),
  );
}
