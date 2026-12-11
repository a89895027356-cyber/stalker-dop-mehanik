# Radiophobia 3 — Advanced Technician System

## Target build

- Radiophobia 3 **1.20.28** (ModDB full release, updated 2026-05-07).
- Seb's Radiophobia Pack **V20.2** (ModDB addon, updated 2026-11-21).
- The pack author confirms in the addon discussion that the pack is built on Radiophobia 1.20.

## Verified compatibility surface

Seb's V20.2 is not merely an audio pack despite its ModDB category. Its published contents include Extra Arsenal, IWP weapon ports and reanimations, AUGmented, VSS/VAL, Saiga, RG6, PM/PB, TT-33, AK family, LR-300, MP5, TOZ-34, Gauss, SVD, YAKR and other weapon assets; it also adds M1 Garand, Desert Eagle variants, MRAA Kar-98, AFAK/CMS Kit/splint/tourniquet, outfit and headgear animations, and QoL/unofficial patches.

The published description is useful for identifying coverage, but it does **not** expose the actual in-game section IDs or prove which items are upgrade-capable. Those IDs must be extracted from the shipped game files before any production registry entries are added.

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
- Inspect the two research archives already stored in this repository.
- Extract the exact target build's item sections, upgrade scripts/configs, save/load hooks, repair and trade flows.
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

This branch starts with a verified design baseline only. Runtime hooks and item IDs are intentionally not fabricated. The research ZIPs are present in the repository, but their binary contents have not yet been extracted in this execution environment; until that succeeds, no game-specific implementation should be described as tested.
