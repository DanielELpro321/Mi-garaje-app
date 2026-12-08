import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'dialogs/fuel_dialog.dart';
import 'dialogs/maintenance_dialog.dart';
import 'screens/expenses_screen.dart';
import 'screens/garage_screen.dart';
import 'screens/home_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/profile_screen.dart';
import 'services/daily_reminders.dart';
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

class _GarageAppState extends State<GarageApp> with WidgetsBindingObserver {
  late final GarageController _controller =
      widget.controller ?? GarageController();
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppActions _actions = AppActions(
    controller: _controller,
    navigatorKey: _navigatorKey,
    goToTab: (index) => setState(() => _tab = index),
  );
  final _themes = <bool, ThemeData>{};
  int _tab = 0;

  static const _tabs = [
    (Icons.space_dashboard_rounded, 'Inicio'),
    (Icons.two_wheeler_rounded, 'Garaje'),
    (Icons.build_circle_rounded, 'Servicio'),
    (Icons.insights_rounded, 'Gastos'),
    (Icons.account_circle_rounded, 'Perfil'),
  ];

  /// Última configuración de recordatorios programada.
  (bool, int, int)? _scheduledReminders;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.load().then((_) {
      _syncReminders(askPermission: true);
      _controller.addListener(_syncReminders);
      final notice = _controller.loadNotice;
      if (notice == null || !mounted) return;
      _controller.loadNotice = null;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _actions.message(notice, isError: true),
      );
    });
  }

  /// Programa los recordatorios diarios si cambió su configuración (también
  /// al restaurar un respaldo).
  void _syncReminders({bool askPermission = false}) {
    final d = _controller.data;
    final wanted = (d.dailyReminders, d.morningReminder, d.eveningReminder);
    if (wanted == _scheduledReminders) return;
    _scheduledReminders = wanted;
    DailyReminders.apply(
      enabled: wanted.$1,
      morningMinutes: wanted.$2,
      eveningMinutes: wanted.$3,
      askPermission: askPermission || wanted.$1,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_syncReminders);
    if (widget.controller == null) _controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  /// Oscuro o claro según la preferencia guardada o el sistema.
  bool get _wantsDark => switch (_controller.data.themeMode) {
    'dark' => true,
    'light' => false,
    _ =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final dark = _wantsDark;
      AppColors.isDark = dark;
      return _app(_themes.putIfAbsent(dark, buildAppTheme), dark);
    },
  );

  Widget _app(ThemeData theme, bool dark) => MaterialApp(
    navigatorKey: _navigatorKey,
    title: 'Mi Garaje',
    debugShowCheckedModeBanner: false,
    // Selectores de fecha y hora en español ("Aceptar", "Cancelar").
    locale: const Locale('es', 'CO'),
    supportedLocales: const [Locale('es', 'CO'), Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: theme,
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemOverlay,
      child: child ?? const SizedBox.shrink(),
    ),
    // Al cambiar de tema se vuelve a montar la pantalla (muchos widgets son
    // const y no se reconstruirían solos).
    home: ListenableBuilder(
      key: ValueKey(dark),
      listenable: _controller,
      builder: (context, _) {
        if (_controller.loading) {
          return _BootScreen(
            child: CircularProgressIndicator(color: AppColors.accent),
          );
        }
        if (_controller.loadError != null) {
          return _BootScreen(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _controller.loadError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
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
        // Desvanece el contenido bajo la barra de estado y la de pestañas.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: MediaQuery.paddingOf(context).top + 18,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background,
                    AppColors.background.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 130 + MediaQuery.paddingOf(context).bottom,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0),
                    AppColors.background.withValues(alpha: .9),
                    AppColors.background,
                  ],
                  stops: const [0, .6, 1],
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
      offset: const Offset(0, -4),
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
