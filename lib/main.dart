import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_theme.dart';
import 'core/firebase_bootstrap.dart';
import 'core/floating_nav.dart';
import 'features/guide/guide_screen.dart';
import 'features/home/training_home_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/social/social_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseReady = await initFirebase();
  runApp(
    ProviderScope(
      overrides: [firebaseReadyProvider.overrideWithValue(firebaseReady)],
      child: const TrainerPlusApp(),
    ),
  );
}

class TrainerPlusApp extends StatelessWidget {
  const TrainerPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TrainerPlus',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _items = <NavItemData>[
    NavItemData(icon: Icons.directions_run, label: 'Antrenmanlar'),
    NavItemData(icon: Icons.menu_book, label: 'Rehber'),
    NavItemData(icon: Icons.groups, label: 'Sosyal'),
    NavItemData(icon: Icons.person, label: 'Ben'),
  ];

  // Ana ekran üst kenara kadar uzanır; diğer sekmeler güvenli alan içinde kalır.
  Widget _page() => switch (_index) {
        0 => const TrainingHomeScreen(),
        1 => const SafeArea(child: GuideScreen()),
        2 => const SafeArea(child: SocialScreen()),
        _ => const SafeArea(child: ProfileScreen()),
      };

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: _page(),
        bottomNavigationBar: FloatingPillNav(
          items: _items,
          selectedIndex: _index,
          onSelected: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}
