import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:window_manager/window_manager.dart';
import 'dart:async';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/app_zoom_provider.dart';
import 'core/providers/theme_provider.dart';
import 'core/utils/firebase_initializer.dart';
import 'firebase_options.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.exceptionAsString().contains('AssetManifest')) {
          debugPrint(
            'Asset loading warning (non-critical): ${details.exceptionAsString()}',
          );
          return;
        }
        FlutterError.presentError(details);
      };

      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        ).timeout(const Duration(seconds: 10));
      } catch (e) {
        debugPrint('Firebase init error (non-critical in local mode): $e');
      }

      // Configure window - start maximized, no fixed size constraint
      await windowManager.ensureInitialized();
      await windowManager.waitUntilReadyToShow(
        const WindowOptions(
          minimumSize: Size(AppTheme.minWindowWidth, AppTheme.minWindowHeight),
          center: true,
          title: 'PW Tender Application',
          titleBarStyle: TitleBarStyle.normal,
        ),
        () async {
          await windowManager.show();
          await windowManager.maximize();
          await windowManager.focus();
        },
      );

      runApp(const ProviderScope(child: PWTenderApp()));
    },
    (error, stackTrace) {
      debugPrint('Uncaught error: $error\n$stackTrace');
    },
  );
}

class PWTenderApp extends ConsumerStatefulWidget {
  const PWTenderApp({super.key});

  @override
  ConsumerState<PWTenderApp> createState() => _PWTenderAppState();
}

class _PWTenderAppState extends ConsumerState<PWTenderApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await FirebaseInitializer.initialize();
      } catch (e) {
        debugPrint('Error initializing Firebase: $e');
      }
      if (mounted) {
        ref.read(authControllerProvider).restoreSession();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final isDarkMode = ref.watch(themeModeProvider);
    final zoom = ref.watch(appZoomProvider);
    final userKey = ref.watch(currentUserProvider).valueOrNull?.id ?? 'guest';
    final accentScheme = ref.watch(appAccentColorProvider(userKey));
    final accent =
        AppAccentColorNotifier.schemes[accentScheme] ??
        AppAccentColorNotifier.schemes['blue']!;
    AppColors.setAccent(accent);

    return MaterialApp.router(
      title: 'PW Tender Application',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.applyAccent(AppTheme.lightTheme, accent),
      darkTheme: AppTheme.applyAccent(AppTheme.darkTheme, accent),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
      // Always show scrollbars for mouse users (non-touch)
      scrollBehavior: const _AppScrollBehavior(),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        if (zoom == 1) {
          return MediaQuery(
            data: media.copyWith(textScaler: TextScaler.noScaling),
            child: child!,
          );
        }
        final logicalSize = Size(
          media.size.width / zoom,
          media.size.height / zoom,
        );
        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.topLeft,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: logicalSize.width,
              height: logicalSize.height,
              child: MediaQuery(
                data: media.copyWith(
                  size: logicalSize,
                  textScaler: TextScaler.noScaling,
                ),
                child: child!,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Custom scroll behavior that always shows scrollbars
/// Works for both mouse (non-touch) and touch screens
class _AppScrollBehavior extends ScrollBehavior {
  const _AppScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Always show scrollbar regardless of platform
    return Scrollbar(
      controller: details.controller,
      thumbVisibility: true,
      trackVisibility: true,
      thickness: 8,
      radius: const Radius.circular(4),
      interactive: true,
      child: child,
    );
  }

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
  };
}
