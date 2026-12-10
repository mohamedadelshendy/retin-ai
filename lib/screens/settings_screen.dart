import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

/// 15. Settings Screen: Demonstration mode, Model endpoint URL + Bearer token,
/// Gemini 3.5 Flash Lite configuration, privacy consent, and preferences.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlController = TextEditingController();
  final _tokenController = TextEditingController();
  final _geminiKeyController = TextEditingController();
  final _geminiModelController = TextEditingController();

  bool _checkingBackend = false;
  bool _checkingGemini = false;
  String? _backendStatus;
  String? _geminiStatus;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _urlController.text = appState.preferences.backendBaseUrl;
    _geminiModelController.text = appState.preferences.geminiModel;
    _loadSecrets();
  }

  Future<void> _loadSecrets() async {
    final storage = context.read<AppState>().secureStorage;
    final token = await storage.getServerAccessToken();
    final geminiKey = await storage.getGeminiApiKey();
    if (!mounted) return;
    _tokenController.text = token ?? '';
    _geminiKeyController.text = geminiKey;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    _geminiKeyController.dispose();
    _geminiModelController.dispose();
    super.dispose();
  }

  Future<void> _saveEndpointSettings() async {
    final urlError = Validators.optionalUrl(_urlController.text);
    if (urlError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(urlError)),
      );
      return;
    }

    final appState = context.read<AppState>();
    await appState.secureStorage.setServerAccessToken(_tokenController.text);
    await appState.secureStorage.setGeminiApiKey(_geminiKeyController.text);
    await appState.updatePreferences(
      appState.preferences.copyWith(
        backendBaseUrl: _urlController.text.trim(),
        geminiModel: _geminiModelController.text.trim(),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Endpoint and AI settings saved.')),
      );
    }
  }

  Future<void> _checkBackendConnection() async {
    setState(() {
      _checkingBackend = true;
      _backendStatus = null;
    });
    await _saveEndpointSettings();
    if (!mounted) return;
    final status = await context
        .read<AppState>()
        .apiClient
        .checkHealth(_urlController.text);
    if (!mounted) return;
    setState(() {
      _checkingBackend = false;
      _backendStatus = status.latencyMs != null
          ? '${status.message} (${status.latencyMs} ms)'
          : status.message;
    });
  }

  Future<void> _checkGeminiConnection() async {
    setState(() {
      _checkingGemini = true;
      _geminiStatus = null;
    });
    await _saveEndpointSettings();
    if (!mounted) return;
    final status = await context
        .read<AppState>()
        .geminiService
        .verifyModelAvailability(modelId: _geminiModelController.text);
    if (!mounted) return;
    setState(() {
      _checkingGemini = false;
      _geminiStatus = status.latencyMs != null
          ? '${status.message} (${status.latencyMs} ms)'
          : status.message;
    });
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear analysis history?'),
        content: const Text(
          'This removes all saved screening sessions on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AppState>().clearAllHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Analysis history cleared.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final prefs = appState.preferences;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Settings'),
            Text(
              'Preferences and model',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('ANALYSIS', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                title: const Text('Demonstration mode'),
                subtitle: Text(
                  prefs.demonstrationMode
                      ? 'Showing clearly labelled sample results instead of a model.'
                      : 'Demonstration mode is off: every analysis needs a configured model.',
                ),
                value: prefs.demonstrationMode,
                onChanged: (v) => appState.updatePreferences(
                  prefs.copyWith(demonstrationMode: v),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Model endpoint',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Base URL of your retinal backend server. Leave empty to use Gemini AI or keep offline.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _urlController,
                            decoration: const InputDecoration(
                              hintText: 'https://api.example.com',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _saveEndpointSettings,
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tokenController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Access token (Bearer header)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed:
                          _checkingBackend ? null : _checkBackendConnection,
                      child: Text(
                        _checkingBackend ? 'Checking...' : 'Check connection',
                      ),
                    ),
                    if (_backendStatus != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _backendStatus!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.cyanAccent,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Gemini AI Integration',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Used when no custom backend URL is set. Stored securely on device.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _geminiModelController,
                      decoration: const InputDecoration(
                        labelText: 'Gemini model ID',
                        hintText: 'gemini-3.5-flash-lite',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _geminiKeyController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Google Gemini API Key',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _saveEndpointSettings,
                            child: const Text('Save Key'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                _checkingGemini ? null : _checkGeminiConnection,
                            child: Text(
                              _checkingGemini ? 'Verifying...' : 'Verify Model',
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_geminiStatus != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _geminiStatus!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.cyanAccent,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: const Text('Send images to the model server'),
                subtitle: const Text(
                  'Off by default. Turn on only when you have patient or user '
                  'consent to transmit retinal images.',
                ),
                value: prefs.sendImagesToServer,
                onChanged: (v) => appState.updatePreferences(
                  prefs.copyWith(sendImagesToServer: v),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: const Text('Save analysis history'),
                subtitle: const Text('Keep the last 50 sessions on this device.'),
                value: prefs.saveAnalysisHistory,
                onChanged: (v) => appState.updatePreferences(
                  prefs.copyWith(saveAnalysisHistory: v),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('PREFERENCES', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Screening notifications'),
                    value: prefs.notificationsEnabled,
                    onChanged: (v) => appState.updatePreferences(
                      prefs.copyWith(notificationsEnabled: v),
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Dark Navy Medical Theme'),
                    value: prefs.darkMode,
                    onChanged: (v) => appState.updatePreferences(
                      prefs.copyWith(darkMode: v),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Language'),
                    trailing: DropdownButton<String>(
                      value: prefs.languageCode,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('English')),
                        DropdownMenuItem(value: 'ar', child: Text('العربية')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          appState.updatePreferences(
                            prefs.copyWith(languageCode: v),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('DATA & ABOUT', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _confirmClearHistory,
              child: const Text('Clear analysis history'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => context.push(AppRoutes.about),
              child: const Text('About RetinAI & Research Limitations'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 2,
        onDestinationSelected: (index) {
          if (index == 0) context.go(AppRoutes.dashboard);
          if (index == 1) context.go(AppRoutes.history);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
