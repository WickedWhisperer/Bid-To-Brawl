# Free asset shortlist for Bid To Brawl

Research checked 10 December 2026. The game currently uses original illustrated monster portraits and six existing WAV effects. These recommendations are optional additions; do not replace the eight original character designs with mismatched art.

## Characters and visual effects

- [Kenney asset library](https://kenney.nl/assets) — Kenney states that assets on its asset pages are CC0 and may be used commercially without attribution. Best fit: small supporting effects, arena props, icons and UI details. Its clean, friendly art style is closer to the current cartoon presentation than realistic fantasy packs. Check the individual pack page and retain its included license file.
- [Kenney Roguelike Characters](https://kenney.nl/assets/roguelike-characters) — 450 CC0 character sprites, but they are small 16px-grid, front-facing sprites without walk cycles. Useful for a separate pixel-art mode or tiny NPCs; not a good direct replacement for the current large illustrated monsters.
- [KayKit Adventurers Character Pack](https://kaylousberg.itch.io/kaykit-adventurers) — the free tier contains five rigged, animated low-poly 3D characters and 25+ accessories under CC0. The style and 3D format do not match this 2D illustrated game, so it is a better reference for a possible future 3D prototype than a direct import. The [creator's license file](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/blob/main/LICENSE.txt) confirms CC0.

## Sound effects

- [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) — CC0, good candidate for punch, thud and heavy-hit layers.
- [Kenney RPG Audio](https://kenney.nl/assets/rpg-audio) — CC0, 50 RPG weapon/footstep/foley clips; useful for movement and melee layers.
- [Kenney UI Audio](https://kenney.nl/assets/ui-audio) — CC0, suitable for menu, bid confirmation and selection feedback.
- [Kenney Sci-fi Sounds](https://kenney.nl/assets/sci-fi-sounds) — CC0, useful selectively for Hexline's arcane/portal identity, not as the main sound palette.
- [Freesound](https://freesound.org/) — filter each download to CC0 if no attribution is desired. Licenses vary by individual recording; avoid CC BY-NC for a game that may later be distributed commercially.

## Actual battle soundtrack candidates

1. **[Hope (Orchestral Battle Music) — MintoDog](https://opengameart.org/content/hopeorchestral-battle-music)** — CC0, loopable OGG/FLAC, brighter orchestral fantasy tone. Best first audition for the current colourful monster roster; the original page explicitly describes it as loopable orchestral battle music and offers a 2.2 MB OGG.
2. **[Determined Pursuit — Emma_MA](https://opengameart.org/content/determined-pursuit-epic-orchestra-loop)** — CC0/public domain, loopable, orchestral strings and horns with driving drums. Stronger, more urgent option if the arena should feel more intense.
3. **[Heartfelt Battle — request](https://opengameart.org/content/heartfelt-battle-loopable-fantasy-stringspianohorn)** — CC0, loopable intro/loop/outro OGG files, strings/piano/horn. A more emotional, cinematic option.
4. **[Fairy Battles — MintoDog](https://opengameart.org/content/fairy-battles)** — CC0 and loopable, but its fairy/synth character may suit Glasswing better than the whole game.

**Recommendation:** audition Hope first as the main battle loop; use Determined Pursuit as the higher-intensity alternate. Keep the existing SFX until replacement clips are auditioned in-game and balanced. A short, original menu theme can be added later so the menu and arena have distinct musical identities.

## License and integration rules

- CC0 means the creator waives rights as far as the license allows; keep source URLs and copies of license/credit files in the repository anyway.
- Never treat a site's “free download” label as a license. Verify the exact asset page and the license shipped with the downloaded file.
- Do not import assets from a pack wholesale. Select clips/art that match the current hand-painted cartoon style, trim silence, normalize volume and test looping/fades.
- Soundtrack files are not bundled by this research-only shortlist. Preview and download from the original creator page, then add the exact file and its license record before wiring it into Flame Audio.
