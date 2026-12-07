# Weapon DPS log

Estimated **single-target** damage per second by level, from `WeaponMath.estimated_dps`
(no passives). Regenerate after changing any weapon numbers:

```
godot --headless --script res://scripts/tools/weapon_dps_table.gd
```

These are estimates for comparing weapons, not a simulation. They leave out the things
that make each weapon feel different:

- **Pierce and crowds:** Shadow Kris pierces 1 and Bamboo Spear pierces 4, so both deal more than this against a line of enemies. Kampilan hits everything in its 140° wedge at once.
- **Area weapons hit everyone inside:** Bawang, Sulô and Insenso deal this damage to every enemy in the circle at once. Against 12 HP Tiyanak this matters more than the number: Insenso's low single-target figure still clears fodder (two smoke ticks at level 8).
- **Range:** Kampilan reaches 95 px, Shadow Kris about 290 px, Spirit Staff about 590 px, Bamboo Spear about 576 px. Bawang's ring is 65 px (101 px at L8), and Insenso drops clouds up to 320 px away.
- **Knockback and slows:** Kampilan (220), Bamboo Spear (180) and Bawang (90) push enemies away. Insenso slows by 40%. Elites take a quarter of the knockback and half the slow.
- **Uptime assumptions:**
  - ARC extra swings count at half value.
  - ORBIT counts at the orbs' expected uptime.
  - ZONE_TRAIL counts an enemy as standing in fire half the time.
  - ZONE counts an enemy as inside a cloud 60% of the time.

## Current numbers (2026-11-30, KAN-75)

Evolutions have a single level, so their row only has L1.

| Weapon | Pattern | L1 | L2 | L3 | L4 | L5 | L6 | L7 | L8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Asin | ORBIT | 5.8 | 6.6 | 7.5 | 10.5 | 11.6 | 12.7 | 15.6 | 16.8 |
| Bamboo Spear | THROWN | 10.0 | 11.5 | 13.0 | 29.0 | 32.0 | 35.0 | 57.0 | 61.5 |
| Bawang | AURA | 10.0 | 11.5 | 13.0 | 14.5 | 16.0 | 17.5 | 19.0 | 20.5 |
| Insenso | ZONE | 3.6 | 4.1 | 4.7 | 5.2 | 5.8 | 6.3 | 6.8 | 7.4 |
| Kampilan | ARC | 13.8 | 15.9 | 18.0 | 20.1 | 33.2 | 36.3 | 39.5 | 42.6 |
| Kampilan ng Kidlat | ARC | 87.3 | | | | | | | |
| Shadow Kris | PROJECTILE | 10.9 | 12.5 | 14.2 | 31.6 | 34.9 | 38.2 | 62.2 | 67.1 |
| Spirit Staff | PROJECTILE | 11.1 | 12.8 | 14.4 | 32.2 | 35.6 | 38.9 | 63.3 | 68.3 |
| Sulô | ZONE_TRAIL | 10.0 | 11.5 | 13.0 | 14.5 | 16.0 | 17.5 | 19.0 | 20.5 |
| Tungkod ng Babaylan | PROJECTILE | 90.0 | | | | | | | |
| Usok ng Ninuno | ZONE | 9.6 | | | | | | | |

## Batch 1 design intent (KAN-72)

| Weapon | Role | Trade-off |
|---|---|---|
| Kampilan | Close-range crowd cutter, extra swing behind at level 5 | Lowest single-target DPS of batch 1 at L8, and you must stay close |
| Shadow Kris | Rapid daggers that pierce one enemy | Short range (about 290 px) |
| Bamboo Spear | Slow, heavy volleys of parallel spears that pierce 4 and push back | Slow (one throw every 2.2 s), weak until the second spear at level 4 |

## Batch 2 design intent (KAN-73)

| Weapon | Role | Trade-off |
|---|---|---|
| Asin | Orbiting salt (unchanged since M1) | Low damage; protects your flanks |
| Bawang | Garlic ring that hurts and repels everything close, every 0.5 s; grows 8% per level | Short reach; never hunts, only guards |
| Sulô | Burning trail while you move; patches last 2.5 s | Nothing while you stand still; rewards kiting |
| Insenso | Smoke clouds on the nearest enemy: low damage, 40% slow, Calm tag (M6); a second cloud at level 5 | Lowest single-target DPS; its job is control and the Usok ng Ninuno evolution (KAN-75) |

## Evolutions (KAN-75)

A weapon at level 8 plus its paired passive (owned at any level) makes the next elite chest offer the evolution, which replaces the weapon in its slot. Evolved weapons never appear in normal level-ups.

| Recipe | Evolution | Change from the level 8 weapon |
|---|---|---|
| Spirit Staff + Agimat | Tungkod ng Babaylan | 4 bolts instead of 3, pierce 2, faster and longer-ranged: 68 → 90 DPS (toned down from 110 after playtest) |
| Kampilan + Salakot | Kampilan ng Kidlat | 40 damage, wider (160°) and longer (115 px) sweeps; each enemy hit chains lightning to 2 neighbours within 130 px for 60%: 43 → 87 DPS (chain counted at half value) |
| Insenso + Sampaguita | Usok ng Ninuno | 3 big clouds (80 px, 6 s) every 2.5 s, 60% slow, Calm tag: 7.4 → 9.6 DPS. The gain is mostly area and control |
