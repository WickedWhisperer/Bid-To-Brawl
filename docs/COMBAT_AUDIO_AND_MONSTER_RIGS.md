# Combat audio and flat-sprite animation

## Animation direction

Bid-To-Brawl uses one flattened PNG per monster. Keep the presentation lightweight and consistent with the broad Monster Legends feel: a looping idle pose, a quick anticipation/lunge for single-target attacks, and a distinct lift/glow for AOE attacks. No layered rigs, limb pivots, skeletal animation, or per-monster frame sequences.

Three shared motion families:

- **Lizard:** Pyroclaw and Cinderdart.
- **Tank / large:** Tideguard, Briarhide, and Dreadmonarch.
- **Agile / flying:** Luxwing and Vexshade, with a more pronounced hover and attack arc.

Each family shares its timing and reaction profile. The idle loop layers a slow breath with a restrained weight shift. Single-target attacks use a clearly visible anticipation, a stronger forward lunge, a readable impact hold, and a return. Heavy attacks exaggerate the same motion instead of introducing a separate rig. The latest tuning increases lunge travel, arc, and squash/stretch while keeping the animation short.

AOE remains a stationary four-beat action: brace/compress, family-shaped rise, release/impact pulse, and recovery. The release lift and ground pulse are tuned to read more clearly without moving the caster across the arena. Tanks stay grounded and hit with weight; lizards use a quicker balanced release; agile flyers rise higher and settle lightly.

Hit reactions now have a contact squash before directional knockback and recovery. Heavy hits increase the recoil and stagger. Tank reactions absorb more of the hit with less travel; agile monsters lift and travel farther. The impact callback is synchronized with the AOE release so target reactions and damage feedback begin together.

All motion still uses the existing flat PNG, foot anchor, and whole-sprite transforms. No layered rigs, limb pivots, skeletal animation, or per-monster frame sequences.

## Reviewed combat audio

- Pyroclaw: Attack 2; signature Monster 01; heavy grunt 2.
- Cinderdart: Attack 2 normally, Attack 3 for heavy attacks; signature Monster 10; heavy grunt 2.
- Tideguard: Attack 1; signature Monster 03; heavy grunt 1.
- Briarhide: Attack 1; signature Monster 08; heavy grunt 3.
- Luxwing: Attack 1; signature Monster 05; scream for heavy/AOE attacks.
- Vexshade: Attack 1; signature Monster 05.
- Dreadmonarch: tank Attack 1; signature Monster 12; heavy grunt 6.

Combat attack, vocal, and approved fire-impact sounds are preloaded into reusable Flame audio pools. This avoids creating and disposing an AudioPlayer during a battle event, including after stage transitions. AOE attacks receive both the monster attack cue and the AOE whoosh. Fire spell impacts remain exclusive to Pyroclaw/Cinderdart fire moves.

UI hover, click, and locked sounds are suppressed while a battle screen is active. Status, recharge, monster, and battle sounds remain enabled.

## Manual QA still required

Automated tests verify routing and shared animation profiles. Final sound balance, timing, and animation feel still require an on-device playthrough across stages 1–4 and the boss fight.

## Rare special attacks

Every monster has one separate special move in the game data. It appears as a fifth, visually distinct skill card and costs no stamina. At the start of each eligible turn, the battle engine makes one availability roll: 3% for ordinary monsters and 12% for Dreadmonarch. The opportunity is limited to that turn and is cleared after any action, including Charge. Specials are available to player-controlled monsters, AI opponents, and the final boss. The AI considers a special whenever its turn's roll succeeds.
