import 'package:flutter/material.dart';

import 'src/data/settings_store.dart';
import 'src/i18n/app_strings.dart';
import 'src/state/teleproxy_controller.dart';
import 'src/theme/app_theme.dart';
import 'src/ui/screens/home_screen.dart';
import 'src/ui/screens/proxies_screen.dart';
import 'src/ui/screens/settings_screen.dart';
import 'src/ui/widgets/update_dialog.dart';
import 'src/ui/widgets/wave_background.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TeleProxyApp());
}

class TeleProxyApp extends StatefulWidget {
  final TeleProxyController? controller;

  const TeleProxyApp({super.key, this.controller});

  @override
  State<TeleProxyApp> createState() => _TeleProxyAppState();
}

class _TeleProxyAppState extends State<TeleProxyApp>
    with WidgetsBindingObserver {
  late final TeleProxyController _controller;
  late final PageController _pageController;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  int _selectedIndex = 0;
  bool _updateDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = widget.controller ?? TeleProxyController();
    _pageController = PageController(initialPage: _selectedIndex);
    _controller.addListener(_scheduleUpdateDialog);
    if (widget.controller == null) {
      _controller.initialize();
    }
    _scheduleUpdateDialog();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.checkForUpdatesIfStale();
      _scheduleUpdateDialog();
    }
  }

  /// Shows the update dialog above the main screen once per detected version.
  void _scheduleUpdateDialog() {
    if (_updateDialogOpen || !_controller.shouldPromptForUpdate) return;
    if (_navigatorKey.currentContext == null) return;
    _updateDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_controller.shouldPromptForUpdate) {
        _updateDialogOpen = false;
        return;
      }
      final strings = AppStrings.of(_controller.language);
      await showDialog<void>(
        context: _navigatorKey.currentContext!,
        barrierDismissible: true,
        builder: (_) => UpdateDialog(
          controller: _controller,
          strings: strings,
        ),
      );
      _updateDialogOpen = false;
      if (_controller.shouldPromptForUpdate) {
        _controller.dismissUpdatePrompt();
      }
    });
  }

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage('assets/images/img_proxy_hero.jpg'), context);
      precacheImage(const AssetImage('assets/images/ic_app_foreground_art.jpg'), context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_scheduleUpdateDialog);
    _pageController.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    // Direct jump prevents passing visually through intermediate tabs
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final strings = AppStrings.of(_controller.language);
        final isRtl = _controller.language == AppLanguage.arabic;

        final themeMode = switch (_controller.themeMode) {
          AppThemeMode.light => ThemeMode.light,
          AppThemeMode.dark => ThemeMode.dark,
          AppThemeMode.system => ThemeMode.system,
        };

        return MaterialApp(
          title: strings.appName,
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          themeAnimationDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 120),
          builder: (context, child) {
            return Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final isDark = theme.brightness == Brightness.dark;
              return TeleProxyWaveBackground(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: SafeArea(
                    child: Column(
                      children: [
                        // Centered TeleProxy Brand Header matching reference images
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  'assets/images/ic_app_foreground_art.jpg',
                                  width: 34,
                                  height: 34,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  strings.appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Horizontal Swipe PageView synced with Bottom Navigation Bar
                        Expanded(
                          child: PageView(
                            controller: _pageController,
                            onPageChanged: (idx) => setState(() => _selectedIndex = idx),
                            children: [
                              HomeScreen(controller: _controller, strings: strings),
                              ProxiesScreen(controller: _controller, strings: strings),
                              SettingsScreen(controller: _controller, strings: strings),
                            ],
                          ),
                        ),
                        // Floating Rounded Bottom Navigation Bar matching reference images
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.navySurface : Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  _NavPillItem(
                                    icon: Icons.home_rounded,
                                    outlinedIcon: Icons.home_outlined,
                                    label: strings.navConnect,
                                    selected: _selectedIndex == 0,
                                    onTap: () => _onNavTap(0),
                                  ),
                                  _NavPillItem(
                                    icon: Icons.dns_rounded,
                                    outlinedIcon: Icons.dns_outlined,
                                    label: strings.navConnections,
                                    selected: _selectedIndex == 1,
                                    onTap: () => _onNavTap(1),
                                  ),
                                  _NavPillItem(
                                    icon: Icons.settings_rounded,
                                    outlinedIcon: Icons.settings_outlined,
                                    label: strings.navSettings,
                                    selected: _selectedIndex == 2,
                                    onTap: () => _onNavTap(2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final IconData outlinedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.outlinedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            gradient: selected ? AppTheme.activePillGradient : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? icon : outlinedIcon,
                color: selected ? Colors.white : theme.colorScheme.onSurfaceVariant,
                size: 22,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? Colors.white : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
