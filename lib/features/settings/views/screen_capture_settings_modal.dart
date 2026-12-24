import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/settings/controller/settings_controller.dart';
import 'package:rein_player/features/tools/controller/tools_controller.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

class ScreenCaptureSettingsModal extends StatefulWidget {
  const ScreenCaptureSettingsModal({super.key});

  @override
  State<ScreenCaptureSettingsModal> createState() =>
      _ScreenCaptureSettingsModalState();
}

class _ScreenCaptureSettingsModalState
    extends State<ScreenCaptureSettingsModal> {
  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _area1Controllers;
  late final List<TextEditingController> _area2Controllers;
  late final TextEditingController _outputDirectoryController;
  late bool _pipEnabled;
  late int _pipPrimaryArea;
  late int _pipSizePercent;
  late int _pipHorizontalPosition;
  late int _pipVerticalPosition;

  @override
  void initState() {
    super.initState();
    final settings = SettingsController.to.settings;
    _area1Controllers = [
      TextEditingController(text: settings.captureArea1X.toString()),
      TextEditingController(text: settings.captureArea1Y.toString()),
      TextEditingController(text: settings.captureArea1Width.toString()),
      TextEditingController(text: settings.captureArea1Height.toString()),
    ];
    _area2Controllers = [
      TextEditingController(text: settings.captureArea2X.toString()),
      TextEditingController(text: settings.captureArea2Y.toString()),
      TextEditingController(text: settings.captureArea2Width.toString()),
      TextEditingController(text: settings.captureArea2Height.toString()),
    ];
    _outputDirectoryController =
        TextEditingController(text: settings.captureOutputDirectory);
    _pipEnabled = settings.capturePipEnabled;
    _pipPrimaryArea = settings.capturePipPrimaryArea == 2 ? 2 : 1;
    _pipSizePercent = settings.capturePipSizePercent.clamp(10, 90).toInt();
    _pipHorizontalPosition =
        settings.capturePipHorizontalPosition.clamp(0, 100).toInt();
    _pipVerticalPosition =
        settings.capturePipVerticalPosition.clamp(0, 100).toInt();
  }

  @override
  void dispose() {
    for (final controller in [..._area1Controllers, ..._area2Controllers]) {
      controller.dispose();
    }
    _outputDirectoryController.dispose();
    super.dispose();
  }

  Future<void> _pickOutputDirectory() async {
    final directory = await FilePicker.platform.getDirectoryPath();
    if (directory != null) _outputDirectoryController.text = directory;
  }

  Future<void> _save() async {
    if (!await _persistSettings()) return;
    RpSnackbar.success(message: LocaleKeys.captureSettingsSaved.tr);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _selectArea(int areaNumber) async {
    if (!await _persistSettings()) return;
    await ToolsController.to.selectCaptureArea(
      areaNumber,
      closeSettingsModal: true,
    );
  }

  Future<bool> _persistSettings() async {
    if (!_formKey.currentState!.validate()) return false;
    final area1 = _area1Controllers
        .map((controller) => int.parse(controller.text.trim()))
        .toList();
    final area2 = _area2Controllers
        .map((controller) => int.parse(controller.text.trim()))
        .toList();
    if ((area1[2] == 0) != (area1[3] == 0) ||
        (area2[2] == 0) != (area2[3] == 0)) {
      RpSnackbar.error(
        message: LocaleKeys.captureAreaDisableValidation.tr,
      );
      return false;
    }

    await SettingsController.to.updateCaptureSettings(
      area1X: area1[0],
      area1Y: area1[1],
      area1Width: area1[2],
      area1Height: area1[3],
      area2X: area2[0],
      area2Y: area2[1],
      area2Width: area2[2],
      area2Height: area2[3],
      outputDirectory: _outputDirectoryController.text.trim(),
      pipEnabled: _pipEnabled,
      pipPrimaryArea: _pipPrimaryArea,
      pipSizePercent: _pipSizePercent,
      pipHorizontalPosition: _pipHorizontalPosition,
      pipVerticalPosition: _pipVerticalPosition,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: RpColors.gray_900,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        LocaleKeys.menuScreenCaptureSettings.tr,
                        style: const TextStyle(
                          color: RpColors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: Get.back,
                      icon: const Icon(Icons.close, color: RpColors.white),
                    ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _areaFields(
                          LocaleKeys.menuCaptureArea1.tr,
                          _area1Controllers,
                          1,
                        ),
                        const SizedBox(height: 14),
                        _areaFields(
                          LocaleKeys.menuCaptureArea2.tr,
                          _area2Controllers,
                          2,
                        ),
                        const SizedBox(height: 14),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            LocaleKeys.captureUsePip.tr,
                            style: const TextStyle(color: RpColors.white),
                          ),
                          value: _pipEnabled,
                          onChanged: (value) =>
                              setState(() => _pipEnabled = value),
                        ),
                        if (_pipEnabled) ...[
                          DropdownButtonFormField<int>(
                            initialValue: _pipPrimaryArea,
                            decoration: InputDecoration(
                              labelText: LocaleKeys.capturePipPrimaryScreen.tr,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: 1,
                                child: Text(LocaleKeys.menuCaptureArea1.tr),
                              ),
                              DropdownMenuItem(
                                value: 2,
                                child: Text(LocaleKeys.menuCaptureArea2.tr),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _pipPrimaryArea = value);
                              }
                            },
                          ),
                          _percentageSlider(
                            label: LocaleKeys.capturePipWindowSize.tr,
                            value: _pipSizePercent,
                            onChanged: (value) =>
                                setState(() => _pipSizePercent = value),
                            min: 10,
                            max: 90,
                          ),
                          _percentageSlider(
                            label: LocaleKeys.capturePipHorizontalPosition.tr,
                            value: _pipHorizontalPosition,
                            onChanged: (value) =>
                                setState(() => _pipHorizontalPosition = value),
                          ),
                          _percentageSlider(
                            label: LocaleKeys.capturePipVerticalPosition.tr,
                            value: _pipVerticalPosition,
                            onChanged: (value) =>
                                setState(() => _pipVerticalPosition = value),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          LocaleKeys.captureOutputFolder.tr,
                          style: const TextStyle(color: RpColors.white_300),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _outputDirectoryController,
                                style: const TextStyle(color: RpColors.white),
                                decoration: InputDecoration(
                                  hintText:
                                      LocaleKeys.captureOutputFolderHint.tr,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: LocaleKeys.captureChooseOutputFolder.tr,
                              onPressed: _pickOutputDirectory,
                              icon: const Icon(
                                Icons.folder_open,
                                color: RpColors.accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          LocaleKeys.captureAreaCoordinatesHelp.tr,
                          style: const TextStyle(color: RpColors.white_300),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                      child: Text(LocaleKeys.captureSettingsSave.tr),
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

  Widget _areaFields(
    String title,
    List<TextEditingController> controllers,
    int areaNumber,
  ) {
    const labels = ['X', 'Y', 'Width', 'Height'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: RpColors.white)),
        const SizedBox(height: 6),
        Row(
          children: List.generate(controllers.length, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == 3 ? 0 : 8),
                child: TextFormField(
                  controller: controllers[index],
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: RpColors.white),
                  decoration: InputDecoration(labelText: labels[index]),
                  validator: (value) {
                    final number = int.tryParse(value?.trim() ?? '');
                    if (number == null || number < 0) {
                      return LocaleKeys.captureAreaNumberValidation.tr;
                    }
                    return null;
                  },
                ),
              ),
            );
          }),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => _selectArea(areaNumber),
            icon: const Icon(Icons.crop),
            label: Text(LocaleKeys.captureSelectOnScreen.tr),
          ),
        ),
      ],
    );
  }

  Widget _percentageSlider({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
    int min = 0,
    int max = 100,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            '$label: $value%',
            style: const TextStyle(color: RpColors.white_300),
          ),
        ),
        Expanded(
          flex: 5,
          child: Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            label: '$value%',
            onChanged: (next) => onChanged(next.round()),
          ),
        ),
      ],
    );
  }
}
