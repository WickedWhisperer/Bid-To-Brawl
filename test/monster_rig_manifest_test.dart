import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('layered rig manifest covers the complete current monster roster', () async {
    final raw = await rootBundle.loadString(
      'assets/data/monster_rig_manifest.json',
    );
    final manifest = jsonDecode(raw) as Map<String, dynamic>;
    final monsters = manifest['monsters'] as List<dynamic>;
    final ids = monsters
        .map((entry) => (entry as Map<String, dynamic>)['id'] as String)
        .toSet();

    expect(
      ids,
      containsAll([
        'pyroclaw',
        'tideguard',
        'briarhide',
        'luxwing',
        'vexshade',
        'cinderdart',
        'dreadmonarch',
      ]),
    );
    expect(manifest['canvas'], [512, 512]);
    expect(manifest['clips'], contains('idle'));
    expect(
      (manifest['clips'] as Map<String, dynamic>).keys,
      containsAll([
        'idle',
        'normal_attack',
        'heavy_attack',
        'aoe_attack',
        'special',
        'hurt',
        'defeat',
        'victory',
      ]),
    );
    for (final entry in monsters.cast<Map<String, dynamic>>()) {
      expect(entry['status'], 'awaiting_layered_art');
      expect(entry['parts'], isNotEmpty);
      expect(entry['sourceSprite'], startsWith('assets/images/monsters/'));
    }
  });
}
