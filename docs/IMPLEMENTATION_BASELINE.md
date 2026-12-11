# Radiophobia 3 — Advanced Technician System

## Target build

- Radiophobia 3 **1.20.28** (ModDB full release, updated 2026-05-07).
- Seb's Radiophobia Pack **V20.2** (ModDB addon, updated 2026-11-21; 17.77 GB; MD5 `9ce5eb9b5914dcec3cbd842471f5465d`).
- Seb confirms in the addon discussion that the pack is built on Radiophobia 1.20.

## Public source locations

- Base game release: https://www.moddb.com/downloads/radiophobia-3-ver-120
- Seb's exact V20.2 pack: https://www.moddb.com/mods/radiophobia/addons/sebs-radiophobia-pack
- Public config-only reference addon: https://www.moddb.com/mods/radiophobia/addons/rradiophobia-3-tactical-combat-economy-overhaul-v33

The full game and Seb V20.2 archives are publicly listed on ModDB, but are large binary downloads (14.36 GB and 17.77 GB). The web/GitHub text connectors expose their metadata and descriptions, not their binary contents. No claim is made that those large archives have been extracted or inspected in this branch.

## Verified V20.2 content

The V20.2 page explicitly lists Extra HD, Extra Arsenal, AUGmented, IWP RPG-7 and shotguns, VSS/VAL, Bolt, Saiga, RG6, PM/PB, TT-33, AK Family, LR300, MP5, TOZ-34, Gauss, YAKR and SVD reanimations; M1 Garand, Desert Eagle variants, MRAA Kar-98; AFAK, CMS Kit, splint and tourniquet; outfit/headgear animations; QoL Fixes 5.2 and an unofficial patch.

## Publicly exposed item/config evidence (not yet a complete V20.2 dump)

A separate public Radiophobia config addon, Tactical Combat & Economy Overhaul v3.5, exposes useful compatibility evidence in its ModDB description/comments:

- The author explicitly says that v3.5 was built on **Seb's Modpack V18.2**, not V20.2. Treat it as a nearby historical reference only, never as proof of exact V20.2 compatibility.
- It modifies `gamedata/config/misc/trade_barman.ltx` among its trader/config files.
- A reported trader crash names `wpn_fnd_m1garand` and `wpn_sil_m1garand`; the author identifies the corrected section IDs as `wpn_garand` and `wpn_sil_garand` in `trade_barman.ltx`.
- The same addon description names `trade_manager.script` at line 236 in the reported `buy_supplies` crash.
- Its described touched config set includes `actor.ltx`, `damages.ltx`, `artefacts.ltx`, `death_items_count.ltx`, `death_generic.ltx`, `outfit.ltx`, `difficulty.ltx`, `weapons_ammo.ltx`, and 12 trader/barter config files.

These are publicly reported section/path clues. They are **not** enough to register an item as upgradeable or unique; the exact V20.2 files and actual base-game configs must still be inspected.

## Design invariants

1. Ordinary and unique equipment are disjoint registry classes.
2. Unique items never inherit ordinary upgrade definitions implicitly.
3. An upgrade is data-driven: stable ID, target item section, category, effects, price, materials, prerequisites, and compatibility constraints.
4. Base item configuration is immutable. Runtime application must derive effective values from base values plus installed upgrades, never repeatedly mutate the base values.
5. Installed upgrade state must be serialized per item instance and restored idempotently.
6. Repair and trade must use the effective item state without losing or duplicating installed upgrades.
7. Unknown item sections are rejected by validation; no guessed section IDs.
8. Compatibility is additive: the addon must not overwrite Seb's model, animation, sound, or unrelated item definitions.

## Implementation stages

### Stage 0 — source verification
- Inspect the two research archives already stored in this repository when a binary-capable download/extraction path is available.
- Obtain and inspect the exact target build's item sections, upgrade scripts/configs, save/load hooks, repair and trade flows.
- Record provenance (archive path, source file, section ID, checksum) for every registry entry.

### Stage 1 — data model
- Add ordinary/unique item registry.
- Add weapon and outfit upgrade definitions.
- Add costs, materials, prerequisites and explicit incompatibility rules.
- Add a validator that rejects unknown sections, duplicate IDs, missing costs/materials, and ordinary upgrades assigned to unique items.

### Stage 2 — runtime integration
- Implement upgrade purchase/application using verified engine/script APIs.
- Persist state on the item instance and restore exactly once.
- Integrate repair/trading after inspecting the target build's actual flows.

### Stage 3 — verification
- Static validation and Lua syntax checks.
- In-game tests for apply/save/load/repair/sell/buy.
- Regression checks with base Radiophobia 1.20.28 and Seb V20.2.

## Current status

This branch contains a verified design baseline and a small set of public config/path clues. Runtime hooks, full item registry, and unique-item classification are intentionally not fabricated. The two research ZIPs stored in this repository remain unextracted in this execution environment; no game-specific implementation is described as tested.
