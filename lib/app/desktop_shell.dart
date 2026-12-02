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

class DesktopShell extends StatelessWidget {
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
    title: Text(destinations[position].label),
    body: const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      for (final (position, key) in _keys.indexed)
        SingleActivator(key, control: true): () => onSelected(position),
    },
    child: Focus(
      autofocus: true,
      child: fluent.NavigationView(
        pane: fluent.NavigationPane(
          selected: index,
          onChanged: onSelected,
          displayMode: fluent.PaneDisplayMode.auto,
          header: const Text('PocketASR'),
          items: [for (var i = 0; i < destinations.length - 1; i++) _item(i)],
          footerItems: [_item(destinations.length - 1)],
        ),
        paneBodyBuilder: (_, _) => fluent.ScaffoldPage(
          padding: EdgeInsets.zero,
          header: fluent.PageHeader(title: Text(destinations[index].label)),
          content: body,
        ),
      ),
    ),
  );
}
