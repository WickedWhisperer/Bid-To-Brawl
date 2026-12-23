# Combat Audio and Flat-Sprite Animation

This guide documents the approved scope for the existing flattened monster PNG artwork. No layered art, skeletal rigs, per-limb pivots, or authored frame sequences are required.

## Combat audio routing

| Event / monster | Approved runtime sample |
|---|---|
| Standard attack wind-up: Pyroclaw and Cinderdart | `attack_02.ogg` |
| Heavy attack wind-up: Cinderdart | `attack_03.ogg` |
| Other attack wind-ups | `attack_01.ogg` |
| Pyroclaw normal vocal / heavy vocal | `monster_01.ogg` / `grunt_02.ogg` |
| Cinderdart normal vocal / heavy vocal | `monster_10.ogg` / `grunt_02.ogg` |
| Tideguard normal vocal / heavy vocal | `monster_03.ogg` / `grunt_01.ogg` |
| Briarhide normal vocal / heavy vocal | `monster_08.ogg` / `grunt_03.ogg` |
| Dreadmonarch normal vocal / heavy vocal | `monster_12.ogg` / `grunt_06.ogg` |
| Luxwing normal vocal / AOE vocal | `monster_05.ogg` / `scream_01.ogg` |
| Vexshade vocal | `monster_05.ogg` |
| Fire-element impact | Cycle through `Fire Spell Impact 1–5.wav` |
| Multi-target attack | `aoe_whoosh.mp3` |
| Status / recharge | Existing burn, stun, shield and recharge cues |

Routing follows the user's manual audition. Dying samples (`die_01/02.ogg`), hurt samples (`hurt_01/02/03.ogg`), and generic punch/plate/metal impacts are not played. There is no generic impact fallback for non-fire elements. Empower remains silent because the pack has no dedicated cue. UI, auction, music and existing stingers are unchanged. Ice impacts remain unused because the game has no Ice element.

## Flat-sprite animation

Each monster remains its existing single PNG, animated with whole-sprite Flame transforms.

- **Idle:** shared breathing / bob / sway profiles by silhouette family: lizards (Pyroclaw and Cinderdart), large monsters (Tideguard, Briarhide and Dreadmonarch), and agile monsters (Luxwing and Vexshade).
- **Single-target attack:** one common anticipation → lunge → hit-stop → return sequence. Heavy attacks use the same animation; only sound, damage presentation and impact strength differ.
- **AOE:** separate cast / release motion with the existing AOE effects and whoosh.
- **Special:** no special animation is exposed until the special-attack mechanic is implemented.

Luxwing retains stronger hover as a small whole-sprite variation. No fake cut-out limbs, layered rig manifest, or complex rigging pipeline is part of the plan.

## Verification gate

Automated tests and Android CI validate code and packaging, but cannot establish subjective audio fit or final visual quality. The mappings are based on the user's listening review. Final sign-off still needs an in-device playthrough for sample loudness, overlap, attack timing, AOE timing, and front-row HUD clearance.
