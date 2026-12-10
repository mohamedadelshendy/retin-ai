import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'constants/app_constants.dart';
import 'context/app_state.dart';
import 'navigation/app_router.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RetinAiApp());
}

/// Root RetinAI Material 3 application.
class RetinAiApp extends StatefulWidget {
  const RetinAiApp({super.key, this.appState});

  final AppState? appState;

  @override
  State<RetinAiApp> createState() => _RetinAiAppState();
}

class _RetinAiAppState extends State<RetinAiApp> {
  late final AppState _appState;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _appState = widget.appState ?? AppState();
    _router = createAppRouter();
    _router.routerDelegate.addListener(_onRouteChanged);
  }

  void _onRouteChanged() {
    final path = _router.routeInformationProvider.value.uri.path;
    _appState.recordVisitedRoute(path);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRouteChanged);
    if (widget.appState == null) {
      _appState.dispose();
    }
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: _appState,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            themeMode:
                state.preferences.darkMode ? ThemeMode.dark : ThemeMode.light,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
