import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../dialogs/profile_dialogs.dart';
import '../services/daily_reminders.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'shared.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.actions});

  final AppActions actions;

  Future<void> _toggleDailyReminders(bool value) async {
    if (value && !await DailyReminders.requestPermission()) {
      actions.message(
        'Activa las notificaciones de Mi Garaje en los ajustes del teléfono para recibir los recordatorios.',
        isError: true,
      );
    }
    await actions.run(
      () => actions.controller.setDailyReminders(value),
      success: value
          ? 'Recordatorios diarios activados'
          : 'Recordatorios diarios desactivados',
    );
  }

  Future<void> _pickTime(BuildContext context, {required bool morning}) async {
    final data = actions.controller.data;
    final current = morning ? data.morningReminder : data.eveningReminder;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: morning
          ? 'Recordatorio de la mañana'
          : 'Recordatorio de la tarde',
    );
    if (picked == null) return;
    await actions.run(
      () => actions.controller.setReminderTime(
        morning: morning,
        minutes: picked.hour * 60 + picked.minute,
      ),
      success:
          'Te recordaremos a las ${reminderTimeLabel(picked.hour * 60 + picked.minute)}',
    );
  }

  Widget _switch(bool value, ValueChanged<bool> onChanged) => CupertinoSwitch(
    value: value,
    onChanged: onChanged,
    activeTrackColor: AppColors.accent,
    inactiveTrackColor: AppColors.ink.withValues(alpha: .14),
  );

  Widget _value(String text) => Text(
    text,
    style: TextStyle(
      color: AppColors.muted,
      fontSize: 15,
      fontFeatures: tabular,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = actions.controller;
    final data = c.data;
    final details = [
      if (data.nickname.isNotEmpty) '@${data.nickname}',
      if (data.city.isNotEmpty) data.city,
    ];
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        const PageHeader('Perfil', 'Cuenta y ajustes'),
        const SizedBox(height: 24),
        Glass(
          radius: 34,
          shadow: true,
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accent.withValues(alpha: .45),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  AvatarCircle(
                    path: data.avatarPath,
                    name: data.owner,
                    size: 92,
                    fontSize: 28,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                data.owner.isEmpty ? 'Motociclista' : data.owner,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  letterSpacing: -.6,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                details.isEmpty ? 'Configura tu ciudad' : details.join('  ·  '),
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: actions.editProfile,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Editar perfil'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const SectionTitle('Apariencia'),
        const SizedBox(height: 12),
        _AppearancePicker(
          value: data.themeMode,
          onChanged: (mode) => actions.run(() => c.setThemeMode(mode)),
        ),
        const SizedBox(height: 28),
        const SectionTitle('Preferencias'),
        const SizedBox(height: 12),
        GroupedList(
          children: [
            GlassRow(
              leading: IconBadge(
                Icons.notifications_active_outlined,
                color: AppColors.orange,
              ),
              title: 'Avisos de vencimiento',
              subtitle: 'SOAT, tecnomecánica y servicios en Inicio',
              trailing: _switch(
                data.reminders,
                (v) => actions.run(() => c.setReminders(v)),
              ),
            ),
            GlassRow(
              key: const ValueKey('daily-reminders'),
              leading: IconBadge(Icons.alarm_rounded, color: AppColors.accent),
              title: 'Recordatorio diario',
              subtitle: 'Mañana y tarde, para anotar lo que hiciste',
              trailing: _switch(data.dailyReminders, _toggleDailyReminders),
            ),
            if (data.dailyReminders) ...[
              GlassRow(
                key: const ValueKey('morning-reminder'),
                leading: const IconBadge(
                  Icons.wb_sunny_outlined,
                  color: Color(0xFFFFD166),
                ),
                title: 'Mañana',
                trailing: _value(reminderTimeLabel(data.morningReminder)),
                chevron: true,
                onTap: () => _pickTime(context, morning: true),
              ),
              GlassRow(
                key: const ValueKey('evening-reminder'),
                leading: const IconBadge(
                  Icons.nights_stay_outlined,
                  color: Color(0xFF8B5CF6),
                ),
                title: 'Tarde',
                trailing: _value(reminderTimeLabel(data.eveningReminder)),
                chevron: true,
                onTap: () => _pickTime(context, morning: false),
              ),
            ],
            GlassRow(
              leading: IconBadge(
                Icons.water_drop_outlined,
                color: AppColors.cyan,
              ),
              title: 'Precio del galón',
              trailing: _value(money(data.pricePerGallon)),
              chevron: true,
              onTap: actions.editPrice,
            ),
          ],
        ),
        const SizedBox(height: 28),
        const SectionTitle('Datos'),
        const SizedBox(height: 12),
        GroupedList(
          children: [
            GlassRow(
              leading: IconBadge(
                Icons.ios_share_rounded,
                color: AppColors.green,
              ),
              title: 'Exportar respaldo',
              subtitle: 'Datos y fotos en un archivo',
              chevron: true,
              onTap: actions.exportBackup,
            ),
            GlassRow(
              leading: IconBadge(
                Icons.settings_backup_restore_rounded,
                color: AppColors.accent,
              ),
              title: 'Restaurar respaldo',
              subtitle: 'Reemplaza los datos actuales',
              chevron: true,
              onTap: actions.importBackup,
            ),
            GlassRow(
              leading: IconBadge(
                Icons.bug_report_outlined,
                color: AppColors.muted,
              ),
              title: 'Registro de errores',
              chevron: true,
              onTap: actions.showErrorLog,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: AppColors.faint,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tus datos se guardan solo en este dispositivo. Exporta un respaldo antes de cambiar de teléfono o reinstalar.',
                  style: TextStyle(
                    color: AppColors.faint,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Selector de tema: tres tarjetas con una mini vista previa.
class _AppearancePicker extends StatelessWidget {
  const _AppearancePicker({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (mode, label, icon) in const [
        ('system', 'Automático', Icons.brightness_auto_rounded),
        ('light', 'Claro', Icons.light_mode_rounded),
        ('dark', 'Oscuro', Icons.dark_mode_rounded),
      ]) ...[
        if (mode != 'system') const SizedBox(width: 10),
        Expanded(
          child: Panel(
            key: ValueKey('theme-$mode'),
            onTap: () => onChanged(mode),
            radius: 22,
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
            rimColor: mode == value ? AppColors.accent : null,
            glow: mode == value ? AppColors.accent : null,
            child: Column(
              children: [
                _ThemePreview(mode),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 14,
                      color: mode == value ? AppColors.accent : AppColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: mode == value
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: mode == value
                              ? AppColors.text
                              : AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview(this.mode);

  final String mode;

  Widget _half(bool dark) => Expanded(
    child: ColoredBox(
      color: dark ? Colors.black : const Color(0xFFF2F3F7),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 14,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: dark ? const Color(0xFF1C1D22) : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 5,
              width: 22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: const Color(0xFF4D7CFF),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      children: [
        if (mode != 'dark') _half(false),
        if (mode != 'light') _half(true),
      ],
    ),
  );
}
