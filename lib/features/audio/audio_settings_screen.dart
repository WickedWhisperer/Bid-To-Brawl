import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../battle/sfx.dart';

class AudioSettingsScreen extends StatefulWidget {
  const AudioSettingsScreen({super.key});

  @override
  State<AudioSettingsScreen> createState() => _AudioSettingsScreenState();
}

class _AudioSettingsScreenState extends State<AudioSettingsScreen> {
  bool _soundEffectsEnabled = Sfx.enabled;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = SharedPreferencesAsync();
    final enabled = await prefs.getBool('sound_effects_enabled') ?? true;
    Sfx.enabled = enabled;
    if (!mounted) return;
    setState(() {
      _soundEffectsEnabled = enabled;
      _isLoading = false;
    });
  }

  Future<void> _setSoundEffects(bool enabled) async {
    setState(() => _soundEffectsEnabled = enabled);
    Sfx.enabled = enabled;
    await SharedPreferencesAsync().setBool('sound_effects_enabled', enabled);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('AUDIO SETTINGS')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.secondary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.graphic_eq_rounded, color: colors.secondary, size: 34),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('THE ARENA SOUNDS'),
                      SizedBox(height: 5),
                      Text(
                        'Control the battle sound effects on this device.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              value: _soundEffectsEnabled,
              onChanged: _isLoading ? null : _setSoundEffects,
              secondary: Icon(
                _soundEffectsEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
              ),
              title: const Text('Battle sound effects'),
              subtitle: Text(
                _soundEffectsEnabled
                    ? 'Hits, abilities, guards and knockouts are enabled.'
                    : 'All battle sound effects are muted.',
              ),
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
