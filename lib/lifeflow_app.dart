import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/dashboard_screen.dart';
import 'services/firestore_service.dart';
import 'viewmodels/lifeflow_view_model.dart';

class LifeFlowApp extends StatefulWidget {
  const LifeFlowApp({super.key});
  @override
  State<LifeFlowApp> createState() => _LifeFlowAppState();
}

class _LifeFlowAppState extends State<LifeFlowApp> {
  late Future<FirestoreService> connection;
  bool dark = false;
  @override
  void initState() {
    super.initState();
    connection = connect();
    loadTheme();
  }

  Future<void> loadTheme() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => dark = preferences.getBool('darkTheme') ?? false);
    }
  }

  Future<void> changeTheme(bool value) async {
    setState(() => dark = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('darkTheme', value);
  }

  Future<FirestoreService> connect() async {
    await Firebase.initializeApp();
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    return FirestoreService(user.uid);
  }

  @override
  Widget build(BuildContext context) {
    const light = ColorScheme.light(
      primary: Color(0xff4b1e7a),
      onPrimary: Colors.white,
      secondary: Color(0xff7038a5),
      secondaryContainer: Color(0xffd6b6f5),
      onSecondaryContainer: Color(0xff24103d),
      surface: Color(0xfffcfaff),
      onSurface: Color(0xff24103d),
      surfaceContainerLow: Color(0xfff3e8ff),
    );
    return MaterialApp(
      title: 'LifeFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: light),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xffa56de2),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: DashboardScreen(dark: dark, changeTheme: changeTheme),
      builder: (context, navigator) => FutureBuilder<FirestoreService>(
        future: connection,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            String message =
                'Check the Firebase Android configuration and enable Anonymous sign-in for LifeFlow.';
            if (error is FirebaseAuthException &&
                error.code == 'network-request-failed') {
              message =
                  'Connect to the internet to set up LifeFlow on this device.';
            }
            return Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'LifeFlow setup',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(message, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () =>
                              setState(() => connection = connect()),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return ChangeNotifierProvider(
            create: (_) => LifeFlowViewModel(snapshot.data!),
            child: navigator,
          );
        },
      ),
    );
  }
}
