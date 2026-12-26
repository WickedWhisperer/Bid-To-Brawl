import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Reviewed combat audio routing', () {
    test('lizard attack samples follow the approved assignments', () {
      expect(
        AudioService.attackAssetForMonster('pyroclaw', heavy: false),
        'sfx/attack_02.ogg',
      );
      expect(
        AudioService.attackAssetForMonster('cinderdart', heavy: false),
        'sfx/attack_02.ogg',
      );
      expect(
        AudioService.attackAssetForMonster('cinderdart', heavy: true),
        'sfx/attack_03.ogg',
      );
    });

    test('tank and agile monsters use the shared attack sample', () {
      for (final id in [
        'tideguard',
        'briarhide',
        'luxwing',
        'vexshade',
        'dreadmonarch',
      ]) {
        expect(
          AudioService.attackAssetForMonster(id, heavy: false),
          'sfx/attack_01.ogg',
        );
      }
    });

    test(
      'large monsters and boss use their assigned grunts on heavy attacks',
      () {
        expect(
          AudioService.voiceAssetForMonster(
            'tideguard',
            heavy: true,
            aoe: false,
          ),
          'sfx/grunt_01.ogg',
        );
        expect(
          AudioService.voiceAssetForMonster(
            'briarhide',
            heavy: true,
            aoe: false,
          ),
          'sfx/grunt_03.ogg',
        );
        expect(
          AudioService.voiceAssetForMonster(
            'dreadmonarch',
            heavy: true,
            aoe: false,
          ),
          'sfx/grunt_06.ogg',
        );
      },
    );

    test('lizard grunt and signature voice routing is preserved', () {
      expect(
        AudioService.voiceAssetForMonster('pyroclaw', heavy: false, aoe: false),
        'sfx/monster_01.ogg',
      );
      expect(
        AudioService.voiceAssetForMonster('pyroclaw', heavy: true, aoe: false),
        'sfx/grunt_02.ogg',
      );
      expect(
        AudioService.voiceAssetForMonster(
          'cinderdart',
          heavy: false,
          aoe: false,
        ),
        'sfx/monster_10.ogg',
      );
      expect(
        AudioService.voiceAssetForMonster(
          'cinderdart',
          heavy: true,
          aoe: false,
        ),
        'sfx/grunt_02.ogg',
      );
      expect(
        AudioService.voiceAssetForMonster(
          'dreadmonarch',
          heavy: false,
          aoe: false,
        ),
        'sfx/monster_12.ogg',
      );
    });

    test('agile monsters keep their signature and Luxwing scream', () {
      expect(
        AudioService.voiceAssetForMonster('vexshade', heavy: true, aoe: false),
        'sfx/monster_05.ogg',
      );
      expect(
        AudioService.voiceAssetForMonster('luxwing', heavy: true, aoe: false),
        'sfx/scream_01.ogg',
      );
      expect(
        AudioService.voiceAssetForMonster('luxwing', heavy: false, aoe: true),
        'sfx/scream_01.ogg',
      );
    });
  });
}
