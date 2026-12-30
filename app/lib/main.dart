import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final router = createQtRouter(initialLocation: '/splash');

  runApp(
    ProviderScope(
      child: QingTuApp(router: router),
    ),
  );
}
