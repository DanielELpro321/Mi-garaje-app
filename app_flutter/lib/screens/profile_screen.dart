import 'package:flutter/material.dart';

import '../dialogs/profile_dialogs.dart';
import '../theme/app_colors.dart';
import '../ui/app_actions.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'shared.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.actions});

  final AppActions actions;

  @override
  Widget build(BuildContext context) {
    final c = actions.controller;
    final data = c.data;
    const divider = Divider(
      height: 1,
      indent: 16,
      endIndent: 16,
      color: AppColors.line,
    );
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: screenPadding(),
      children: [
        const PageHeader('Perfil', 'Tu cuenta y preferencias'),
        const SizedBox(height: 18),
        Panel(
          child: Row(
            children: [
              AvatarCircle(path: data.avatarPath, name: data.owner),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.owner.isEmpty ? 'Motociclista' : data.owner,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    if (data.nickname.isNotEmpty)
                      Text(
                        '@${data.nickname}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    Text(
                      data.city.isEmpty ? 'Configura tu ciudad' : data.city,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: actions.editProfile,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('Preferencias'),
        const SizedBox(height: 8),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile(
                value: data.reminders,
                onChanged: (v) => actions.run(() => c.setReminders(v)),
                title: const Text('Avisos de vencimiento'),
                subtitle: const Text(
                  'Muestra en Inicio el SOAT, la tecnomecánica y los mantenimientos vencidos o por vencer.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                activeThumbColor: AppColors.red,
              ),
              divider,
              ListTile(
                title: const Text('Precio del galón'),
                subtitle: Text(money(data.pricePerGallon)),
                trailing: const Icon(Icons.chevron_right),
                onTap: actions.editPrice,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('Datos'),
        const SizedBox(height: 8),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.save_alt_rounded,
                  color: AppColors.red,
                ),
                title: const Text('Exportar respaldo'),
                subtitle: const Text(
                  'Guarda tus datos y fotos en un archivo.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                onTap: actions.exportBackup,
              ),
              divider,
              ListTile(
                leading: const Icon(
                  Icons.restore_rounded,
                  color: AppColors.red,
                ),
                title: const Text('Restaurar respaldo'),
                subtitle: const Text(
                  'Reemplaza los datos actuales por los de un archivo.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                onTap: actions.importBackup,
              ),
              divider,
              ListTile(
                leading: const Icon(
                  Icons.bug_report_outlined,
                  color: AppColors.muted,
                ),
                title: const Text('Registro de errores'),
                trailing: const Icon(Icons.chevron_right),
                onTap: actions.showErrorLog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Panel(
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: AppColors.green),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tus datos se guardan localmente en este dispositivo. Exporta un respaldo antes de cambiar de teléfono o reinstalar.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
