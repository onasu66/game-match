import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import 'app_theme.dart';
import 'config.dart';
import 'screens/age_gate_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/live_list_screen.dart';
import 'services/session.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  runApp(const LiveStreamingApp());
}

class LiveStreamingApp extends StatefulWidget {
  const LiveStreamingApp({super.key});

  @override
  State<LiveStreamingApp> createState() => _LiveStreamingAppState();
}

class _LiveStreamingAppState extends State<LiveStreamingApp> {
  final SessionController _session = SessionController();

  @override
  void initState() {
    super.initState();
    _session.bootstrap();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _session,
      child: MaterialApp(
        title: kBrandName,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Consumer<SessionController>(
          builder: (context, session, _) {
            if (!session.bootstrapped) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (!session.ageConfirmed && session.user == null) {
              return const AgeGateScreen();
            }
            if (session.user == null) {
              return const AuthScreen();
            }
            return const LiveListScreen();
          },
        ),
      ),
    );
  }
}
