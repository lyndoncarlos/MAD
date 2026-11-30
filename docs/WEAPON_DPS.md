# Weapon DPS log

Estimated **single-target** damage per second by level, from `WeaponMath.estimated_dps`
(no passives). Regenerate after changing any weapon numbers:

```
godot --headless --script res://scripts/tools/weapon_dps_table.gd
```

These are estimates for comparing weapons, not a simulation. They leave out the things
that make each weapon feel different:

- **Pierce and crowds:** Shadow Kris pierces 1 and Bamboo Spear pierces 4, so both deal more than this against a line of enemies. Kampilan hits everything in its 140° wedge at once.
- **Range:** Kampilan reaches 95 px, Shadow Kris about 290 px, Spirit Staff about 590 px, Bamboo Spear about 576 px.
- **Knockback:** Kampilan (220) and Bamboo Spear (180) push enemies away, buying time. Elites take a quarter of it.
- **ARC extra swings:** they are counted at half value, since the back swing only finds a target some of the time.
- **ORBIT:** counted at the expected uptime of the orbs.

## Current numbers (2026-11-30, KAN-72)

| Weapon | Pattern | L1 | L2 | L3 | L4 | L5 | L6 | L7 | L8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Asin | ORBIT | 5.8 | 6.6 | 7.5 | 10.5 | 11.6 | 12.7 | 15.6 | 16.8 |
| Bamboo Spear | THROWN | 10.0 | 11.5 | 13.0 | 29.0 | 32.0 | 35.0 | 57.0 | 61.5 |
| Kampilan | ARC | 13.8 | 15.9 | 18.0 | 20.1 | 33.2 | 36.3 | 39.5 | 42.6 |
| Shadow Kris | PROJECTILE | 10.9 | 12.5 | 14.2 | 31.6 | 34.9 | 38.2 | 62.2 | 67.1 |
| Spirit Staff | PROJECTILE | 11.1 | 12.8 | 14.4 | 32.2 | 35.6 | 38.9 | 63.3 | 68.3 |

## Batch 1 design intent (KAN-72)

| Weapon | Role | Trade-off |
|---|---|---|
| Kampilan | Close-range crowd cutter, extra swing behind at level 5 | Lowest single-target DPS at L8, and you must stay close |
| Shadow Kris | Rapid daggers that pierce one enemy | Short range (about 290 px) |
| Bamboo Spear | Slow, heavy volleys of parallel spears that pierce 4 and push back | Slow (one throw every 2.2 s), weak until the second spear at level 4 |
