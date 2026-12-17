# Mga Alamat ng Dilim: M2 on top of the M1 core loop

Godot 4 project, milestone M1. Builds on M0 (data, seeded RNG, hero, logger) and adds the
core loop: **kill → Sinag drops → pick up → level up → choose an upgrade → repeat → die → retry**.

## Requirements
- Godot **4.3 or newer** (standard build, no .NET). Latest stable is fine.
- Git and [Git LFS](https://git-lfs.com) (`git lfs install` once per machine)

## Quick start
1. Open `project.godot` in Godot and let the first import finish.
2. Press **F5**. Output should show `[DataRegistry] loaded 9 data files, 0 problems`.
3. Pick a hero (**1 / 2 / 3**, click, or gamepad), then move with **WASD / arrows / gamepad stick**.
   Weapons fire automatically.
4. Kill red Tiyanak, walk over the teal Sinag shards, and pick upgrades on level-up
   (**1 / 2 / 3**, click, or gamepad). Try taking **Asin** (orbiting salt) as a second weapon.
5. When you die: **R** retries the same seed and hero, **N** starts a new run.

**Fixed seed:** `godot --path . -- --seed=12345` (in the editor: Project Settings → Run → Main Run Args → `-- --seed=12345`).
Run logs go to `user://run_logs/`, and test runs (testing flags or `--save-test`) to `user://run_logs_test/` (Editor: **Project → Open User Data Folder**).

## Run the tests
```
godot --headless --import                                 # once, registers class_name scripts
godot --headless --script res://tests/run_tests.gd
```
| Suite | What it checks |
|---|---|
| `test_rng_determinism` | same seed gives the same sequence; streams are independent; seed derivation is pinned |
| `test_data_validation` | shipped data is valid; the validator catches bad ids, missing references, duplicates |
| `test_conventions` | files and folders are lowercase snake_case |
| `test_run_state` | XP curve values, level-up rules, multi-level pickups, passive stacking |
| `test_level_up_pool` | 3 unique options, no maxed items, slot cap, reproducible from a seed, heal fallback |
| `test_spawn_planner` | spawn rate follows the curve, alive cap respected, quiet outside wave windows |
| `test_weapon_math` | damage and projectile-count scaling per level |
| `test_enemy_motion` | the Tiyanak burst starts fast, ends at normal speed, never speeds up again |
| `test_spawn_planner` | spawn rate, ramps, packs, alive caps, pressure scaling, wave windows |
| `test_spawn_pressure` | pressure rises with level and build strength, is clamped, handles bad inputs |
| `test_weapon_dps` | DPS estimates count damage upgrades and ignore movement/pickup passives |
| `test_spawn_curve_shape` | the shipped spawn curve has no gaps, jumps or cap blow-ups |
| `test_spatial_grid` | grid queries match a brute-force scan exactly (400 points, 100 queries), borders, clear |
| `test_enemy_manager` | pooling reuses nodes, recycled enemies are reset, counts, separation, burrowed enemies stay out of the grid, far-off enemies are recycled near the hero (not despawned, not a kill) |
| `test_separation` | push-apart maths on packed arrays matches a brute-force reference; slicing, caps, stacked circles |
| `test_benchmark_stats` | percentiles, phase stats, simulation speed and the PASS/FAIL verdict |
| `test_weapon_kampilan` | sweep geometry, fixed-seed crowd vs. an independent reference, level 5 back swing, burrowed immunity, elite knockback |
| `test_weapon_shadow_kris` | pierce limit along a fixed-seed line, short range, extra dagger at level 4 |
| `test_weapon_bamboo_spear` | whole-shaft hits, pierce and knockback along a fixed-seed line, parallel lanes at level 4 |
| `test_weapon_bawang` | ring hits and outward push on a fixed-seed crowd, growth with level, pulse timing |
| `test_weapon_sulo` | no fire while standing still, spacing and cooldown between patches, 7 burns per patch on a fixed-seed crowd |
| `test_passives` | all six passives ship with the right stat; Salakot armour and its cap, Banig regen (stops at max HP and when dead), Habing Inabel area on a fixed-seed crowd, spawn pressure counts area only, level-up text |
| `test_evolutions` | shipped recipes; offered only at max level with the passive; chest leads with the evolution; level-ups never offer evolved weapons; same-slot replacement; Kampilan ng Kidlat chain lightning on a fixed-seed crowd (once per enemy, range limit) |
| `test_enemy_roster` | Duwende holds range and its pebbles can hit or be dodged; Sigbin fades, can't be hurt, reappears and leaps; Gatui blinks repeatably and steals loose Sinag; arrival minutes |
| `test_heroes` | the three heroes' weapons and traits: Tala's spirit shot, Datu Kidlat's chain strike, Hassan's shadow step and cooldown |
| `test_boss_scaling` | boss HP follows build DPS to a power, within 0.25x to 6x, without changing the shared data |
| `test_save_data` | profile round trip, migrations from older versions, corrupt file falls back to the backup, newer saves are not overwritten, test runs do not save |
| `test_awakenings` | Spirit Awakening prices and caps, buying and saving, v2 migration, HP/speed/pickup bonuses, rerolls only where offered |
| `test_store` | Sari-sari Store card text and states, buying through the screen, refunds only after confirming, both saved |
| `test_hub` | which screen opens on launch, retry, going home and with `--hero=`; Records values; Back from Records and hero select |
| `test_sprites` | sprite sets load for the heroes, enemies and weapons that have pixel art |
| `test_kalampag` | rhythm windows, mashing, cooldown, push/slow/damage per beat, boss immunity, clearing enemy shots |
| `test_audio` | music layers by minute, Blood Moon and boss, ducking, sound rate limits, shipped sounds resolve, audio settings save and migrate |
| `test_blessings` | when the Nuno's mound appears, asking, trampling, sinking, the blessings' helpers, bosses immune to safe passage |
| `test_balance` | Balance states and thresholds, choices that move the meter, pacifying on the killing blow, faster spirits in Unrest, only Tiyanak and Sigbin |
| `test_calm` | Insenso's Calm: pacify chances with and without smoke, strongest bonus wins, wearing off, no Unrest speed-up while calm, only pacifiable enemies |
| `test_ui_style` | UI theme styles, the Baybayin font covers every string, readable build names, HUD numbers behind F3 |
| `test_bug_sweep` | regression tests from the KAN-101 sweep: mute and volume sliders, results text, hero select stats, run log folders and play time, a recharge mid-Kalampag |
| `test_essence_reward` | Anito Essence from time, kills and resolved bosses; both caps; an enraged boss pays nothing |
| `test_boss_arena` | points are kept inside the boss ring |
| `test_manananggal` | chapter boss due at 18:00; claw, swoop and tongue can hit or be dodged; salting grounds her; kneels only when allowed; ending her doubles remaining HP |
| `test_mangkukulam_sisters` | sisters due at 14:00; each attack can hit or be dodged; at most two wind up; kneeling hastens the rest; banishing doubles remaining HP and damage |
| `test_white_lady` | White Lady due once at 10:00; kneels instead of dying; wail gap, petals and vanish lunge can each hit or be dodged; recycling keeps her HP; banishing triples her stats; sparing clears nearby mobs |
| `test_weapon_insenso` | clouds on the nearest enemy in range, extra cloud at level 5, slow on a fixed-seed crowd (half for elites), slow wears off, Calm tag |

## M1 Jira stories mapped to files
| Story | Where |
|---|---|
| Weapon system | `scripts/weapons/*`, `scripts/data/weapon_data.gd`, `data/weapons/*` |
| Enemy and spawner v1 | `scripts/entities/enemy.gd`, `scripts/systems/spawn_planner.gd`, `scenes/main.gd` |
| Damage, HP and death | `scenes/heroes/hero.gd`, `scripts/entities/damage_number.gd`, `scripts/entities/projectile.gd` |
| Sinag and level-up | `scripts/entities/sinag_pickup.gd`, `scripts/systems/run_state.gd`, `level_up_pool.gd`, `scripts/ui/level_up_menu.gd`, `data/level_curves/*` |
| Game-over screen | `scripts/ui/game_over_screen.gd` |
| Playtest check #1 | `docs/FUN_CHECK_1.md` |

## Tiyanak behaviour (burrow, burst, chase)
A Tiyanak does not walk in from off-screen. It appears as a dirt mound 200-420 px from you and
**warns for 0.9 s** (harmless and untargetable while burrowed). It then **lunges in a locked direction**
at 3.5x speed, easing back to normal speed over 0.7 s, and chases from there.
Because the direction is locked when it emerges, a moving player can dodge the lunge.

All of it is data in `data/enemies/tiyanak.tres`, so other enemies can reuse it:
`spawn_style` (RING or BURROW), `burrow_min_distance`, `burrow_max_distance`, `burrow_telegraph_seconds`,
`emerge_speed_mult`, `emerge_burst_seconds`. Set `spawn_style = 0` for the old walk-in behaviour.

## Spawn scaling
Spawn rate, alive cap and pack size ramp over time, and pressure (level plus the estimated damage of your
upgrades) scales rate and cap. The HUD shows `Alive` and `Pressure`; run logs record peaks for tuning.
See `docs/SPAWN_TUNING.md` for the formula, tables and a tuning guide.

## M2 progress
| Part | Status |
|---|---|
| Performance: grid, pooled enemies, separation, benchmark | **done**: 800 enemies 213 FPS, 1200 enemies 109 FPS, sim speed 0.999 (`docs/PERFORMANCE.md`) |
| 20-minute run director: phases, run end at 20:00, Blood Moon meter | **done** (`RunDirector`): Dusk/Night/Midnight/Pre-dawn, the clock holds at 20:00 (since KAN-80 the run is won by beating the chapter boss), 100 kills fill the meter, then 20 s of Blood Moon (x1.4 spawns, x2 Sinag) |
| Elites and a chest reward | **done**: Tiyanak Alpha at minutes 4, 8, 12, 16; always drops a chest that opens a free upgrade choice |
| Pickups: health herb and Sinag magnet | **done**: 2% herb (+25 HP), 0.6% magnet (pulls all Sinag) per kill |
| Full HUD and Fun check #2 | **done**: HUD shows phase, Blood Moon meter, banners and build list. Second playtest passed after the rebalance: `docs/FUN_CHECK_2.md` |

Jump ahead to test late game: `godot --path . -- --start-minute=19.9` (or `--start-minute=3.9` for the first elite).

## M3 progress
| Part | Status |
|---|---|
| Weapons batch 1 (KAN-72): Spirit Staff, Kampilan, Shadow Kris, Bamboo Spear | **done**: new ARC (melee sweep) and THROWN (parallel spears) patterns, knockback, DPS log in `docs/WEAPON_DPS.md`. Playtested and accepted |
| Weapons batch 2 (KAN-73): Asin, Bawang, Sulô, Insenso | **done**: new AURA (ring), ZONE_TRAIL (burning trail) and ZONE (smoke clouds) patterns, enemy slows, area growth per level. Playtested and accepted |
| Six passives (KAN-74): Agimat, Bakya, Sampaguita, Salakot, Banig, Habing Inabel | **done**: new stats for armour (Salakot, capped at 60% less damage), HP regen (Banig) and weapon area (Habing Inabel, counted in spawn pressure); regen shows as a green "+N" above the hero and "+X HP/s" by the HP bar. Playtested and accepted |
| Three evolutions (KAN-75): Tungkod ng Babaylan, Kampilan ng Kidlat, Usok ng Ninuno | **done**: a level 8 weapon plus its paired passive makes the next elite chest offer the evolution, which replaces it in the same slot; chain lightning for Kampilan ng Kidlat. Recipes in `docs/WEAPON_DPS.md`. Playtested and accepted |
| Enemy roster (KAN-76): Tiyanak, Aswang Scout, Red Duwende, Sigbin, Gatui | **done**: sprinting Scout (min 2), pebble-throwing Duwende (min 4), fading and leaping Sigbin (min 8), blinking Sinag-stealing Gatui (min 12). After the first playtest: a Gatui holding 300 Sinag flees (banner plus an off-screen arrow) and can escape with it; a Sigbin has 70 HP (was 30), drops 5 Sinag and takes only 15% damage mid-leap; from minute 8 regular enemies ramp to 3x HP and 1.5x damage at 20:00, plus 15% HP per evolution (`data/spawn_curves/chapter_01.tres`). They share the Tiyanak's numbers (229 alive cap at 20:00, was 230). Gatui ships without cultural review (owner's call): revisit before release. Playtested and accepted |
| Heroes (KAN-69, 70, 71): Tala Amani, Datu Kidlat, Hassan Al-Rashid | **done**: hero select screen (R retries the same hero, N asks again); spirit summon, chain lightning and shadow step traits. Hassan and Datu ship without cultural review (owner's call): revisit before release. Playtested and accepted |
| White Lady of Balete (KAN-78): mini-boss and secret ally | **done**: arrives at 10:00 with a health bar; wail, vanish and petal attacks; at 15% HP she kneels. Banishing makes her rise with x3 remaining HP, damage and speed (chest when defeated); sparing gives a Seal Fragment, a full heal and clears nearby enemies |
| Mangkukulam Sisters (KAN-79): mini-boss trio | **done**: arrive at 14:00, 2000 HP each with a three-part bar; fire patches, shadow line and poison cloud; when all kneel, hear them (Seal Fragment, full heal, clear) or banish them (they rise x2 stronger, two chests). Needs cultural review before release |
| Mother Manananggal (KAN-80): chapter boss | **done**: arrives at 18:00 (base HP 8000, scaled to the build); claw and call, then flies off to split (find the hidden lower half and salt it), then triple swoops and tongue. The clock holds at 20:00 and the chapter is won by beating her. With two Seal Fragments she can be restored. Needs cultural review before release |
| Boss arena and intro (KAN-81) | **done**: skippable name card with a camera pan, nearby mobs cleared, and a ring the hero cannot leave until the fight ends (Mother Manananggal's breaks when she splits) |
| Boss tuning pass (KAN-82) | **done**: boss HP scales with build DPS as (DPS / reference)^power within 0.25x to 6x (power 1.4, 1.6 for the sisters); base HP White Lady 3300, sisters 3 x 2000, Mother Manananggal 8000; regen is halved during boss fights, her fight has 120% of normal mobs (others 50%), and mobs keep spawning while the clock holds at 20:00, salting takes 4 s, drains slowly when you step away and makes her more aggressive; the run log records each fight; `--fragments=N` for testing; `scripts/tools/boss_sim.gd` simulates fights (`-- --builds=weak,max --minutes=10`). Playtested and accepted |
| Save and load (KAN-87) | **done**: runs, wins, best time, kills and last hero are kept in `user://save/profile.json`. Runs with `--start-minute`, `--weapons`, `--passives` or `--fragments` do not save; `--save-test` uses a throwaway profile. Playtested and accepted |
| Anito Essence (KAN-84) | **done**: a finished run pays for time, kills and resolved bosses (rates in `data/rewards/essence_default.tres`); breakdown on the results screen, total on hero select. Playtested and accepted |
| Spirit Awakening, Tier 1 (KAN-85) | **done**: Vitality, Agility, Awareness and Lucky Talisman (level-up rerolls), effects and prices in `data/awakenings/`. Try them without buying with `--awakening=vitality:5,talisman:3` (does not save). Playtested and accepted |
| Sari-sari Store (KAN-86) | **done**: opened from the Bahay Kubo; buy Spirit Awakening levels with Anito Essence, free refund of everything. Playtested and accepted |
| Bahay Kubo hub (KAN-88) | **done**: the game opens at the house, which leads to hero select, the Sari-sari Store and Records; N on the results screen goes back to it. Playtested and accepted |
| Art pipeline (KAN-94) | **done**: PixelLab sprites for the three heroes, the Tiyanak and several weapons and effects, loaded through `SpriteSet`. Playtested and accepted |
| Kalampag panic button (KAN-90) | **done**: Space or gamepad A strikes a three-beat gong that pushes enemies back and gets stronger when pressed in rhythm, on a 45 s cooldown. Playtested and accepted |
| Music and SFX (KAN-95) | **done**: house music, layered run music (drums from 7:00, Blood Moon tension, boss), sound effects in `data/audio/`, volume sliders in the Bahay Kubo settings, M mutes. Placeholder audio: drop an `.ogg` with the same name into `audio/sfx/` or `audio/music/` to replace one. Playtested and accepted |
| Tabi-tabi Po (KAN-91) | **done**: a Nuno sa Punso mound appears at 2:30, 6:00, 11:30 and 15:30; stand still beside it for a blessing (heal, Sinag and Kalampag, or slower enemies), step on it and be cursed. Numbers in `data/blessings/`; `--mound` puts one next to you (does not save). Pinading trees wait for a Cordillera map. Needs cultural review before release. Playtested and accepted |
| Balance meter (KAN-92) | **done**: blessings and sparing mini-bosses raise it, trampling and banishing lower it. Unrest (under 35) makes Tiyanak and Sigbin 15% faster; in Peace (65+) 25% of them are pacified instead of killed, 40% from 85, for double Sinag and no Blood Moon progress. Numbers in `data/balance/`; `--balance=N` for testing (does not save). Needs cultural review before release. Playtested and accepted |
| Insenso Calm (KAN-93) | **done**: smoke makes Tiyanak and Sigbin Calm for 3 s, which adds 25 points to their pacify chance (40 for Usok ng Ninuno, capped at 90%) and cancels the Unrest speed-up. Playtested and accepted |
| UI and Baybayin styling (KAN-96) | **done**: illustrated Bahay Kubo screen, one button frame across all menus, Baybayin accents next to headings (strings in `scripts/ui/baybayin.gd`, Noto Sans Tagalog under the OFL), readable build list, tuning numbers behind F3. Baybayin spellings need review before release. Playtested and accepted |

Pick a hero and skip the select screen: `godot --path . -- --hero=datu_kidlat` (`tala`, `datu_kidlat`, `hassan`).
Try weapons without levelling: `godot --path . -- --weapons=kampilan:8,shadow_kris,bamboo_spear:4` (`id` or `id:level`).
Try passives the same way: `godot --path . -- --passives=passive_salakot:5,passive_banig:3`.
Regenerate the DPS table after changing weapon numbers: `godot --headless --script res://scripts/tools/weapon_dps_table.gd`.

## M7 progress
| Part | Status |
|---|---|
| Bug sweep (KAN-101) | **done**: nine fixes, including menus that could unpause a finished run and a blessing lost mid-Kalampag. Known open issue: Godot can segfault while closing after a stretch of play. Playtested and accepted |

## What is still deliberately simple
- Sinag pickups and projectiles are individual nodes (not pooled). Fine for now; see the "if it fails" list in `docs/PERFORMANCE.md`.
- Five regular enemy types plus one elite, eight weapons and three evolutions, placeholder XP curve, drop rates and Blood Moon numbers, placeholder audio, mostly grey-box art.

## Known limits (honest status)
- All 44 test suites pass on Godot 4.7.2 and the game has been playtested through full 20-minute runs.
- Tuning numbers (HP, speeds, damage, XP, spawn rates) are placeholders to be set by playtesting.
- The editor may rewrite `.tres`/`.tscn` files and add `.uid` files on first save. Commit them.

## Next
M3.
