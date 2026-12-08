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
    inactiveTrackColor: Colors.white.withValues(alpha: .14),
  );

  Widget _value(String text) => Text(
    text,
    style: const TextStyle(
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
                style: const TextStyle(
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
                style: const TextStyle(color: AppColors.muted, fontSize: 14),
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
        const SectionTitle('Preferencias'),
        const SizedBox(height: 12),
        GroupedList(
          children: [
            GlassRow(
              leading: const IconBadge(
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
              leading: const IconBadge(
                Icons.alarm_rounded,
                color: AppColors.accent,
              ),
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
              leading: const IconBadge(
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
              leading: const IconBadge(
                Icons.ios_share_rounded,
                color: AppColors.green,
              ),
              title: 'Exportar respaldo',
              subtitle: 'Datos y fotos en un archivo',
              chevron: true,
              onTap: actions.exportBackup,
            ),
            GlassRow(
              leading: const IconBadge(
                Icons.settings_backup_restore_rounded,
                color: AppColors.accent,
              ),
              title: 'Restaurar respaldo',
              subtitle: 'Reemplaza los datos actuales',
              chevron: true,
              onTap: actions.importBackup,
            ),
            GlassRow(
              leading: const IconBadge(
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
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.faint),
              SizedBox(width: 8),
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
