# Combat Audio and Monster Animation Asset Plan

This document records the current combat-audio routing and the production contract for replacing the single-image monster art with articulated parts. It deliberately distinguishes implemented routing from audio that still needs human audition.

## Combat audio routing

| Purpose | Current assets | Runtime assignment |
|---|---|---|
| Normal attack wind-up | `attack_01.ogg`, `attack_03.ogg` | `attackWhoosh` |
| Heavy attack wind-up | `attack_02.ogg`, `attack_03.ogg` | `attackHeavyWhoosh` |
| Multi-target attack | `aoe_whoosh.mp3` | `aoeWhoosh` |
| Fire impact | Fire Spell Impact 1–5.wav | `fireImpact` |
| Water impact | Water Spell Impact 1–5.wav | `waterImpact` |
| Light impact | Lightning Spell Impact 1–5.wav | `electricImpact` |
| Generic/nature/dark impact | `impactPunch_medium_000/003.ogg` | `hitNormal` |
| Weak hit | `impactPunch_heavy_001/003.ogg` | `hitWeak` |
| Resisted/armoured hit | `impactPlate_heavy_000.ogg`, `impactMetal_heavy_000.ogg` | `hitResist` |
| Hurt vocalisation | `hurt_01/02/03.ogg` | `monsterHurt` |
| Defeat vocalisation | `grunt_01/02/03/06.ogg`, `roar_01/03.ogg` | `monsterKo` |
| Burn / stun / shield | `status_burn.mp3`, `status_stun.mp3`, `status_shield.mp3` | Existing status IDs |
| Recharge | `recharge.mp3` | `recharge` |

### Non-combat sounds preserved

- UI: `ui_hover.mp3`, `ui_click.mp3`, and `ui_locked.mp3` remain unchanged.
- Auction: `bid_place.mp3`, `bid_pass.mp3`, and `gavel_slam.mp3` remain unchanged.
- Music tracks and victory/defeat stingers are outside the monster-combat remap and remain unchanged.

### Deliberately unassigned

- `Ice Spell Impact 1–5.wav`: there is no Ice element in the current game. Do not introduce a new element just to use these files.
- `roar_02/04/05.ogg`, `scream_01.ogg`, and `monster_01/03/05/08/10/12.ogg`: retain for a later audition and per-monster voice assignment. Their filenames alone do not establish which creature or event they suit.
- `die_01/02.ogg`: not used for defeat because the existing death cue was reported as unsuitable.
- Empower has no dedicated sound in the current asset pack; it remains silent rather than reusing the shield cue.
- `turn_ping.mp3` has been removed. Turn changes are communicated visually by the active-unit ring and HUD, not by a recurring ping.

### Audition and mix gate

The repository connector exposes the audio files and their metadata, but this workflow cannot reliably listen to them. Therefore no claim is made here that a particular sample has been subjectively approved. Before final audio sign-off, audition every candidate in context and record: perceived event fit, duration, peak/loudness, clipping, tail/reverb, loop points, and whether it masks music or another simultaneous cue. Test on an Android device at low, medium, and high SFX volume. Preserve the current UI sounds unless device testing reveals a concrete problem.

Randomized multi-sample pools now avoid choosing the same file twice in a row for the same SFX ID. The current asset pack has no clearly identified dedicated Nature or Dark impact bank. The generic punch fallback is temporary; a future dedicated nature/wood and dark/void impact set would make those elements read more distinctly. Light currently uses the Lightning bank as its closest existing match.

## Articulation pipeline

### Source-art constraints

All seven current monsters are single 512×512 transparent PNG illustrations. They are polished full-body illustrations, but limbs, heads, wings, tails, and costume details overlap in the flattened artwork. Rotating a polygon cut-out from the existing PNG would leave holes, duplicate pixels, or visible seams. Do not ship that as fake articulation.

