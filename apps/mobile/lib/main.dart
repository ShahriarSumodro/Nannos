import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'screens/auth.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'services/device_hub.dart';
import 'services/session.dart';
import 'widgets/sfx.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session()..load();
  final hub = DeviceHub()..load();
  Sound.init();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: session),
      ChangeNotifierProvider.value(value: hub),
    ],
    child: const NannosApp(),
  ));
}

class NannosApp extends StatelessWidget {
  const NannosApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nannos',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _Root(),
    );
  }
}

/// Welcome -> sign in (or guest) -> app.
class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    Widget child;
    if (!s.ready) {
      child = const Scaffold(backgroundColor: C.ink, body: Center(child: CircularProgressIndicator(color: C.coral)));
    } else if (!s.onboarded) {
      child = const OnboardingScreen();
    } else if (!s.signedIn && !s.guest) {
      child = const AuthScreen();
    } else {
      child = const AppShell();
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child));
  }
}
