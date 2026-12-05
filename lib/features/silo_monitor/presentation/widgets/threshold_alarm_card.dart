import 'package:material_ui/material_ui.dart';

import '../../../../core/services/alarm_preferences_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';

/// Liquid Glass card on Page 2 allowing the user to select a target silo tank,
/// enable/disable threshold push alerts, and configure independent Max Temperature
/// (`°C`) and Max Humidity (`%`) limits via `- / +` steppers or tap-to-edit input.
class ThresholdAlarmCard extends StatelessWidget {
  const ThresholdAlarmCard({
    super.key,
    required this.selectedTargetSiloId,
    required this.isAlarmArmed,
    required this.isAlertSent,
    required this.maxTemperatureLimit,
    required this.maxHumidityLimit,
    required this.onTargetSiloChanged,
    required this.onToggleArmed,
    required this.onTemperatureLimitChanged,
    required this.onHumidityLimitChanged,
  });

  final String selectedTargetSiloId;
  final bool isAlarmArmed;
  final bool isAlertSent;
  final double maxTemperatureLimit;
  final double maxHumidityLimit;
  final ValueChanged<String> onTargetSiloChanged;
  final ValueChanged<bool> onToggleArmed;
  final ValueChanged<double> onTemperatureLimitChanged;
  final ValueChanged<double> onHumidityLimitChanged;

  Future<void> _showEditLimitDialog(
    BuildContext context, {
    required String title,
    required String unit,
    required double currentValue,
    required double min,
    required double max,
    required int decimals,
    required ValueChanged<double> onSubmitted,
  }) async {
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => _EditLimitDialog(
        title: title,
        unit: unit,
        currentValue: currentValue,
        min: min,
        max: max,
        decimals: decimals,
      ),
    );

