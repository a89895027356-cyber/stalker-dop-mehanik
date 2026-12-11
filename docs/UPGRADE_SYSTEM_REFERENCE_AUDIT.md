# Upgrade-system reference audit (not yet Radiophobia-specific)

## Purpose

Record public source-code evidence about the stock S.T.A.L.K.E.R. technician/upgrade architecture without treating another mod's files as the target build. This is a research reference, not implementation authority for Radiophobia 3 1.20.28 + Seb V20.2.

## Evidence A — public SoC/CoP-derived script

Repository: `ixray-team/ixray-1.6-stcop`
File: `gamedata/scripts/inventory_upgrades.script`
Commit: `b44a21fa69c9f6244c36729d3ae9d36a872c1458`

The inspected script demonstrates the following architecture in that repository:

- `inventory_upgrades.script` opens `item_upgrades.ltx` and `misc\\stalkers_upgrade_info.ltx`.
- Mechanic eligibility is profile-keyed: `can_upgrade_item(item_name, mechanic)` checks whether the mechanic section contains the item section.
- A separate optional `<mechanic>_upgr` section can gate individual upgrade sections; the value `false` disables the upgrade.
- The upgrade price is read from the selected upgrade section's `cost`; the effect callback charges the player.
- Repair price in this specific script is calculated from the item's system-config cost, missing condition, a coefficient of 0.6, and the mechanic price factor.
- The script exposes callback hooks around price/effect calculations in this fork.

**Scope warning:** this is an ixray 1.6 STCoP repository, not Radiophobia 3 1.20.28 and not Seb V20.2. None of the exact paths, callback names, coefficients, or behavior above may be copied into the target addon until the target archive/script is inspected. In particular, the 0.6 repair coefficient is not established for Radiophobia.

## Evidence B — public technician/upgrade implementation notes

Repository: `cranebeaker/stalker-soc-coop-fixes`
Files:
- `patches/cordon_technician/NOTES.md`
- `patches/weapon_upgrades/NOTES.md`

These notes describe a separate Co-op/SoC-derived project. They corroborate the general pattern of mechanic profile sections, item allowlists, optional per-upgrade gating, and the need to keep item sections, upgrade trees, and mechanic allowlists mutually consistent. They also document a real failure mode in that separate project: adding guessed/nonexistent item sections or broken upgrade-tree references caused crashes. This supports our strict “verify every section before registering it” rule, but does not prove target-game file names or APIs.

## Evidence C — Radiophobia-specific config/trader warning

ModDB addon: Radiophobia 3 Tactical Combat & Economy Overhaul v3.5.
URL: https://www.moddb.com/addons/rradiophobia-3-tactical-combat-economy-overhaul-v33

The author states that the addon was built on Seb's V18.2, not V20.2. Its comments document a trader crash caused by a misspelled M1 Garand section in `trade_barman.ltx`; the suggested correction is `wpn_garand` / `wpn_sil_garand` instead of `wpn_fnd_m1garand` / `wpn_sil_m1garand`. The report also identifies `trade_manager.script:236` / `buy_supplies`.

Operational conclusion: avoid changing trader stock or merchant config as part of the first implementation pass. Do not copy the V18.2 fix into V20.2 without checking the actual V20.2 section IDs.

## What this changes in our implementation plan

1. Keep the current registry empty until exact target item sections are verified.
2. First source-gate task remains obtaining the actual Radiophobia 1.20.28 and Seb V20.2 `gamedata` files, especially the target's upgrade scripts/configs, item definitions, save/load behavior, and repair flow.
3. Once those files are available, audit whether the target already has the stock upgrade system and whether it can represent per-instance unique upgrades. Prefer extending the existing system over replacing it.
4. Build a static validator that cross-checks each registered game section, referenced upgrade section, and mechanic allowlist against the extracted target configs.
5. Keep trader integration out of the initial vertical slice; validate repair/trade compatibility after the item-state lifecycle is understood.

## Status

Research-only. No target runtime script or item entry is claimed to be implemented or tested.
