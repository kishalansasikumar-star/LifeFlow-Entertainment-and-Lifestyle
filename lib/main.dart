import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'database/app_database.dart';
import 'database/pending_changes_dao.dart';
import 'firebase_options.dart';
import 'repositories/activity_repository.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_api_service.dart';
import 'services/sync_service.dart';
import 'viewmodels/activity_viewmodel.dart';
import 'views/dashboard/dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LifeFlowApp());
}

class LifeFlowApp extends StatefulWidget {
  const LifeFlowApp({super.key});

  @override
  State<LifeFlowApp> createState() => _LifeFlowAppState();
}

class _LifeFlowAppState extends State<LifeFlowApp> {
  late Future<ActivityViewModel> _startup;
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  final _httpClient = http.Client();
  ActivityViewModel? _planner;

  @override
  void initState() {
    super.initState();
    _startup = _initialize();
  }

  Future<ActivityViewModel> _initialize() async {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
    final database = await AppDatabase.open();
    final auth = FirebaseAuthService(FirebaseAuth.instance);
    final api = FirestoreApiService(options.projectId, auth, _httpClient);
    final sync = SyncService(
      auth,
      api,
      PendingChangesDao(database),
      ActivityRepository.localOwner,
    );
    final planner = ActivityViewModel(ActivityRepository(database), sync);
    await planner.load();
    if (!mounted) {
      planner.dispose();
      return planner;
    }
    _planner = planner;
    _networkSubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        unawaited(planner.sync());
      }
    });
    unawaited(planner.sync());
    return planner;
  }

  @override
  void dispose() {
    _networkSubscription?.cancel();
    _httpClient.close();
    _planner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LifeFlow',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2112B4)),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(),
        ),
      ),
      home: FutureBuilder<ActivityViewModel>(
        future: _startup,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => setState(() => _startup = _initialize()),
                  child: const Text('Could not start LifeFlow. Retry'),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return const DashboardScreen();
        },
      ),
      builder: (context, child) => FutureBuilder<ActivityViewModel>(
        future: _startup,
        builder: (context, snapshot) {
          final planner = snapshot.data;
          if (planner == null) return child!;
          return ChangeNotifierProvider.value(value: planner, child: child);
        },
      ),
    );
  }
}
