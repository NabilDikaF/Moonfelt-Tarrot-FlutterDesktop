import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/window_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final windowService = WindowService();
  await windowService.initialize();
  runApp(const ProviderScope(child: ArcanaTableApp()));
}
