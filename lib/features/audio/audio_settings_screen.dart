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
  double _soundEffectsVolume = Sfx.volume;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = SharedPreferencesAsync();
    try {
      final enabled = await prefs.getBool('sound_effects_enabled') ?? true;
      final volume = (await prefs.getDouble('sound_effects_volume') ?? 1.0)
          .clamp(0.0, 1.0).toDouble();
      Sfx.enabled = enabled;
      Sfx.volume = volume;
      if (!mounted) return;
      setState(() {
        _soundEffectsEnabled = enabled;
        _soundEffectsVolume = volume;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _setSoundEffects(bool enabled) async {
    setState(() => _soundEffectsEnabled = enabled);
    Sfx.enabled = enabled;
    try {
      await SharedPreferencesAsync()
          .setBool('sound_effects_enabled', enabled);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save audio setting.')),
      );
    }
  }

  Future<void> _setVolume(double volume) async {
    final value = volume.clamp(0.0, 1.0);
    setState(() => _soundEffectsVolume = value);
    Sfx.volume = value;
    try {
      await SharedPreferencesAsync()
          .setDouble('sound_effects_volume', value);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save audio volume.')),
      );
    }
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
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tune_rounded),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('Sound effects volume')),
                      Text(
                        '${(_soundEffectsVolume * 100).round()}%',
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _soundEffectsVolume,
                    min: 0,
                    max: 1,
                    divisions: 10,
                    label: '${(_soundEffectsVolume * 100).round()}%',
                    onChanged: _isLoading ? null : _setVolume,
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('MUTED'),
                      Text('MAXIMUM'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SOUND PREVIEWS',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tap a sample to hear how each battle effect sounds at your current volume.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final effect in [
                        (label: 'Hit', file: 'hit.wav'),
                        (label: 'Power Strike', file: 'power_strike.wav'),
                        (label: 'Mend', file: 'mend.wav'),
                        (label: 'Stun', file: 'stun.wav'),
                        (label: 'Guard', file: 'guard.wav'),
                        (label: 'Knockout', file: 'ko.wav'),
                      ])
                        OutlinedButton.icon(
                          onPressed: _isLoading ||
                                  !_soundEffectsEnabled ||
                                  _soundEffectsVolume <= 0
                              ? null
                              : () => Sfx.play(effect.file),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text(effect.label),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('Loading audio settings...')),
            ),
        ],
      ),
    );
  }
}