The next art pass should produce **layered cut-outs** aligned to the same 512×512 canvas. Keep each layer's original canvas dimensions and transparent padding; do not tightly crop individual parts unless the manifest also records the crop offset. Keep outlines, highlights, and shadows with the part they belong to so the thick ink style remains consistent.

### Required layer naming

Use lowercase snake_case PNG filenames under `assets/images/monster_parts/<monster_id>/`.

- `body.png`: torso / central body mass.
- `head.png`: head, jaw, face, and attached neck plates.
- `arm_back_upper.png`, `arm_back_lower.png`, `arm_back_hand.png`.
- `arm_front_upper.png`, `arm_front_lower.png`, `arm_front_hand.png`.
- `leg_back_upper.png`, `leg_back_lower.png`, `leg_back_foot.png`.
- `leg_front_upper.png`, `leg_front_lower.png`, `leg_front_foot.png`.
- `wing_back.png`, `wing_front.png` (split into upper/lower segments if the design needs folding).
- `tail.png`, `tail_tip.png`, `cape_back.png`, `cape_front.png`, `weapon.png`, and decorative parts only where present.

Every part must be exported in the same neutral pose and same canvas alignment. For a missing/unused body part, omit it rather than creating a blank image. The original full-body PNG remains the fallback until a complete rig for that monster is present.

### Character-specific separation checklist

| Monster | Priority parts to separate |
|---|---|
| Pyroclaw | head/jaw and neck; front and rear legs; near/far forelimbs and claws; segmented tail and flame tip |
| Tideguard | head; torso; near/far upper arms, forearms and fists; near/far legs and feet; dorsal fins and coral ornaments |
| Briarhide | head and antlers; torso; near/far upper arms and fists; near/far legs and feet; large leaf clusters as separate secondary motion |
| Luxwing | head; torso; left/right wings (at least upper wing and feather fan); tail feathers; feet |
| Vexshade | hood/head; torso/cloak core; near/far arms and hands; crown; rear shadow tendrils and front cloak tails |
| Cinderdart | head/jaw; torso; four independently pivoted legs; segmented tail and flame tip |
| Dreadmonarch | head, jaw and horns; torso; near/far arms and fists; cape panels; legs; crown and large armour ornaments |

### Pivot and draw-order rules

A rig manifest must store each part's pivot in normalized canvas coordinates (0–1), plus its draw order. Pivots belong at real joints: shoulder, elbow, wrist, hip, knee, ankle, wing root, neck, tail base. Use back-to-front draw order so far-side limbs sit behind the torso and near-side limbs sit in front. Keep the body/root transform separate from joint transforms. All animation must preserve the actor's existing foot anchor and battle hitboxes.

### Animation clips to author

Author a separate clip per part where it moves; static body layers can be reused. Initial target frame counts at 10–12 fps:

| Clip | Frames | Main motion |
|---|---:|---|
| idle | 8 | breathing, eye blink, subtle secondary-part motion |
| normal_attack | 8 | anticipation, quick strike, recovery |
| heavy_attack | 10 | longer wind-up, committed strike, impact hold, recovery |
| aoe_attack | 10 | broad body/wing/arm sweep with a readable release |
| special | 12 | unique signature pose, charge, release, recovery |
| hurt | 6 | joint recoil and stagger |
| defeat | 8 | collapse / fall, then hold final pose |
| victory | 8 | lift, pose, settle |

Use a consistent frame canvas, transparent background, stable registration, and no baked-in ground shadow (the game renders the shadow). Keep the existing thick dark outline and two-tone cel shading. Avoid changing the silhouette between adjacent frames except where the limb is actually moving.

### Integration gate

A monster is considered rig-ready only when all required parts exist, the manifest validates, all clips can be loaded, and the actor can fall back to its original PNG if a part or clip is missing. Integrate and visually tune one representative rig first (Luxwing for wings), then a quadruped (Pyroclaw or Cinderdart), then the remaining roster and Dreadmonarch. Check both facing directions, mobile landscape scale, front-row HUD clearance, hit target alignment, and boss/minion overlap before enabling a rig by default.
