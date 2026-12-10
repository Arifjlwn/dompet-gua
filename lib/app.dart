import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'core/constants/app_colors.dart';
import 'core/theme/app_theme.dart';

class DompetGuaApp extends StatelessWidget {
  const DompetGuaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DompetGua',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final _pages = const [
    Center(child: Text('Beranda (Fase 2)')),
    Center(child: Text('Cicilan (Fase 3)')),
    Center(child: Text('Ojol (Fase 4)')),
    Center(child: Text('Analisa (Fase 5)')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _pages[_index]),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        shape: const CircleBorder(),
        child: const Icon(LucideIcons.plus, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: AppColors.surface,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(0, LucideIcons.home, 'Beranda'),
            _navItem(1, LucideIcons.calendarClock, 'Cicilan'),
            const SizedBox(width: 48),
            _navItem(2, LucideIcons.bike, 'Ojol'),
            _navItem(3, LucideIcons.barChart3, 'Analisa'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData icon, String label) {
    final active = _index == idx;
    return InkWell(
      onTap: () => setState(() => _index = idx),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: active ? AppColors.primary : AppColors.textSecondary, size: 22),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, color: active ? AppColors.primary : AppColors.textSecondary)),
        ],
      ),
    );
  }
}