    if (result != null) {
      onSubmitted(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String statusText;
    final Color statusColor;
    if (!isAlarmArmed) {
      statusText = 'Alerts Off';
      statusColor = AppColors.textMuted;
    } else if (isAlertSent) {
      statusText = 'Alert Sent (Threshold Exceeded)';
      statusColor = AppColors.crimsonCritical;
    } else {
      statusText = 'Monitoring Active';
      statusColor = AppColors.emeraldGlow;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LiquidGlassCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
        borderRadius: 22,
        accentTint: isAlertSent && isAlarmArmed
            ? AppColors.crimsonCritical
            : (isAlarmArmed ? AppColors.grainAmber : null),
        borderColor: Colors.white.withValues(alpha: 0.15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  isAlarmArmed
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  size: 18,
                  color: isAlertSent && isAlarmArmed
                      ? AppColors.crimsonCritical
                      : (isAlarmArmed
                          ? AppColors.grainAmberLight
                          : AppColors.textSecondary),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Threshold Alerts',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Switch.adaptive(
                  key: const ValueKey<String>('threshold-alarm-switch'),
                  value: isAlarmArmed,
                  activeThumbColor: AppColors.emeraldGlow,
                  activeTrackColor: AppColors.emeraldSafe.withValues(alpha: 0.45),
                  onChanged: onToggleArmed,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 3.5,
              ),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.38),
                ),
              ),
              child: Text(
                statusText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _TargetSiloSelector(
              selectedTargetId: selectedTargetSiloId,
              onChanged: onTargetSiloChanged,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _LimitStepperTile(
                    key: const ValueKey<String>('temp-limit-stepper'),
                    label: 'Max Temp',
                    valueText: '${maxTemperatureLimit.toStringAsFixed(1)} °C',
                    accentColor: AppColors.grainAmber,
                    onDecrement: () => onTemperatureLimitChanged(
                      (maxTemperatureLimit - 0.5).clamp(
                        AlarmPreferencesService.minTempLimit,
                        AlarmPreferencesService.maxTempLimit,
                      ),
                    ),
                    onIncrement: () => onTemperatureLimitChanged(
                      (maxTemperatureLimit + 0.5).clamp(
                        AlarmPreferencesService.minTempLimit,
                        AlarmPreferencesService.maxTempLimit,
                      ),
                    ),
                    onTapValue: () => _showEditLimitDialog(
                      context,
                      title: 'Max Temperature Limit',
                      unit: '°C',
                      currentValue: maxTemperatureLimit,
                      min: AlarmPreferencesService.minTempLimit,
                      max: AlarmPreferencesService.maxTempLimit,
                      decimals: 1,
                      onSubmitted: onTemperatureLimitChanged,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _LimitStepperTile(
                    key: const ValueKey<String>('humidity-limit-stepper'),
                    label: 'Max Humidity',
                    valueText: '${maxHumidityLimit.toStringAsFixed(0)} %',
                    accentColor: AppColors.emeraldGlow,
                    onDecrement: () => onHumidityLimitChanged(
                      (maxHumidityLimit - 1.0).clamp(
                        AlarmPreferencesService.minHumidityLimit,
                        AlarmPreferencesService.maxHumidityLimit,
                      ),
                    ),
                    onIncrement: () => onHumidityLimitChanged(
                      (maxHumidityLimit + 1.0).clamp(
                        AlarmPreferencesService.minHumidityLimit,
                        AlarmPreferencesService.maxHumidityLimit,
                      ),
                    ),
                    onTapValue: () => _showEditLimitDialog(
                      context,
                      title: 'Max Humidity Limit',
                      unit: '%',
                      currentValue: maxHumidityLimit,
                      min: AlarmPreferencesService.minHumidityLimit,
                      max: AlarmPreferencesService.maxHumidityLimit,
                      decimals: 0,
                      onSubmitted: onHumidityLimitChanged,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetSiloSelector extends StatelessWidget {
  const _TargetSiloSelector({
    required this.selectedTargetId,
    required this.onChanged,
  });

  final String selectedTargetId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: AlarmPreferencesService.targetIds.map((targetId) {
          final isSelected = targetId == selectedTargetId;
          return Expanded(
            child: GestureDetector(
              key: ValueKey<String>('alarm-target-$targetId'),
              onTap: () => onChanged(targetId),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.emeraldSafe.withValues(alpha: 0.24)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.emeraldGlow.withValues(alpha: 0.55)
                        : Colors.transparent,
                  ),
                ),
                child: Text(
                  AlarmPreferencesService.targetDisplayName(targetId),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? AppColors.emeraldGlow
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

class _LimitStepperTile extends StatelessWidget {
  const _LimitStepperTile({
    super.key,
    required this.label,
    required this.valueText,
    required this.accentColor,
    required this.onDecrement,
    required this.onIncrement,
    required this.onTapValue,
  });

  final String label;
  final String valueText;
  final Color accentColor;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onTapValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StepperButton(
                icon: Icons.remove_rounded,
                onTap: onDecrement,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: onTapValue,
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                onTap: onIncrement,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            icon,
            size: 16,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Stateful dialog that owns and safely disposes its [TextEditingController]
/// after the route transition finishes.
class _EditLimitDialog extends StatefulWidget {
  const _EditLimitDialog({
    required this.title,
    required this.unit,
    required this.currentValue,
    required this.min,
    required this.max,
    required this.decimals,
  });

  final String title;
  final String unit;
  final double currentValue;
  final double min;
  final double max;
  final int decimals;

  @override
  State<_EditLimitDialog> createState() => _EditLimitDialogState();
}

class _EditLimitDialogState extends State<_EditLimitDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentValue.toStringAsFixed(widget.decimals),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.darkSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
      ),
      title: Text(
        'Set ${widget.title}',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          suffixText: widget.unit,
          suffixStyle: const TextStyle(
            fontFamily: 'monospace',
            color: AppColors.textSecondary,
          ),
          helperText:
              'Valid range: ${widget.min.toStringAsFixed(widget.decimals)} - ${widget.max.toStringAsFixed(widget.decimals)} ${widget.unit}',
          helperStyle: const TextStyle(color: AppColors.textSecondary),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.grainAmber),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            final parsed = double.tryParse(_controller.text.trim());
            if (parsed != null) {
              Navigator.of(context).pop(parsed.clamp(widget.min, widget.max));
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.grainAmber,
            foregroundColor: Colors.black,
          ),
          child: const Text(
            'Save',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
