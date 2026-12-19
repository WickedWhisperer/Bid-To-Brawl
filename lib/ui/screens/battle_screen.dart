import 'dart:async';
import 'package:bid_to_brawl/battle/ai_controller.dart';
import 'package:bid_to_brawl/battle/battle_engine.dart';
import 'package:bid_to_brawl/battle/battle_event.dart';
import 'package:bid_to_brawl/battle/battle_unit.dart';
import 'package:bid_to_brawl/core/audio_service.dart';
import 'package:bid_to_brawl/core/settings_store.dart';
import 'package:bid_to_brawl/data/models/move_def.dart';
import 'package:bid_to_brawl/data/models/status_type.dart';
import 'package:bid_to_brawl/data/repositories/game_data.dart';
import 'package:bid_to_brawl/game/bid_to_brawl_game.dart';
import 'package:bid_to_brawl/ui/overlays/battle_hud_overlay.dart';
import 'package:bid_to_brawl/ui/overlays/pause_settings_overlay.dart';
import 'package:bid_to_brawl/ui/overlays/unit_bars_overlay.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class BattleScreen extends StatefulWidget {
 const BattleScreen({super.key,required this.engine,required this.gameData,required this.settingsStore,required this.audioService,required this.backgroundId,this.arenaTintColor,required this.stageLabel,this.isLocalPvp=false,this.isBossStage=false,this.onBattleFinished,this.onExitToMenu});
 final BattleEngine engine;final GameData gameData;final SettingsStore settingsStore;final AudioService audioService;final String backgroundId;final Color? arenaTintColor;final String stageLabel;final bool isLocalPvp,isBossStage;final void Function(BattleEnded event,{required bool forfeited,required List<BattleUnit> finalUnits})? onBattleFinished;final VoidCallback? onExitToMenu;
 @override State<BattleScreen> createState()=>_BattleScreenState();
}
class _BattleScreenState extends State<BattleScreen> with WidgetsBindingObserver {
 late final BidToBrawlGame game; late Map<String,DisplayUnitSnapshot> snapshots;
 int? targetSkill; Set<String> validTargets={}; double speed=1;bool auto=false,paused=false,ended=false;String? banner;int _generation=0;bool _started=false;
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);snapshots=_capture();game=BidToBrawlGame(backgroundId:widget.backgroundId,arenaTintColor:widget.arenaTintColor,initialUnits:widget.engine.units,audioService:widget.audioService,onUnitTapped:_onUnitTap,onSkillBannerChanged:(n,e,s){if(mounted)setState(()=>banner=n==null?null:'${e!.label.toUpperCase()}  $n  ${s??''}');},onVisualStateDirty:(_)=>_refresh(),onBattleEnded:_finish);unawaited(widget.audioService.playMusic(widget.isBossStage?MusicTrack.boss:MusicTrack.battle));WidgetsBinding.instance.addPostFrameCallback((_)=>_start());}
 Map<String,DisplayUnitSnapshot> _capture()=>Map.unmodifiable({for(final u in widget.engine.units)u.instanceId:DisplayUnitSnapshot.fromUnit(u)});
 void _refresh(){if(mounted)setState(()=>snapshots=_capture());}
 @override void didChangeAppLifecycleState(AppLifecycleState state){if(state==AppLifecycleState.resumed)unawaited(widget.audioService.resumeFromLifecycle());else unawaited(widget.audioService.pauseForLifecycle());}
 @override Widget build(BuildContext context)=>PopScope(canPop:false,onPopInvokedWithResult:(didPop,result){if(!didPop)_pause();},child:Scaffold(body:Stack(fit:StackFit.expand,children:[GameWidget(game:game),UnitBarsOverlay(game:game,engine:widget.engine,snapshots:snapshots,validTargetIds:validTargets,previewMove:targetSkill),BattleHudOverlay(engine:widget.engine,gameData:widget.gameData,audioService:widget.audioService,stageLabel:widget.stageLabel,isLocalPvp:widget.isLocalPvp,auto:auto,animSpeed:speed,isAnimating:game.isAnimatingNotifier.value,targetingIndex:targetSkill,activeSkillBanner:banner,onSpeed:(v){speed=v;game.setAnimSpeed(v);setState((){});},onAuto:(v){setState(()=>auto=v);_driveTurn();},onPause:_pause,onExit:_confirmForfeit,onSkill:_selectSkill,onCharge:()=>_execute(BattleAction.recharge())),if(paused)PauseSettingsOverlay(settingsStore:widget.settingsStore,audioService:widget.audioService,onResume:()=>setState(()=>paused=false),onForfeit:_confirmForfeit,onInstantWin:()=>_finish(const BattleEnded(0,0,0,3))),if(ended&&widget.onBattleFinished==null)_resultCard()])));
 Future<void> _start() async {if(_started)return;_started=true;await Future<void>.delayed(const Duration(milliseconds:100));if(!mounted)return;await _play(widget.engine.startBattle());}
 Future<void> _play(List<BattleEvent> events)async{await game.playEvents(events);if(!mounted)return;_refresh();_driveTurn();}
 void _driveTurn(){if(!mounted||ended||paused||game.isAnimatingNotifier.value)return;final unit=widget.engine.currentUnit;if(unit==null)return;final ai=widget.isLocalPvp?auto&&unit.team==0:unit.team==1||auto;if(ai){final gen=++_generation;Future<void>.delayed(Duration(milliseconds:(450/speed).round()),(){if(!mounted||gen!=_generation||paused)return;_execute(AIController().chooseAction(widget.engine));});}}
 void _selectSkill(int index){final u=widget.engine.currentUnit;if(u==null||(!widget.isLocalPvp&&u.team==1)||(widget.isLocalPvp&&auto&&u.team==0)||game.isAnimatingNotifier.value)return;if(targetSkill==index){_cancelTarget();return;}if(!widget.engine.isSkillUsable(index)){widget.audioService.playSfx(SfxId.uiLocked);return;}final move=widget.gameData.getMovesForMonster(u.monsterDef)[index];final targets=widget.engine.getValidTargets(index);final all=targets.expand((e)=>e).toList();if(move.targetType==TargetType.self||move.targetType==TargetType.allEnemies||move.targetType==TargetType.allAllies||all.length<=1){_execute(BattleAction.skill(index,targets.first));return;}setState((){targetSkill=index;validTargets=all.toSet();});game.highlightValidTargets(all);}
 void _onUnitTap(String id){final i=targetSkill;if(i==null||!validTargets.contains(id))return;final lists=widget.engine.getValidTargets(i);final target=lists.firstWhere((l)=>l.contains(id),orElse:()=>[id]);_cancelTarget();_execute(BattleAction.skill(i,target));}
 void _cancelTarget(){setState((){targetSkill=null;validTargets={};});game.clearHighlights();}
 Future<void> _execute(BattleAction action)async{if(ended)return;_generation++;_cancelTarget();final events=widget.engine.submitAction(action);await _play(events);}
 Future<void> _pause()async{if(ended)return;setState(()=>paused=true);}
 Future<void> _confirmForfeit()async{setState(()=>paused=false);final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:const Color(0xff1b2236),title:const Text('FORFEIT BATTLE?',style:TextStyle(color:Colors.white)),content:const Text('Leave this battle now?',style:TextStyle(color:Colors.white70)),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('CANCEL')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('FORFEIT'))]));if(ok==true){final e=BattleEnded(1,0,widget.engine.totalPlayerDamage,0);_finish(e,forfeited:true);}}
 void _finish(BattleEnded e,{bool forfeited=false}){if(ended)return;ended=true;_generation++;_refresh();widget.onBattleFinished?.call(e,forfeited:forfeited,finalUnits:widget.engine.units);if(mounted)setState((){});}
 Widget _resultCard()=>Center(child:Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:const Color(0xff1b2236),border:Border.all(color:const Color(0xffd8c79b),width:3),borderRadius:BorderRadius.circular(20)),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(widget.engine.winnerTeam==0?'VICTORY':'DEFEAT',style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.bold)),Text('Turns ${widget.engine.turnsTaken} · Damage ${widget.engine.totalPlayerDamage}',style:const TextStyle(color:Colors.white70)),const SizedBox(height:12),ElevatedButton(onPressed:widget.onExitToMenu??()=>Navigator.of(context).maybePop(),child:const Text(widget.onExitToMenu==null?'CLOSE':'MENU'))]));
 @override void dispose(){WidgetsBinding.instance.removeObserver(this);_generation++;game.abortPlayback();game.dispose();super.dispose();}
}
