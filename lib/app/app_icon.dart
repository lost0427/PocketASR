import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size, this.color});

  final IconData? icon;
  final double? size;
  final Color? color;

  static final _windowsIcons = <IconData, IconData>{
    Icons.add: fluent.WindowsIcons.add,
    Icons.add_link: fluent.WindowsIcons.link,
    Icons.archive_outlined: fluent.WindowsIcons.package,
    Icons.arrow_downward: fluent.WindowsIcons.down,
    Icons.arrow_upward: fluent.WindowsIcons.up,
    Icons.article_outlined: fluent.WindowsIcons.document,
    Icons.audio_file_outlined: fluent.WindowsIcons.music_note,
    Icons.auto_fix_high_outlined: fluent.WindowsIcons.edit,
    Icons.cancel: fluent.WindowsIcons.cancel,
    Icons.cancel_outlined: fluent.WindowsIcons.cancel,
    Icons.check: fluent.WindowsIcons.check_mark,
    Icons.check_circle: fluent.WindowsIcons.completed,
    Icons.check_circle_outline: fluent.WindowsIcons.completed,
    Icons.clear: fluent.WindowsIcons.clear,
    Icons.close: fluent.WindowsIcons.chrome_close,
    Icons.compare_arrows: fluent.WindowsIcons.switch_apps,
    Icons.computer: fluent.WindowsIcons.pc1,
    Icons.computer_outlined: fluent.WindowsIcons.pc1,
    Icons.copy_all_outlined: fluent.WindowsIcons.copy,
    Icons.data_object: fluent.WindowsIcons.code,
    Icons.delete_forever_outlined: fluent.WindowsIcons.delete,
    Icons.delete_outline: fluent.WindowsIcons.delete,
    Icons.deselect: fluent.WindowsIcons.clear_selection,
    Icons.developer_board_outlined: fluent.WindowsIcons.processing,
    Icons.download_for_offline_outlined: fluent.WindowsIcons.download,
    Icons.download_outlined: fluent.WindowsIcons.download,
    Icons.error: fluent.WindowsIcons.error,
    Icons.error_outline: fluent.WindowsIcons.error,
    Icons.folder_open_outlined: fluent.WindowsIcons.open_folder_horizontal,
    Icons.graphic_eq: fluent.WindowsIcons.equalizer,
    Icons.hourglass_bottom: fluent.WindowsIcons.stopwatch,
    Icons.hub_outlined: fluent.WindowsIcons.share,
    Icons.info_outline: fluent.WindowsIcons.info,
    Icons.chevron_right: fluent.WindowsIcons.chevron_right,
    Icons.layers_outlined: fluent.WindowsIcons.library,
    Icons.link_off: fluent.WindowsIcons.disconnect_display,
    Icons.memory: fluent.WindowsIcons.processing,
    Icons.memory_outlined: fluent.WindowsIcons.processing,
    Icons.mic: fluent.WindowsIcons.microphone,
    Icons.mic_none: fluent.WindowsIcons.microphone,
    Icons.model_training_outlined: fluent.WindowsIcons.library,
    Icons.phone_android: fluent.WindowsIcons.cell_phone,
    Icons.play_arrow: fluent.WindowsIcons.play,
    Icons.play_arrow_rounded: fluent.WindowsIcons.play,
    Icons.qr_code_2: fluent.WindowsIcons.q_r_code,
    Icons.refresh: fluent.WindowsIcons.refresh,
    Icons.restart_alt: fluent.WindowsIcons.refresh,
    Icons.restore_from_trash_outlined: fluent.WindowsIcons.undo,
    Icons.save_outlined: fluent.WindowsIcons.save,
    Icons.schedule: fluent.WindowsIcons.history,
    Icons.search: fluent.WindowsIcons.search,
    Icons.select_all: fluent.WindowsIcons.select_all,
    Icons.speed_outlined: fluent.WindowsIcons.speed_medium,
    Icons.speed_rounded: fluent.WindowsIcons.speed_medium,
    Icons.stop: fluent.WindowsIcons.stop,
    Icons.storage_outlined: fluent.WindowsIcons.hard_drive,
    Icons.sync: fluent.WindowsIcons.sync,
    Icons.system_update_alt_outlined: fluent.WindowsIcons.refresh,
    Icons.table_chart_outlined: fluent.WindowsIcons.grid_view,
    Icons.unarchive_outlined: fluent.WindowsIcons.folder_open,
    Icons.upload: fluent.WindowsIcons.upload,
    Icons.visibility_outlined: fluent.WindowsIcons.view,
    Icons.warning_amber_rounded: fluent.WindowsIcons.warning,
  };

  @override
  Widget build(BuildContext context) {
    final source = icon;
    final glyph = fluent.FluentTheme.maybeOf(context) == null || source == null
        ? source
        : _windowsIcons[source] ?? source;
    return Icon(glyph, size: size, color: color);
  }
}
