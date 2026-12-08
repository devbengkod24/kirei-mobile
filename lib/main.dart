import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/kioku/recording_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  await initializeDateFormatting('id_ID');
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const ProviderScope(child: SimpulApp()));
}

class SimpulApp extends ConsumerStatefulWidget {
  const SimpulApp({super.key});

  @override
  ConsumerState<SimpulApp> createState() => _SimpulAppState();
}

class _SimpulAppState extends ConsumerState<SimpulApp> {
  StreamSubscription<String>? _autoStop;

  @override
  void initState() {
    super.initState();
    // Rekaman berhenti otomatis (15 menit setelah jadwal) → buka layar proses.
    _autoStop = ref
        .read(recordingControllerProvider.notifier)
        .onAutoStopped
        .listen((id) => ref.read(routerProvider).go('/kioku/proses/$id'));
  }

  @override
  void dispose() {
    _autoStop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return WithForegroundTask(
      child: MaterialApp.router(
        title: 'SIMPUL',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
        // Date/time picker & teks bawaan Material dalam bahasa Indonesia.
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: router,
      ),
    );
  }
}
