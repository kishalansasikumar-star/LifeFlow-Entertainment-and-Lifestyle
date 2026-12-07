import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/screen_flow_test.dart' show verifyFixedScrolling;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Seven screens scroll below the fixed header on Android',
    (tester) => verifyFixedScrolling(tester, useAndroidViewport: true),
  );
}
