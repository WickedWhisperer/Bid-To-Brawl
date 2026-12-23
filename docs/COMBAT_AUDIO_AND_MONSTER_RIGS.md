# Combat audio and flat-sprite animation

## Animation direction

Bid-To-Brawl uses one flattened PNG per monster. Keep the presentation lightweight and consistent with the broad Monster Legends feel: a looping idle pose, a quick anticipation/lunge for single-target attacks, and a distinct lift/glow for AOE attacks. No layered rigs, limb pivots, skeletal animation, or per-monster frame sequences.

Three shared motion families:

- **Lizard:** Pyroclaw and Cinderdart.
- **Tank / large:** Tideguard, Briarhide, and Dreadmonarch.
- **Agile / flying:** Luxwing and Vexshade, with a more pronounced hover and attack arc.

Each family shares the same idle, single-target, and AOE timing. Differences come from the silhouette artwork and the agile family's stronger hover/swoop, not separate animation systems.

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