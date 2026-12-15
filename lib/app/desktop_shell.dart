import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class ShellDestination {
  const ShellDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.page,
    this.contentMaxWidth = 1120,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Widget page;

  /// Maximum width of the centered Windows content column. Pages keep their
  /// own 16 px horizontal padding, so the header and body share one edge.
  final double contentMaxWidth;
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
  Widget build(BuildContext context) {
    const headerHeight = 32.0;
    fluent.NavigationPane pane(fluent.PaneDisplayMode mode) {
      final expanded = mode == fluent.PaneDisplayMode.expanded;
      return fluent.NavigationPane(
        selected: widget.index,
        onChanged: _select,
        displayMode: mode,
        size: const fluent.NavigationPaneSize(
          openWidth: 184,
          headerHeight: headerHeight,
        ),
        header: expanded ? const SizedBox.shrink() : null,
        toggleButton: expanded
            ? null
            : const SizedBox(
                height: headerHeight,
                child: fluent.PaneToggleButton(),
              ),
        items: [
          for (var i = 0; i < widget.destinations.length - 1; i++) _item(i),
        ],
        footerItems: [_item(widget.destinations.length - 1)],
      );
    }

    // Each pane owns a key for its internal layout. Keep it across resizes.
    final minimal = pane(fluent.PaneDisplayMode.minimal);
    final compact = pane(fluent.PaneDisplayMode.compact);
    final expanded = pane(fluent.PaneDisplayMode.expanded);
    final contentMaxWidth = widget.destinations[widget.index].contentMaxWidth;
    Widget centeredColumn(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentMaxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
    final page = fluent.ScaffoldPage(
      padding: const EdgeInsets.only(top: 16),
      header: centeredColumn(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: fluent.PageHeader(
            title: Text(widget.destinations[widget.index].label),
          ),
        ),
      ),
      content: centeredColumn(widget.body),
    );
    return CallbackShortcuts(
      bindings: {
        for (final (position, key) in _keys.indexed)
          SingleActivator(key, control: true): () => _select(position),
      },
      child: Focus(
        autofocus: true,
        child: fluent.NavigationPaneTheme(
          data: fluent.NavigationPaneTheme.of(context).merge(
            const fluent.NavigationPaneThemeData(
              iconPadding: EdgeInsets.all(12),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => fluent.NavigationView(
              key: _navigation,
              pane: switch (constraints.maxWidth) {
                <= 640 => minimal,
                >= 1008 => expanded,
                _ => compact,
              },
              paneBodyBuilder: (_, _) => page,
            ),
          ),
        ),
      ),
    );
  }
}
