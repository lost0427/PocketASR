import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'appearance.dart';
import 'theme.dart';

class WindowsTheme extends StatefulWidget {
  const WindowsTheme({
    super.key,
    required this.backdrop,
    required this.brightness,
    required this.accent,
    required this.child,
  });

  final WindowsBackdrop backdrop;
  final Brightness brightness;
  final Color accent;
  final Widget child;

  @override
  State<WindowsTheme> createState() => _WindowsThemeState();
}

class _WindowsThemeState extends State<WindowsTheme> {
  static const _channel = MethodChannel('pocket_asr/appearance');
  int _request = 0;
  bool _backdropApplied = false;

  @override
  void initState() {
    super.initState();
    _updateAppearance();
  }

  @override
  void didUpdateWidget(WindowsTheme oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.backdrop != oldWidget.backdrop ||
        widget.brightness != oldWidget.brightness) {
      _updateAppearance();
    }
  }

  Future<void> _updateAppearance() async {
    final request = ++_request;
    var applied = false;
    try {
      applied =
          await _channel.invokeMethod<bool>('setWindowAppearance', [
            widget.backdrop.name,
            widget.brightness == Brightness.dark,
          ]) ??
          false;
    } on MissingPluginException {
      // Widget tests and embedders without a Windows runner use solid surfaces.
    } on PlatformException {
      // Keep opaque surfaces if the native operation fails.
    }
    if (mounted && request == _request && applied != _backdropApplied) {
      setState(() => _backdropApplied = applied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = fluent.FluentThemeData(
      brightness: widget.brightness,
      fontFamily: windowsFontFamily,
      accentColor: fluent.ColorExtension(widget.accent).toAccentColor(),
      typography: const fluent.Typography.raw(
        title: TextStyle(fontSize: 22, height: 1.4),
        caption: TextStyle(fontWeight: FontWeight.w400),
      ),
      navigationPaneTheme: _backdropApplied
          ? const fluent.NavigationPaneThemeData(
              backgroundColor: Color(0x00000000),
            )
          : null,
    );
    return ScrollConfiguration(
      behavior: const fluent.FluentScrollBehavior(),
      child: fluent.FluentTheme(
        data: theme,
        child: AppViewTheme(
          data: buildWindowsViewTheme(theme),
          child: widget.child,
        ),
      ),
    );
  }
}
