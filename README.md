# Phlatphlormer

A lush 2D platformer prototype in Godot 4.7. All the art is generated in code: there are no image files.

Run it with `godot --path .`, or open the folder in the editor and press F5.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | A/D, Left/Right | Left stick, D-pad |
| Jump (hold to glide or jetpack) | Space, W, Z, K | A |
| Attack (aims at the cursor) | J, X, left click | X (aim with right stick) |
| Ability | Right click, Shift, L | RB |
| Play as the other party member | Tab, Q | LB |
| Companion wait / follow | F | B |
| Recruit companion | E, C | Y |
| Drop through a ledge | Down + Jump | |
| Ivy: reel in / out while swinging | Up / Down arrows, mouse wheel | Left stick |
| Restart / Pause / Help / Half resolution / Full screen | R / Esc / F1 / F2 / F11 | Back / Start |
| Sound: all on / music off / all off | M | |

On a touchscreen, on-screen controls appear at the first touch (`scripts/touch_controls.gd`):
- **Move**: put a thumb anywhere on the left half of the screen and slide it. Push up to aim up, and push down to drop through ledges.
- **Jump**, **Hit**, **Skill**, **Use** (recruit), **Swap** and **Stay** buttons sit on the right.
- **Aiming**: drag Hit or Skill to aim. Skill fires when you let go.
- **Full** and **Pause** (II) are at the top right. Pause opens restart, sound, half resolution, full screen and help.
- **Phones**: on a small screen (under 600 CSS pixels on its short side) the game is laid out at 854×480 instead of 1280×720, so signs, text and buttons come out bigger.
- Pressing a key or a gamepad button hides the touch controls again.

## Companions

You always have Boxy, plus one companion at a time. Recruiting a new companion leaves the old one waiting where the new one stood, so you can swap back later. **Tab** switches who you control, and the other one follows you and fights.

When you play as a companion, the ability key uses their ability. When you play as Boxy, it orders the companion to use theirs at the cursor.

| Companion | Trait | Ability |
|---|---|---|
| Pip | Tiny: fits through 32px gaps, fast, high jumps | **Zip**: a dash toward the aim that clobbers mobs (one per airtime) |
| Ivy | A vine whose body is a verlet rope | **Tendril**: swing from terrain (even from the ground), or yank crates, mobs and pickups to her. Jumping in mid-air also latches on. |
| Bruno | Heavy: counts triple on pressure plates | **Ground Pound**: leaps toward the aim (up to ~260px) and slams down, launching mobs and props and smashing cracked rubble |
| Mossy | Slowly heals party members nearby | **Bloom**: grows a bounce mushroom where you aim (max 2). Works on mobs and crates too. |

Team moves:
- **Team boost**: press jump while you're above your companion's head to bounce off it.
- **Wait**: press F to park your companion. They hold the spot and fight from there, for example standing on a pressure plate.

## Power-ups

The **Power-ups** panel at the top right always shows what the party has. Anything new pops up as a big card explaining what it does.

- **Flight** (Double Jump, then Leaf Glider, then Jetpack) is shared by everyone. Heroes wear it: little wings, a leaf on the back, or a jetpack.
- **Relics** each power up one hero, but only while that hero is in the party. A buffed hero has a gem circling them.

| Relic | Hero | Effect | Where |
|---|---|---|---|
| Captain's Whistle | Boxy | Hits 50% harder; companions recharge twice as fast when Boxy gives the order | End of the meadow |
| Swift Feather | Pip | Two Zips before landing, and longer Zips | On the hill by the seesaw |
| Thornwhip Sap | Ivy | Tendril reaches 50% further and hits four times as hard | Above the forest rope bridge |
| Stone Heart | Bruno | Ground Pound twice as wide, recharges twice as fast | Canyon floor, past the chimney |
| Glow Spores | Mossy | 3 bouncier, glowing mushrooms; heals twice as fast | On the first sky island |

## Secrets

Eight Golden Acorns are hidden behind:
- a Pip-sized tunnel;
- a team-boost ledge;
- Bruno-only rubble;
- a hut gated by a pressure plate;
- a HEAVY plate (Bruno, or a companion plus crates);
- a high island (Mossy's mushroom or Ivy's swing);
- and more.

## Look

