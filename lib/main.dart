import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'database/app_database.dart';
import 'firebase_options.dart';
import 'repositories/planner_repository.dart';
import 'services/connectivity_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_api_service.dart';
import 'services/sync_service.dart';
import 'utils/app_theme.dart';
import 'viewmodels/planner_viewmodel.dart';
import 'views/lifeflow_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  runApp(const LifeFlowApp());
}

class LifeFlowApp extends StatefulWidget {
  const LifeFlowApp({super.key});
  @override
  State<LifeFlowApp> createState() => _LifeFlowAppState();
}

class _LifeFlowAppState extends State<LifeFlowApp> {
  late Future<PlannerViewModel> startup = _open();

  Future<PlannerViewModel> _open() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: firebaseOptions);
    }
    final database = await AppDatabase.open();
    final auth = FirebaseAuthService(FirebaseAuth.instance);
    final model = PlannerViewModel(
      PlannerRepository(database),
      SyncService(database, FirestoreApiService(auth)),
      ConnectivityService(),
    );
    await model.start();
    return model;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LifeFlow',
    debugShowCheckedModeBanner: false,
    theme: lifeFlowTheme(),
    home: FutureBuilder<PlannerViewModel>(
      future: startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('LifeFlow could not start.'),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => setState(() => startup = _open()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final model = snapshot.data;
        if (model == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return MultiProvider(
          providers: [ChangeNotifierProvider(create: (_) => model)],
          child: const LifeFlowShell(),
        );
      },
    ),
  );
}
