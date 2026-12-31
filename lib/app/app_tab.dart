import 'package:flutter/material.dart';

import 'candy.dart';

enum AppTab {
  home('Home', Candy.sky, Icons.home_outlined, Icons.home_rounded),
  planner(
    'Planner',
    Candy.lilac,
    Icons.checklist_outlined,
    Icons.checklist_rounded,
  ),
  schedule(
    'Schedule',
    Candy.tangerine,
    Icons.calendar_view_week_outlined,
    Icons.calendar_view_week_rounded,
  ),
  health('Health', Candy.pink, Icons.spa_outlined, Icons.spa_rounded),
  money(
    'Money',
    Candy.mint,
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet_rounded,
  );

  const AppTab(this.label, this.candy, this.icon, this.selectedIcon);

  final String label;
  final Candy candy;
  final IconData icon;
  final IconData selectedIcon;
}
