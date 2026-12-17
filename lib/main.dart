import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'constants/app_tokens.dart';
import 'constants/icons.dart';
import 'constants/routes.dart';
import 'constants/theme.dart';
import 'providers/account_provider.dart';
import 'providers/book_provider.dart';
import 'providers/category_provider.dart';
import 'providers/habit_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/transaction_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/category/category_list_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/schedule/add_schedule_screen.dart';
import 'screens/schedule/habit_screen.dart';
import 'screens/schedule/schedule_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/statistics/statistics_screen.dart';
import 'screens/transaction/add_transaction_screen.dart';
import 'services/auth_service.dart';
import 'utils/db_helper.dart';
import 'widgets/app_background.dart';
import 'widgets/app_icon.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => ScheduleProvider()),
        ChangeNotifierProvider(create: (_) => HabitProvider()),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
        ChangeNotifierProvider(create: (_) => BookProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) => MaterialApp(
          title: 'Chihiro',
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('zh', 'CN'),
            Locale('en', 'US'),
          ],
          locale: const Locale('zh', 'CN'),
          theme: AppTheme.fromTokens(themeProvider.tokensFor(dark: false)),
          darkTheme: AppTheme.fromTokens(themeProvider.tokensFor(dark: true)),
          themeMode: themeProvider.themeMode,
          initialRoute: AppRoutes.home,
          routes: {
            AppRoutes.home: (context) => const AppShell(),
            AppRoutes.categoryList: (context) => const CategoryListScreen(),
            AppRoutes.statistics: (context) => const StatisticsScreen(),
          },
        ),
      ),
    );
  }
}

/// 应用外壳：启动时先迁移旧数据 → 初始化账号系统，
/// 未登录显示登录页，已登录显示主界面
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _initializing = true;
  bool _bookReady = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final migrated = await DBHelper.migrateLegacyDbIfNeeded();
    final accountProvider = context.read<AccountProvider>();
    await accountProvider.init();

    if (migrated && accountProvider.accounts.isEmpty) {
      try {
        await AuthService.instance.register('默认用户');
        await accountProvider.refresh();
      } catch (_) {}
    }

    if (accountProvider.isLoggedIn && accountProvider.currentAccount != null) {
      await _initBooks(accountProvider.currentAccount!.id);
    }

    if (mounted) setState(() => _initializing = false);
  }

  Future<void> _initBooks(int accountId) async {
    final bp = context.read<BookProvider>();
    await bp.loadBooks(accountId);
    if (bp.currentBook != null) {
      await bp.switchBook(bp.currentBook!.id);
    }
    await DBHelper.instance.setActiveAccount(accountId);
    if (mounted) setState(() => _bookReady = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (_initializing) {
      return Scaffold(
        backgroundColor: t.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: t.primary),
              const SizedBox(height: 16),
              Text('正在初始化...', style: TextStyle(color: t.ink2)),
            ],
          ),
        ),
      );
    }

    final ap = context.watch<AccountProvider>();
    final bp = context.watch<BookProvider>();

    if (!ap.isLoggedIn) {
      _bookReady = false;
      return const LoginScreen();
    }

    // 仅在首次登录或 bookProvider 未就绪时才初始化账本
    if (!_bookReady || bp.currentBook == null) {
      final accountId = ap.currentAccount?.id;
      if (accountId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _initBooks(accountId));
      }
      return Scaffold(
        backgroundColor: t.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: t.primary),
              const SizedBox(height: 16),
              Text('正在加载数据...', style: TextStyle(color: t.ink2)),
            ],
          ),
        ),
      );
    }

    return const MainScreen();
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = const [
    HomeScreen(),
    StatisticsScreen(),
    ScheduleScreen(),
    HabitScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      await context.read<CategoryProvider>().loadCategories();
      await context.read<TransactionProvider>().loadTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final showFab = _currentIndex == 0 || _currentIndex == 2;
    return Scaffold(
      backgroundColor: t.bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
          if (showFab)
            Positioned(
              right: 18,
              bottom: 98,
              child: _HomeFab(
                onTap: () {
                  if (_currentIndex == 0) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddTransactionScreen(),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddScheduleScreen(
                          selectedDate: DateTime.now(),
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _AppDock(
              currentIndex: _currentIndex,
              onTap: (index) => setState(() => _currentIndex = index),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeFab extends StatelessWidget {
  final VoidCallback onTap;

  const _HomeFab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final colors = t.fabColors.length >= 2 ? t.fabColors : <Color>[t.primary, t.deep];
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(20),
          border: t.isGlass ? Border.all(color: Colors.white.withValues(alpha: 0.42)) : null,
          boxShadow: t.fabShadow,
        ),
        child: Center(
          child: AppIcon(
            AppIcons.plus,
            size: 24,
            color: t.onPrimary,
            strokeWidth: 2.2,
          ),
        ),
      ),
    );
  }
}

class _AppDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _AppDock({required this.currentIndex, required this.onTap});

  static const _items = [
    (label: '首页', icon: AppIcons.navHome),
    (label: '统计', icon: AppIcons.navChart),
    (label: '日程', icon: AppIcons.navCal),
    (label: '打卡', icon: AppIcons.navCheck),
    (label: '我的', icon: AppIcons.navUser),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (t.isGlass) {
      final bottomInset = MediaQuery.of(context).padding.bottom;
      final dark = t.isDark;
      final row = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: List.generate(_items.length, (i) => _tab(context, i, fontSize: 10)),
        ),
      );
      Widget inner = row;
      if (AppEffects.glassBlurEnabled) {
        inner = ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: t.glassBlur, sigmaY: t.glassBlur),
            child: row,
          ),
        );
      }
      return Container(
        height: 62,
        margin: EdgeInsets.fromLTRB(14, 0, 14, math.max(12, bottomInset + 6)),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? <Color>[
                    t.surface.withValues(alpha: 0.86),
                    t.surface.withValues(alpha: 0.66),
                  ]
                : <Color>[
                    Colors.white.withValues(alpha: 0.68),
                    Colors.white.withValues(alpha: 0.46),
                  ],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: dark ? t.cardBorder : Colors.white.withValues(alpha: 0.84),
          ),
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x66000000) : const Color(0x1A1F2946),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: inner,
      );
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.only(top: 8, bottom: math.max(12, bottomInset), left: 8, right: 8),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.line)),
      ),
      child: Row(
        children: List.generate(_items.length, (i) => _tab(context, i, fontSize: 10.5)),
      ),
    );
  }

  Widget _tab(BuildContext context, int index, {required double fontSize}) {
    final t = context.tokens;
    final item = _items[index];
    final active = index == currentIndex;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 26,
              decoration: BoxDecoration(
                color: active
                    ? (t.isGlass ? t.primary.withValues(alpha: 0.12) : t.soft)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: AppIcon(
                  item.icon,
                  size: 21,
                  color: active ? t.primary : t.ink3,
                  strokeWidth: active ? 1.9 : 1.75,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                letterSpacing: 0.2,
                color: active ? t.primary : t.ink3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
