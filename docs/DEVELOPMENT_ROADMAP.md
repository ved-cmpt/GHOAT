# GHOAT — Development Roadmap

This roadmap is based on `PROJECT_AUDIT.md`. Each bullet under a phase is meant to fit in **one small pull request**. IDs in brackets (B2, L6, …) refer to audit findings.

Guiding rules: keep `main` playable, keep the goat, keep GameMaker, test before merging, and merge only after the owner approves.

> **Progress, 2026-12-03:** the six-stage overhaul (see [`OVERHAUL_REPORT.md`](OVERHAUL_REPORT.md)) delivers:
> - 3A.1 (heist config)
> - 4.3 in part (guard alert states and radio, without a global meter yet)
> - most of Phase 5: 5.1 font, 5.2 shared UI helpers, 5.3 HUD, 5.4 shop mouse and controller support
> - Phase 7's 7.1–7.3: audio manager, music and SFX
> - environment dressing toward 3A.4 (lighting)
>
> Items below are kept as written for reference.

---

## Phase 0 — Repository Migration

See the [GitHub Migration Checklist](#github-migration-checklist) at the end of this document. Nothing else starts until the baseline is pushed.

---

## Phase 1 — Stabilization  *(branch prefix `fix/`)*

**Goal:** a verified, clean baseline that opens, builds and plays from start to finish on Windows.

| # | Task | Findings | Notes |
|---|---|---|---|
| 1.1 | Open in GameMaker 2026.x, run, play title → farm → barn → tutorial → Job 01 → win and lose → farm | B3 | Record a pass/fail checklist in `docs/TEST_PLAN.md`. Capture the first real screenshots |
| 1.2 | Add Windows and template icons. Set the exe name, product name and company | B4, B13 | e.g. `GHOAT.exe` |
| 1.3 | ~~Remove `output/` from tracking and extend `.gitignore`~~ | B14 | **Done in Phase 0:** never committed |
| 1.4 | Move the `oWolfCop` helper methods from Step to Create | B5 | No behaviour change, so it is easy to verify |
| 1.5 | Add wall checks to guard knockback and hop | B6 | |
| 1.6 | Unify the camera: drop built-in view follow in farm and barn, or drop the manual camera, so every room behaves the same | B7 | |
| 1.7 | Fix the em-dash glyph | B12 | |
| 1.8 | ~~Decide on Charge and Spirit~~ | B9 | **Decided:** keep the code and the `sUpgradeCharge`/`sUpgradeSpirit` sprites; restore them in Phase 4 (task 4.8) |

**Exit criteria:** a clean Windows build, a full playthrough with no errors in the output log, and the test checklist committed.

---

## Phase 2 — Main Character  *(branch prefix `feat/player-`)*

**Goal:** the goat feels responsive and looks hand-animated, with the same identity.

| # | Task | Notes |
|---|---|---|
| 2.1 | ~~Choose the canonical goat design~~ | **Decided:** the playable side-view goat (black mask, red bandana, saddlebag) is the protagonist. The front-view `sPlayer` goat is retired from the title screen and NPCs as art is redone (L6) |
| 2.2 | Re-draw the walk and run cycles by hand at the same scale and palette, replacing the cut-and-swing generated frames | L13. Keep the 128×128 canvas and origin (64,90) so the code does not change |
| 2.3 | Add frames: separate jump rise/apex/fall/land, a dash pose, a throw follow-through and a death/caught pose | |
| 2.4 | Add a goat-sized collision mask that matches the side-view art (replacing `sPlayer` as the mask) | Re-test every doorway, stair and ledge in Room1 |
| 2.5 | Game feel: squash and stretch on jump and land, dust particles, dash after-images, screen shake on hit, hit-stop | |
| 2.6 | Tuning pass: acceleration and deceleration instead of instant speed, and an apex-hang gravity tweak | Keep the current values as defaults behind named constants |

---

## Phase 3 — Environment and Level Redesign  *(highest owner priority; branch prefix `feat/level-`)*

**Goal:** banks that look like a professional indie platformer, each with its own identity.

### 3A — Foundation (must come first)

| # | Task | Findings |
|---|---|---|
| 3A.1 | **Data-driven heist config.** Move the time limit, escalation spawn points, backup-guard spawn and objective text out of `oHeist` into per-room config (room creation code, or marker objects such as `oSpawnEscalation` and `oObjectiveZone`) | B2. This blocks every new level |
| 3A.2 | Pick the art direction and tile scale (proposal below) and create the first tileset (`tsBankClassic`) | |
| 3A.3 | Rebuild Room1 visually with tile layers, asset layers and parallax backgrounds. **Keep the same collision layout** so gameplay stays identical | B8. Keep `oBankBackdrop` until the new art is approved, then remove it |
| 3A.4 | Add lighting passes: glow sprites with additive blend for chandeliers, lamps and the vault; a vignette; light shafts | |

### 3B — New banks (one PR per level)

Proposed set of five, using the existing job-board names where they fit:

| Job | Theme | Identity / new mechanic |
|---|---|---|
| 01 The First Heist | **Classic bank:** marble, red carpet, chandeliers | The current Room1, re-skinned. Teaches stairs, guards and the vault |
| 02 Vault Wing | **Underground vault:** steel, pipes, dim lighting | Introduces **laser grids** (timed on/off) |
| 03 The Getaway | **Rooftops and sewer escape:** night city | Escape-focused, with a chase from a rising alarm |
| 04 City Bank | **Modern high-security:** glass and screens | **Security cameras** that feed a global detection meter |
| 05 The Last Score | **Bearington Central Bank:** gaudy gold, Bear's office | Combines every system, ending with **Mr. Bearington** |

### Art direction proposal (needs owner sign-off)

- **Characters:** keep the side-view pixel-art goat (about 70 px tall on screen). Wolves, Bear and family are redrawn to the same pixel density and outline style.
- **Environments:** pixel-art tilesets at 32×32 px, matching the goat's pixel density. Use the farm palette (warm, saturated) for the farm and city, and navy, gold and burgundy (already used in the bank and menus) for the banks.
- **Portraits:** replace the photographs with pixel-art portraits drawn from the existing sprites (B1).
- **Farm and barn backgrounds:** the existing flat-vector art is decent. Either convert it to the pixel style or keep it as "home base", and decide after the bank tileset exists.

---

## Phase 4 — Gameplay  *(branch prefix `feat/`)*

| # | Task |
|---|---|
| 4.1 | `parEnemy` parent. Give `oWolfCop` a real animated sprite set (idle, walk, run, attack, stun, KO) |
| 4.2 | Enemy variety: **Wolf Sentry** (stationary, long sight), **Wolf Sprinter** (fast chaser), **Wolf Heavy** (needs a charged horn or two dashes) |
| 4.3 | Global **detection meter** fed by guards and cameras: calm → suspicious → alarm. An alarm shortens the timer or calls reinforcements |
| 4.4 | `oLaser` (static and timed) and `oSecurityCam` (sweeping cone) hazards |
| 4.5 | Risk vs reward: bonus vault loot that adds alarm time, optional safes, and an end-of-heist grade (S/A/B/C) |
| 4.6 | Horn polish: wall ricochet option, return arc, catch animation, aim reticle |
| 4.7 | Difficulty balancing pass across all five levels |
| 4.8 | Test and restore **Charge Attack** (hold right click) and **Spirit Form** (`Q`) as shop upgrades. The code already exists in `oPlayer` and `oWolfCop` (B9) |

---

## Phase 5 — UI and UX  *(branch prefix `feat/ui-`)*

| # | Task | Findings |
|---|---|---|
| 5.1 | Add a pixel font (with its licence verified) and replace the scaled built-in font | L10 |
| 5.2 | One shared UI helper script (buttons, panels, text) to replace the four copies of `draw_ui_text` | L1 |
| 5.3 | Sprite-based HUD: hearts, loot counter, timer frame, detection meter | |
| 5.4 | Mouse support in the shop, and controller support across all menus | L7 |
| 5.5 | A proper newspaper screen after each job (headline, photo, family reaction) | |
| 5.6 | Room transition wipes. Resolution and aspect testing | L12 |

---

## Phase 6 — Progression  *(only after Phases 1–4 are stable)*

| # | Task |
|---|---|
| 6.1 | Goat types (Speedy, Tough, Brawler) as selectable loadouts, each with stat modifiers |
| 6.2 | Equipment slots (e.g., grappling hoof, smoke bomb, quieter hooves) |
| 6.3 | Costumes, which are cosmetic only |
| 6.4 | Make Fence, Coop and Paint visible on the farm, plus a gradual farm transformation |
| 6.5 | Level unlock flow wired to `jobs_unlocked`, plus save versioning |

---

## Phase 7 — Audio and Effects

| # | Task | Findings |
|---|---|---|
| 7.1 | Small audio manager (`scrAudio`): music crossfade, SFX with pitch variation, separate music and SFX volume | B11 |
| 7.2 | Music: farm theme, bank tension loop, alarm and escape loop, menu theme | |
| 7.3 | SFX: footsteps, jump, land, dash, horn throw and catch, cash, gold, vault, guard alert, hit, door smash, glass, UI | |
| 7.4 | Particle systems in place of the built-in `effect_create_*` | |

Every asset gets an `ASSET_CREDITS.md` entry **before** it is merged.

---

## Phase 8 — Optimization and Release

| # | Task |
|---|---|
| 8.1 | Organize IDE folders and finish renaming (`obj_horn_bullet` → `oHorn`, `Room1` → `rm_bank_01`) (L3, L4) |
| 8.2 | Remove verified-unused resources (`sLogo`, `sPlayerR`, `sUpgradeMenuBG`, …) after confirming with the owner |
| 8.3 | Texture groups per area (menu, farm, bank) |
| 8.4 | Full regression test plan: collisions, transitions, game-over paths, repeated play, save corruption |
| 8.5 | Windows release build, an itch.io page (optional), and a README with real screenshots and a GIF |

---

## Repository and working agreement

- **Repository:** `ved-cmpt/GHOAT`, public
- Branch per change: `fix/…`, `feat/…`, `docs/…`
- PR per branch with a summary, test steps and results, and screenshots where visual
- No force-pushes, no history rewrites, and no merges without the owner's approval
- No AI attribution or co-author trailers in commits, pull requests or files
