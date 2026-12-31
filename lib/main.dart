import 'package:flutter/material.dart';

import 'app/app_tab.dart';
import 'app/app_theme.dart';
import 'app/candy.dart';
import 'notification_service.dart';
import 'pages/health_page.dart';
import 'pages/home_page.dart';
import 'pages/money_page.dart';
import 'pages/planner_page.dart';
import 'pages/schedule_page.dart';
import 'state/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LifeZenApp(controller: AppController()));
}

class LifeZenApp extends StatelessWidget {
  const LifeZenApp({
    super.key,
    required this.controller,
    this.enableNotifications = true,
  });

  final AppController controller;
  final bool enableNotifications;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'LifeZen',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.page(Candy.sky, Brightness.light),
          darkTheme: AppTheme.page(Candy.sky, Brightness.dark),
          themeMode: AppScope.of(context).themeMode,
          home: MainScreen(enableNotifications: enableNotifications),
        ),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, required this.enableNotifications});

  final bool enableNotifications;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  AppTab _tab = AppTab.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final controller = AppScope.of(context);
    await controller.load();
    if (!widget.enableNotifications) return;

    // Set up after the data is on screen, so a slow permission prompt never
    // holds up the app.
    NotificationService.onNotificationTap = _openFromNotification;
    try {
      await NotificationService.init();
      await controller.refreshReminders();
    } catch (e) {
      debugPrint('Notifications are unavailable: $e');
    }
  }

  @override
  void dispose() {
    NotificationService.onNotificationTap = null;
    super.dispose();
  }

  /// `schedule:*` opens Schedule, `task:*` and `exam:*` open Planner.
  void _openFromNotification(String? payload) {
    if (payload == null || !mounted) return;
    _open(payload.startsWith('schedule') ? AppTab.schedule : AppTab.planner);
  }

  void _open(AppTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    if (!AppScope.of(context).isLoaded) return const Scaffold();

    // The whole screen, navigation included, takes the colour of the tab.
    return Theme(
      data: AppTheme.page(_tab.candy, Theme.of(context).brightness),
      child: _scaffold(context),
    );
  }

  Widget _scaffold(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final useRail = size.width > size.height && size.width >= 600;

    final pages = IndexedStack(
      index: _tab.index,
      children: [
        HomePage(onOpenTab: _open),
        const PlannerPage(),
        const SchedulePage(),
        const HealthPage(),
        const MoneyPage(),
      ],
    );

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: _tab.index,
                onDestinationSelected: (i) => _open(AppTab.values[i]),
                labelType: size.height < 420
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                groupAlignment: 0,
                destinations: [
                  for (final tab in AppTab.values)
                    NavigationRailDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon),
                      label: Text(tab.label),
                    ),
                ],
              ),
            ),
            Expanded(
              // The rail already keeps clear of a notch on the left.
              child: MediaQuery.removePadding(
                context: context,
                removeLeft: true,
                child: pages,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: pages,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (i) => _open(AppTab.values[i]),
        destinations: [
          for (final tab in AppTab.values)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
