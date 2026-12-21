import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/message_panel.dart';
import '../features/visits/presentation/visits_screen.dart';
import 'app_dependencies.dart';

class FieldNotesApp extends StatelessWidget {
  const FieldNotesApp({super.key, this.home});
  final Widget? home;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Field Notes',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: home ?? const _Bootstrap(),
  );
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> with WidgetsBindingObserver {
  AppDependencies? _dependencies;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_open());
  }

  Future<void> _open() async {
    setState(() => _failed = false);
    try {
      final dependencies = await AppDependencies.open();
      if (!mounted) {
        await dependencies.close();
        return;
      }
      setState(() => _dependencies = dependencies);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _dependencies?.controller.resume();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _dependencies?.controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_dependencies?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_dependencies != null) {
      return VisitsScreen(controller: _dependencies!.controller);
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: _failed
              ? MessagePanel(
                  icon: Icons.storage_outlined,
                  title: 'Local storage unavailable',
                  message:
                      'Check available device storage and try again. Existing data has not been reset.',
                  action: FilledButton(
                    onPressed: _open,
                    child: const Text('Try again'),
                  ),
                )
              : const CircularProgressIndicator(
                  semanticsLabel: 'Opening saved visits',
                ),
        ),
      ),
    );
  }
}
