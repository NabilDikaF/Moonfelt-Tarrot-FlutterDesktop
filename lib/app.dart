import 'package:material_ui/material_ui.dart';

import 'config/app_theme.dart';

class ArcanaTableApp extends StatelessWidget {
  const ArcanaTableApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arcana Table',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const Scaffold(
        body: DecoratedBox(
          decoration: AppTheme.tableBackgroundDecoration,
          child: Center(
            child: Text('ARCANA TABLE', style: AppTheme.titleStyle),
          ),
        ),
      ),
    );
  }
}
