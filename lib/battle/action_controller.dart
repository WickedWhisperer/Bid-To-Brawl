import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';

abstract interface class ActionController {
  BattleAction chooseAction(BattleEngine engine);
}
