import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dialogs/fuel_dialog.dart';
import 'dialogs/maintenance_dialog.dart';
import 'screens/expenses_screen.dart';
import 'screens/garage_screen.dart';
import 'screens/home_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/profile_screen.dart';
import 'state/garage_controller.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'ui/app_actions.dart';
import 'widgets/glass.dart';
import 'widgets/navigation.dart';

class GarageApp extends StatefulWidget {
  const GarageApp({super.key, this.controller});

  /// Permite inyectar un controlador en tests.
  final GarageController? controller;

  @override
  State<GarageApp> createState() => _GarageAppState();
}

class _GarageAppState extends State<GarageApp> {
  late final GarageController _controller =
      widget.controller ?? GarageController();
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppActions _actions = AppActions(
    controller: _controller,
    navigatorKey: _navigatorKey,
    goToTab: (index) => setState(() => _tab = index),
  );
  final _theme = buildAppTheme();
  int _tab = 0;

  static const _tabs = [
    (Icons.home_rounded, 'Inicio'),
    (Icons.two_wheeler_rounded, 'Garaje'),
    (Icons.build_rounded, 'Servicio'),
    (Icons.bar_chart_rounded, 'Gastos'),
    (Icons.person_rounded, 'Perfil'),
  ];

  @override
  void initState() {
    super.initState();
    _controller.load().then((_) {
      final notice = _controller.loadNotice;
      if (notice == null || !mounted) return;
      _controller.loadNotice = null;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _actions.message(notice, isError: true),
      );
    });
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigatorKey,
    title: 'Mi Garaje',
    debugShowCheckedModeBanner: false,
    theme: _theme,
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemOverlay,
      child: child ?? const SizedBox.shrink(),
    ),
    home: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.loading) {
          return const _BootScreen(
            child: CircularProgressIndicator(color: AppColors.red),
          );
        }
        if (_controller.loadError != null) {
          return _BootScreen(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _controller.loadError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          );
        }
        return _shell(context);
      },
    ),
  );

  Widget _shell(BuildContext context) => Scaffold(
    extendBody: true,
    backgroundColor: Colors.transparent,
    body: Stack(
      children: [
        const Positioned.fill(child: AmbientBackground()),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: IndexedStack(
                index: _tab,
                children: [
                  HomeScreen(actions: _actions),
                  GarageScreen(actions: _actions),
                  MaintenanceScreen(actions: _actions),
                  ExpensesScreen(actions: _actions),
                  ProfileScreen(actions: _actions),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 180,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.background.withValues(alpha: .55),
                    AppColors.background.withValues(alpha: .96),
                  ],
                  stops: const [0, .55, 1],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    // Scaffold ya ubica el botón encima de la barra inferior; sin margen
    // extra queda justo sobre ella.
    floatingActionButton: Transform.translate(
      offset: const Offset(0, 8),
      child: switch (_tab) {
        2 => LiquidFab(
          icon: Icons.mic_rounded,
          label: 'Dictar mantenimiento',
          onTap: () => _actions.addService(startVoiceImmediately: true),
        ),
        3 => LiquidFab(
          icon: Icons.local_gas_station_rounded,
          label: 'Dictar combustible',
          onTap: () => _actions.addFuel(startVoiceImmediately: true),
        ),
        _ => null,
      },
    ),
    floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    bottomNavigationBar: LiquidNavBar(
      index: _tab,
      tabs: _tabs,
      onSelected: (index) => setState(() => _tab = index),
    ),
  );
}

class _BootScreen extends StatelessWidget {
  const _BootScreen({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: Stack(
      children: [
        const Positioned.fill(child: AmbientBackground()),
        Center(child: child),
      ],
    ),
  );
}