- **Terrain** is drawn by `shaders/terrain.gdshader`, using the scene's signed distance field: topsoil grading into clay, embedded stones and boulders, moss on top, roots, and shadow deep inside and under overhangs.
- **Plants** are painted once into meshes by `scripts/flora.gd`: branching trees with bark, moss and ivy, bushes, ferns, two rows of grass, wildflowers, toadstools and hanging vines. They sway in a wind shader.
- **Lighting** (`scripts/lighting.gd`) changes by area: a sunny meadow, a dark forest, a dusky canyon and a gloomy arena. The sun casts real shadows from the terrain. Pickups, checkpoint lanterns, glowing mushrooms, fireflies, shots and the jetpack all give off light, and heroes carry a faint glow in the dark.
- Water refracts what's behind it. There are light shafts, ambient occlusion around the terrain, and hazy groves in the background.

## Sound

There are no audio files: every sound is synthesised in code.

- **Effects** (`scripts/sound_bank.gd`): footsteps, jumps, landings, swings, hits, pickups, abilities, mobs, the boss, and more.
- **Ambience**: birdsong, wind, crickets and owls, and the arena's drone. It follows the area you're in, like the lighting, and there's more echo in the canyon and the arena.
- **Music** (`scripts/music.gd`): a gentle exploring theme, a boss theme, and a victory fanfare.
- **First launch**: rendering everything takes about 10 s in the background. The game starts straight away, and the music fades in once it's ready. The result is cached in `user://sound_cache` and rebuilt only when those scripts change.
- **Baked copy**: `sound_cache/` in the project is a baked copy that exports ship with, so the web build doesn't have to render anything. After changing a sound, rebake with `godot --headless -s tools/bake_sounds.gd`. Until you do, the editor ignores the stale bake and renders as before.
- **M** cycles between sound on, music off, and all sound off.

## Everything else

- **Movement**: running on flat ground builds speed up to a sprint. Hitting a wall at speed runs you up it. You can wall-jump and wall-slide, and there's coyote time and jump buffering.
- **Flight upgrades**: Double Jump, then Leaf Glider, then Jetpack.
- **Gear**: gets better tier by tier through the level. A hero only takes gear that beats what they have, and drops the old item for the other party member.
- **Physics**: crates, a boulder, a seesaw, a rope bridge, and ragdolls for everything that dies.
- **Mobs**: stand-ins (slime, hopper, bat, spitter) and the Bramble King boss.

## Web build (iPad, or any browser)

`export_presets.cfg` has a single-threaded **Web** preset, so it needs no special server headers. It uses the 4.7.2 web export templates.

To build:
1. `godot --headless -s tools/bake_sounds.gd`, if the sound changed.
2. `godot --headless --export-release Web build/web/index.html`
3. `cd build/web && zip ../phlatphlormer-web.zip *`

To share it on itch.io:
- Create a new project with **Kind: HTML** and upload the zip.
- Tick **This file will be played in the browser**.
- Set the viewport to 1280×720, with **Mobile friendly** and **Fullscreen button** on.
- Leave it as a draft or restricted page and share the secret link.

Play in landscape:
- **Full** goes full screen on Android and iPad, and on Android it also locks landscape.
- An iPhone has no full screen for web pages, so use Share → "Add to Home Screen" instead.

**Sound in the browser**: browsers only allow sound to start from a gesture, and a touch only counts when the finger lifts. A small script in the preset's `html/head_include` resumes the audio then.

To test locally, run `python3 -m http.server` in `build/web`.

**GitHub Pages**: `tools/deploy_web.sh` exports the build and force-pushes it to the `gh-pages` branch, which is served at https://danwills.github.io/phlatphlormer/.

## Layout

- `scripts/level.gd`: the level, built in code section by section.
- `scripts/hero.gd`: hero movement, combat, abilities and follower AI.
- `scripts/vine.gd`: Ivy, which extends `Hero`.
- `scripts/mobs/`: the `Mob` base class, the mobs and the boss.
- `scripts/game.gd`: autoload holding the input map, the data tables, party state and aiming.
- `scripts/plate.gd`, `gate.gd`, `rubble.gd`, `mushroom.gd`: puzzle pieces.
- `scripts/paint.gd`, `flora.gd`, `terrain_art.gd`, `art.gd`, `lighting.gd`, `shaders/`: the art.
- `scripts/audio.gd` (autoload), `synth.gd`, `sound_bank.gd`, `music.gd`: the sound.
- `scripts/touch_controls.gd`: the on-screen controls for touchscreens.
- `tools/bake_sounds.gd`: bakes the sound into `sound_cache/` for exports.
