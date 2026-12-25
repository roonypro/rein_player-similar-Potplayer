import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/settings/controller/settings_controller.dart';
import 'package:rein_player/features/playback/controller/video_and_controls_controller.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/constants/rp_enums.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

class PlaybackSettingsModal extends StatefulWidget {
  const PlaybackSettingsModal({super.key});

  @override
  State<PlaybackSettingsModal> createState() => _PlaybackSettingsModalState();
}

class _PlaybackSettingsModalState extends State<PlaybackSettingsModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _skipIntroController;
  late final TextEditingController _skipOutroController;
  late PlaybackRepeatMode _repeatMode;
  late bool _hideMouseCursor;
  late bool _seamlessPlayback;

  @override
  void initState() {
    super.initState();
    final settings = SettingsController.to.settings;
    _skipIntroController =
        TextEditingController(text: settings.skipIntroSeconds.toString());
    _skipOutroController =
        TextEditingController(text: settings.skipOutroSeconds.toString());
    _repeatMode = settings.playbackRepeatMode;
    _hideMouseCursor = settings.hideMouseCursorDuringPlayback;
    _seamlessPlayback = settings.seamlessPlayback;
  }

  @override
  void dispose() {
    _skipIntroController.dispose();
    _skipOutroController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await SettingsController.to.updatePlaybackPreferences(
      repeatMode: _repeatMode,
      shufflePlayback: SettingsController.to.settings.shufflePlayback,
      skipIntroSeconds: int.parse(_skipIntroController.text.trim()),
      skipOutroSeconds: int.parse(_skipOutroController.text.trim()),
      hideMouseCursorDuringPlayback: _hideMouseCursor,
      seamlessPlayback: _seamlessPlayback,
    );
    if (Get.isRegistered<VideoAndControlController>()) {
      await VideoAndControlController.to.refreshSeamlessQueue();
    }
    RpSnackbar.success(message: LocaleKeys.playbackSettingsSaved.tr);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: RpColors.gray_900,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleKeys.playbackSettingsTitle.tr,
                  style: const TextStyle(
                    color: RpColors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<PlaybackRepeatMode>(
                  initialValue: _repeatMode,
                  decoration: InputDecoration(
                    labelText: LocaleKeys.playbackRepeatMode.tr,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: PlaybackRepeatMode.off,
                      child: Text(LocaleKeys.playbackRepeatOff.tr),
                    ),
                    DropdownMenuItem(
                      value: PlaybackRepeatMode.playlist,
                      child: Text(LocaleKeys.playbackRepeatPlaylist.tr),
                    ),
                    DropdownMenuItem(
                      value: PlaybackRepeatMode.currentItem,
                      child: Text(LocaleKeys.playbackRepeatCurrentItem.tr),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _repeatMode = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _skipIntroController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: RpColors.white),
                  decoration: InputDecoration(
                    labelText: LocaleKeys.playbackSkipIntroSeconds.tr,
                    suffixText: 's',
                  ),
                  validator: _validateSeconds,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _skipOutroController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: RpColors.white),
                  decoration: InputDecoration(
                    labelText: LocaleKeys.playbackSkipOutroSeconds.tr,
                    suffixText: 's',
                  ),
                  validator: _validateSeconds,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    LocaleKeys.playbackHideMouseCursor.tr,
                    style: const TextStyle(color: RpColors.white),
                  ),
                  value: _hideMouseCursor,
                  onChanged: (value) =>
                      setState(() => _hideMouseCursor = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    LocaleKeys.playbackSeamless.tr,
                    style: const TextStyle(color: RpColors.white),
                  ),
                  subtitle: Text(
                    LocaleKeys.playbackSeamlessHelp.tr,
                    style: const TextStyle(color: RpColors.white_300),
                  ),
                  value: _seamlessPlayback,
                  onChanged: (value) =>
                      setState(() => _seamlessPlayback = value),
                ),
                Text(
                  LocaleKeys.playbackSkipHelp.tr,
                  style: const TextStyle(color: RpColors.white_300),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: Get.back,
                      child: Text(
                        LocaleKeys.cancel.tr,
                        style: const TextStyle(color: RpColors.white_300),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _save,
                      child: Text(LocaleKeys.save.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _validateSeconds(String? value) {
    final seconds = int.tryParse(value?.trim() ?? '');
    if (seconds == null || seconds < 0 || seconds > 3600) {
      return LocaleKeys.playbackSecondsValidation.tr;
    }
    return null;
  }
}
