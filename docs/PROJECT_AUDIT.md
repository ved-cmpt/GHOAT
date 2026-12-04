# GHOAT — Project Audit

**Audit date:** 2026-12-02
**Scope:** The full extracted project at `Goat-Robs-a-Bank-main/`. All GML, resource metadata (`.yy`, `.yyp`), rooms, sprites, tools and build output were read.
**Method:** Static review only. GameMaker is **not installed** on the audit machine, so the project was not compiled or run. Anything below marked *(verify in IDE)* needs a test run before we treat it as confirmed.

---

## 1. Summary

GHOAT is in better shape than most early prototypes. The heist loop works from start to finish: title, farm, barn, tutorial, job board, one bank level, results, story beat and back to the farm. Saving, upgrades, pausing, settings and tutorial tips are all in place. The code is commented and mostly readable.

The main weaknesses are in **content and presentation**, and in a few **structural choices that block expansion**:

| Area | State |
|---|---|
| Core platforming (move, jump, dash, coyote time, jump buffer) | Solid |
| Heist loop (timer, loot, vault, escape, fail states) | Works, but only for one level |
| Enemy AI | One enemy type with patrol, chase and attack. Placeholder art, no animation |
| Level content | 1 of 5 planned heists. The bank is drawn entirely in code; no tilesets |
| Art consistency | Mixed: pixel-art goat, flat-vector farm, **photographic** dialogue portraits |
| Audio | **None.** No sound or music assets exist |
| Fonts | None. All text is the built-in font scaled up |
| Security systems (lasers, cameras, alarm meter) | Not implemented |
| Antagonist (Mr. Bear) | Only appears as a dialogue portrait. His NPC and cutscene exist but cannot be reached |
| Repo hygiene | A stale macOS build is committed. Icons are missing. Windows exe metadata is still the template default |

---

## 2. Project Facts

| Item | Value |
|---|---|
| Project file | `Goat Robs a Bank.yyp` |
| Format | `$GMProject v1`, resourceVersion 2.0, `templateType: game` |
| IDE version | **2026.0.0.16** (from `.yyp` MetaData). The runtime version is not pinned in the project |
| GML mode | `isEcma: false` (standard GML with methods, structs and `function`) |
| Game speed | 60 FPS (`options_main.yy`) |
| Base resolution | 1366 × 768. Views are 1366 × 768 in every gameplay room |
| Texture groups | 1 (`Default`, 2048² pages on Windows) |
| Audio groups | 1 (`audiogroup_default`), **empty** |
| Included files | None |
| Extensions, prefabs, libraries | None (`ForcedPrefabProjectReferences: []`, `LibraryEmitters: []`) |
| External dependencies | **Runtime: none.** Dev tools: Python 3 + Pillow + NumPy (only for `tools/*.py`) |
| IDE resource folders | None (`Folders: []`). Everything sits flat in the asset browser |
| Save files | `goat_upgrades.ini` (progress) and `goat_settings.ini` (settings), both in the runner's save directory |
| Git | `.gitignore` and `.gitattributes` are present |

### Resource counts

| Type | Count |
|---|---|
| Rooms | 5 |
| Objects | 31 |
| Scripts | 2 (exporting 15 global functions) |
| Sprites | 44 |
| Tilesets | 0 |
| Sounds | 0 |
| Fonts | 0 |
| Paths, sequences, timelines, shaders | 0 |
| GML | ~6,400 lines in 98 files |

---

## 3. Architecture

### 3.1 System diagram

```mermaid
flowchart TB
    subgraph Global["Global state — scrGameState.gml"]
        GS["game_state_init()<br/>global.bank_balance / heists_completed / best_haul / jobs_unlocked<br/>global.upgrades[] · global.farm_upgrades[] · global.flags{}"]
        SAVE[("goat_upgrades.ini")]
        GS <-->|save_game / load_game| SAVE
        FROZEN["game_is_frozen()<br/>game_paused OR dialogue_active OR level_complete"]
    end

    subgraph Persistent["Persistent controllers"]
        PAUSE["oPauseMenu<br/>Esc menu, settings, FPS overlay"]
        SET[("goat_settings.ini")]
        PAUSE <--> SET
        SHOP["oUpgradeMenu<br/>goat + farm upgrade shop"]
    end

    subgraph Rooms
        MENU["rm_menu<br/>oMenu: title / how-to / settings / job board"]
        FARM["rm_farm<br/>oFamilyGoat, oScarecrow, oFarmUpgrades, oBarnEnter"]
        BARN["rm_barn<br/>oGoatElder (shop), oGoatScout (job board), oBarnExit"]
        BANK["Room1 — the bank heist<br/>oHeist, oWolfCop×3, oStair×3, oDoor, oSkylight,<br/>oCash/oGoldBar/oVaultLoot, oHeistExit, oBankBackdrop"]
        CUT["rm_bear_cutscene<br/>oBearCutscene (UNREACHABLE)"]
    end

    PLAYER["oPlayer<br/>movement · dash · horn · camera · take_damage"]
    HUD["oHud<br/>hearts · loot · timer · objective · tips · fade-in"]
    DLG["oDialogue<br/>portrait VN overlay, typewriter, on_complete callback"]
    HEIST["oHeist<br/>timer · loot · vault state · results card"]

    MENU -->|Continue / New Game| FARM
    FARM <-->|door triggers + global.spawn_x/y| BARN
    BARN -->|Scout: menu_open_board| MENU
    MENU -->|Job 01| BANK
    BANK -->|results → return_to_farm| FARM
    BANK -.->|first win: oWolfVaultDialogue| DLG

    PLAYER -->|creates if missing| HUD
    PLAYER -->|creates if missing| PAUSE
    BARN --> SHOP
    BANK --- HEIST
    HEIST -->|finish_heist: bank += loot| GS
    SHOP -->|purchase| GS
    FROZEN -.->|checked every Step by| PLAYER
    DLG -->|sets dialogue_active| FROZEN
```

### 3.2 Key patterns

- **Global state.** There is no manager object. `game_state_init()` is a guarded, idempotent initializer that any object can call. This lets rooms run directly from the IDE.
- **Freeze flag.** `game_is_frozen()` is the single pause gate. Gameplay objects call it at the top of Step.
- **Self-bootstrapping player.** `oPlayer` creates `oHud` and `oPauseMenu` if they are missing, so a room only needs a player instance.
- **Callbacks on dialogue.** NPCs create `oDialogue`, fill in `lines` and `speakers`, and set `on_complete`, which opens the shop, the job board, and so on.
- **Data-driven upgrades.** Upgrades are arrays of structs in `game_state_defaults()`. Buying one unlocks the next in its list.
- **Stairs as analytic slopes.** `oStair` only draws. Actors call `stair_surface_at()` to snap to the slope. This avoids slope collision masks.
- **Procedural art.** The bank (`oBankBackdrop`, 713 lines), stairs, HUD hearts, menus, results card and cutscene office are all drawn with primitives every frame.

---

## 4. How the Game Currently Plays

### 4.1 Flow

1. **rm_menu (title).** START GAME or CONTINUE, NEW GAME (with confirmation), HOW TO PLAY, SETTINGS, QUIT.
2. **rm_farm.** Tips teach walking and jumping. Mama Goat (`oFamilyGoat`) gives dialogue that reacts to what you have bought. Walk into the barn door.
3. **rm_barn.**
   - **Elder:** intro dialogue once, then the upgrade shop. TAB switches between the Goat and Farm tabs.
   - **Scout:** dash tutorial gate. The first talk spawns the training scarecrow on the farm. Dash through it twice, then return. The Scout then opens the job board.
4. **Job board** (rm_menu, "levels" screen). Job 01 is playable. Jobs 02–05 show LOCKED or COMING SOON.
5. **Room1 — the heist** (1920 × 4096, vertical cutaway, 2:30 timer):
   - Start on the roof. Dash across the **skylight** to break in.
   - Office floor: cash, gold, and a breakable door.
   - Three long staircases lead down through the security landing and the antechamber to the vault floor.
   - Smash the **vault door** (dash or horn) and grab `oVaultLoot`. This opens the exit and spawns a backup guard.
   - Climb one flight to the **sewer hatch** (`oHeistExit`) in the antechamber.
6. **Results card.** On a win, loot goes to the bank and a "Daily Bleat" headline appears. On a loss (caught or out of time), the loot is gone.
7. **First win only:** the wolf reports the robbery to the Bear (`oWolfVaultDialogue`).
8. Back to rm_farm. Spend money, then repeat. Each completed heist raises `security_level`, which adds up to 3 extra guards with longer sight and faster chase on replays.

### 4.2 Failure and return paths

| Event | Result |
|---|---|
| HP reaches 0 in a heist | `fail_heist("BUSTED!")`, loot lost, results card, back to farm |
| HP reaches 0 outside a heist | `room_restart()` (nothing can currently damage you outside a heist) |
| Timer reaches 0 | `fail_heist("TIME'S UP!")` |
| Pause → Restart | `room_restart()`, loot lost |
| Pause → Quit to Title | `room_goto(rm_menu)`, loot lost |
| Esc on job board | Returns to the barn next to the Scout |

### 4.3 Controls (as implemented)

| Action | Input | Notes |
|---|---|---|
| Move | A / D or ← / → | |
| Jump | W or ↑ | Variable height (release early), 6-frame coyote time, 6-frame jump buffer |
| Double jump | W in mid-air | Requires the DOUBLE JUMP upgrade |
| Dash | Shift | Horizontal only, 10 frames at 14 px/frame, 30-frame cooldown. Breaks doors, skylight and scarecrow; damages guards |
| Horn throw | Left click | Aims at the mouse. Boomerangs back. One horn at a time. Requires the HORN THROW upgrade |
| Charged throw | Hold right click | **Dead code.** The `charge` upgrade does not exist in the shop |
| Spirit Form | Q | **Dead code.** The `spirit` upgrade does not exist in the shop |
| Talk / interact | E | Near an NPC |
| Advance dialogue | E / Enter / Space / Left click | Esc skips |
| Pause | Esc | |
| Shop tabs | Tab | Shop navigation is A/D plus Enter (keyboard only) |
| Hide tips | H | |
| Menu navigation | W/S or ↑/↓, Enter/Space, mouse | |

---

## 5. Inventory

### 5.1 Rooms (in room order)

| Room | Size | Contents | Notes |
|---|---|---|---|
| `rm_menu` | 1366×768 | `oMenu` | First room. No views |
| `rm_farm` | 1920×768 | player, family goat, scarecrow, farm upgrades, barn trigger, nav arrow, 3 blockers | Background `sFarmBG`. View 0 uses built-in follow on `oPlayer` |
| `rm_barn` | 1366×768 | player, Elder, Scout, exit trigger, nav arrow, 3 blockers | Background `sBarnBG`. Built-in follow on `oPlayer` |
| `Room1` | 1920×4096 | heist controller, player, 3 guards, 5 arrows, 3 stairs, 8 blockers, 2 doors, skylight, 18 cash, 5 gold, vault loot, exit, backdrop | The only bank. No tile or asset layers. Camera driven by `oPlayer` |
| `rm_bear_cutscene` | 1366×768 | `oBearCutscene` | **Unreachable.** Nothing calls `room_goto` on it |

### 5.2 Objects

| Object | Parent | Role |
|---|---|---|
| `oPlayer` | — | Movement, dash, jump, horn, damage, animation state, camera. Mask is `sPlayer` |
| `obj_horn_bullet` | — | Boomerang projectile. Collision events with `oWall` and `oWolfCop` |
| `oWolfCop` | — | Guard state machine: idle, patrol, chase, attack, stunned, dead. Vision cone plus line of sight |
| `oHeist` | — | Per-run heist controller (timer, loot, vault, results card, escalation) |
| `oHud` | — | GUI: hearts, loot, timer, objective, "SPOTTED!", contextual tips, room fade-in |
| `oCash` | — | Pickup (value 50). Proximity collect |
| `oGoldBar` | `oCash` | Value 250 |
| `oVaultLoot` | `oCash` | Value 1000. Triggers `on_vault_looted` |
| `oHeistExit` | — | Sewer hatch. Locked until the vault is looted |
| `oWall` | — | Base solid |
| `oBankBlocker`, `oFarmBlocker` | `oWall` | Invisible collision |
| `oDoor` | `oWall` | Breakable solid (hp 2) |
| `oSkylight` | `oDoor` | Breakable glass entry |
| `oStair` | — | Visual staircase. Geometry is read by `scrStairSurface` |
| `oNavArrow` | — | Bobbing waypoint arrows that reverse after the vault |
| `oBankBackdrop` | — | Draws the whole bank interior with primitives |
| `oMenu` | — | Title, how-to, settings, new-game confirmation, job board |
| `oPauseMenu` | — (persistent) | Pause menu, settings persistence, FPS overlay |
| `oUpgradeMenu` | — (persistent) | Shop UI and purchasing |
| `oDialogue` | — | Visual-novel dialogue overlay |
| `oGoatElder` | — | Shop NPC |
| `oGoatScout` | — | Job board and tutorial NPC |
| `oFamilyGoat` | — | Mama Goat, with reactive dialogue |
| `oScarecrow` | — | Dash tutorial dummy |
| `oFarmUpgrades` | — | Draws grass and sprinkler upgrades on the farm |
| `oBarnEnter`, `oBarnExit` | — | Room transition triggers |
| `oWolfVaultDialogue` | — | One-shot setup for the wolf's report |
| `oBearNPC` | — | **Unused.** Never placed or spawned |
| `oBearCutscene` | — | **Unused.** Its room is unreachable |

### 5.3 Scripts

| Script | Functions |
|---|---|
| `scrGameState` | `game_state_init`, `game_state_defaults`, `game_new`, `game_has_progress`, `spent_on_goat`, `spent_on_farm`, `flag_get`, `flag_set`, `flag_clear`, `save_game`, `load_game`, `upgrade_owned`, `game_is_frozen`, `frames_to_clock`, `gui_text` |
| `scrStairSurface` | `stair_surface_at`, `stair_top_y` |

### 5.4 Sprites

| Group | Sprites | Notes |
|---|---|---|
| **Player (side view)** | `sGoatIdle` (4f), `sGoatWalk` (6f), `sGoatRun` (6f), `sGoatJump` (4f), `sGoatThrow` (5f), `sGoatHurt` (2f) | 128×128, origin (64,90). Generated by `tools/build_player_animations.py` from `design/goat_concept_sheet.png` |
| **Player (legacy, front view)** | `sPlayer` (64×64) | Original horned goat. Still the player's **collision mask**, the title-screen goat, and the body sprite for Elder, Scout and Mama Goat (tinted) |
| Enemies | `sWolfCop` (64×64, 1 frame) | The same frame for every state |
| Pickups and props | `sCash`, `sGoldBar`, `sVaultLoot`, `sDoor`, `sSkylight`, `sHeistExit` (2f), `sNavArrow` (3f), `sExitArrow`, `sAlertIcon` (2f), `Horn`, `sWall`, `sSprinkler`, `sScarecrow` | |
| Backgrounds | `sFarmBG` 1920×768, `sBarnBG` 1366×768, `sFarmGrassDead`, `sFarmGrassLush` | Flat-vector style |
| Menus | `sMenuSplash`, `sMenuLevels` (1366×768) | Vault-door art |
| Portraits | `sPortraitGoat`, `sPortraitBear`, `sWolfHeadStory` (520×520) | Originally **real-world photographs** (see §6, B1). Now placeholders upscaled from in-game sprites |
| NPC accessories | `sElderBeard`, `sScoutCap`, `sPromptBubble_L`, `sPromptBubble_S` | |
| Bear | `sBearOffice` (3f), `sBearNPC` (pixel art since the rebrand) | `sBearOffice` is pixel-art Mr. Bearington (crown, burgundy fur coat). It still has paper-photo edges. Used only in the unreachable cutscene |
| Upgrade icons | `sUpgradeDash`, `sUpgradeHorn`, `sUpgradeDoubleJump`, `sUpgradeCharge`, `sUpgradeSpirit` | The last two are unused |
| **Unused** | `sLogo`, `sPlayerR` (17×24, 32 frames), `sUpgradeMenuBG`, `sUpgradeCharge`, `sUpgradeSpirit` | No references in GML or room or object metadata |

### 5.5 Other files

| Path | Purpose |
|---|---|
| `tools/build_player_animations.py` | Cuts poses from the concept sheet, rigs legs and tail, generates in-between frames, and writes `.yy` files and PNGs. Modifies the `.yyp` |
| `tools/build_scarecrow.py` | Procedurally draws `sScarecrow` and writes the `oScarecrow` resource |
| `design/*.png, *.gif` | Concept sheet, animation preview, scale check |
| `output/Goat Robs a Bank/` | **Stale macOS build** (`game.ios`, `game.zip`, `options.ini` with DisplayName "Pixel Game"), dated 2026-10-21. Should not be under version control |
| `options/*` | Platform option files for 14 targets. Only `main` and `windows` contain files. `options/windows/icons/` and `options/main/template_icon.png` are **missing** |

---

## 6. Bugs and Technical Concerns

Severity: **High** means it blocks release goals or carries legal or build risk. **Medium** means a real defect or a structural blocker. **Low** means cleanup or polish.

### High

| ID | Issue | Location | Detail |
|---|---|---|---|
| B1 | **Photographic portraits of unknown origin** | `sPortraitGoat`, `sPortraitBear`, `sWolfHeadStory` | Real animal photos cut out onto white. There is no source or licence record. This is a licensing risk for a public release, and it clashes with the pixel-art cast. Replace before publishing the repo publicly, or document the licence. **Resolved in Phase 0:** replaced with placeholders made from in-game sprites before the first commit. |
| B2 | **Heist logic hard-coded to Room1** | `oHeist/Create_0.gml:29-31,66`, `get_objective()` | Escalation guard spawns `(1550,1952)`, `(1600,3232)`, `(450,2592)`, the backup guard at `(350,2592)`, and objective thresholds like `_player.y > 2700` are literals. Any second bank level would spawn guards in walls and show the wrong objectives. **This blocks levels 2–5.** |
| B3 | **Cannot verify the build on this machine** | — | GameMaker is not installed here, so nothing in this audit has been compiled. Phase 1 must start with an IDE open-and-run pass. |
| B4 | **Missing platform icons** | `options/windows/icons/icon.ico`, `options/main/template_icon.png` | Referenced by the options files but absent from the project. Windows export may fail or fall back to defaults *(verify in IDE)*. |

### Medium

| ID | Issue | Location | Detail |
|---|---|---|---|
| B5 | Guard methods rebuilt every frame | `oWolfCop/Step_0.gml:113-273` | `do_patrol`, `do_chase`, `check_sight` and `do_attack` are defined at the **bottom of Step**, so each guard allocates 4 new method closures 60 times a second. It only works because the first state is `idle`, which calls none of them. Move them to Create. |
| B6 | Guard knockback and hop ignore walls | `oWolfCop/Create_0.gml:155`, `Step_0.gml:178` | `x += dir * 4` on stun and `y -= 8` on hop have no collision checks, so guards can be pushed into walls or ceilings. |
| B7 | Two cameras fight in farm and barn | `rm_farm`/`rm_barn` view settings and `oPlayer/Step_0.gml:285-300` | The rooms use built-in view follow on `oPlayer`, while `oPlayer` also lerps the camera by hand. The built-in follow wins, so the smoothing does nothing there. Room1 has no follow object, so it gets the smooth camera. The camera behaves differently between rooms. |
| B8 | Whole bank redrawn every frame | `oBankBackdrop/Draw_0.gml` | About 460 primitive draw calls and nested loops cover the entire 1920×4096 room every frame, including off-screen areas. That is fine on desktop today, but it does not scale, can't be edited visually, and can't be reused per level. |
| B9 | Dead upgrade code | `oPlayer/Step_0.gml:10-16,245-254`, `oWolfCop/Create_0.gml:93`, `oPlayer/Draw_0.gml:9-19` | Charge Attack and Spirit Form are fully coded, but `charge` and `spirit` were removed from `global.upgrades`. `upgrade_owned()` always returns false, so this code never runs. Their icon sprites are also orphaned. Decide whether to restore or remove them. |
| B10 | Unreachable antagonist content | `oBearNPC`, `oBearCutscene`, `rm_bear_cutscene` | Mr. Bear's NPC (with dialogue) and the roughly 27-second office cutscene are built but cannot be reached. The game's villain therefore never appears in the world. |
| B11 | Volume setting does nothing | `oPauseMenu`, `oMenu` | `audio_master_gain` works, but there is no audio in the project. |
| B12 | Unsupported glyph | `oGoatElder/Create_0.gml:43` | The em dash in "hide — I can" is outside the built-in font's ASCII range and will not render as intended *(verify in IDE)*. |
| B13 | Template build metadata | `options_windows.yy` | Executable `com.gamemaker.exe`, company "YoYo Games Ltd", product "com.gamemaker". The Mac build shows "Pixel Game" and `com.company.game`. |
| B14 | Build artifacts in the source tree | `output/` | About 2 MB of compiled macOS output. Add to `.gitignore` and leave out of the new repository. |

### Low (cleanup and polish)

| ID | Issue | Detail |
|---|---|---|
| L1 | Duplicated text helper | `draw_ui_text` is copied into `oMenu`, `oPauseMenu`, `oUpgradeMenu` and `oDialogue`, alongside the global `gui_text`. |
| L2 | Duplicated NPC logic | Elder, Scout, Family and Bear each repeat the proximity check, E-to-talk, prompt bubble and the identical `GOAT` speaker struct. A `parNPC` parent would remove about 150 lines. |
| L3 | Naming inconsistencies | `obj_horn_bullet` and `Horn` break the `oX`/`sX` convention. `Room1` should be `rm_bank_01`. |
| L4 | No IDE folders | All 82 resources sit flat in the asset browser. |
| L5 | Magic numbers | Camera start offsets `683/300` assume 1366×768. `oStair` sets `w=700`, `h=640` for every flight. Spawn points (`220,608`, `1320,608`, `880,608`) are inline literals. |
| L6 | Two goat designs | The side-view bandana goat is used in gameplay. The front-view horned goat (`sPlayer`) is used on the title screen and, tinted, for every goat NPC. |
| L7 | Inconsistent shop input | Every other menu supports the mouse; the upgrade shop is keyboard only. |
| L8 | Escape handling depends on instance order | Shop-close versus pause-open on the same Escape press relies on `oPauseMenu` stepping before `oUpgradeMenu`. It works now but is fragile. |
| L9 | One-frame enemy art | `oWolfCop` defines five `sprite_*` slots, all set to `sWolfCop`, and has no animation. |
| L10 | No font assets | Scaled built-in font plus a "fake bold" double draw gives soft, blurry text at large scales. |
| L11 | Guard attack wind-up | The guard first-attack wind-up is 60 frames because `set_state("attack")` resets the cooldown. This may be intended, but it should be tuned deliberately. |
| L12 | GUI layout assumes 1366×768 | Many GUI y-coordinates are hard-coded, such as 740 and 686. There is no `display_set_gui_size`. Check fullscreen on 16:10 and ultrawide *(verify in IDE)*. |
| L13 | Generated animation quality | Walk and run frames come from cut-and-swing leg rigging of one still pose. The preview shows smeared or torn legs on later run frames. Fine as a prototype, but it limits Phase 2. |

### Not a bug (checked and fine)

- The wall collision `while` loops cannot spin forever: `sign(0)` exits immediately, and vertical collision is guarded by `vsp != 0`.
- `flag_set()` writes to disk only on the first set, so calls made every frame do not cause repeated file I/O.
- A horn hits each guard or door at most once per throw (`hit_list`).
- A dash hits each guard at most once per dash (`dash_hits`).
- Pause, dialogue and results correctly freeze the player, guards, pickups, timer and the projectile's `speed`.
- Older saves migrate safely past the newer scarecrow tutorial gate.

---

## 7. Code Quality Notes

**Strengths**
- Consistent header comments that explain why the code is the way it is, not just what it does.
- Defensive initialization, so rooms can run on their own.
- Good game-feel basics: coyote time, jump buffer, variable jump, dash ease-out, hit-once lists and one-frame input swallowing on menu close.
- Save data is struct-driven: adding a flag or upgrade is a one-line change.

**Weaknesses**
- Level-specific data lives in general-purpose objects (B2).
- Art is mostly code. That works for prototyping but blocks environment iteration (B8).
- There are no parent objects for NPCs or enemies, so behaviour is copied rather than inherited.
- There is no audio layer at all, so audio needs a small manager before content can be added.

---

## 8. Audit Limitations

- Nothing was compiled or run. Runtime behaviour was inferred from the code.
- No screenshots were captured. The README needs real captures once the project runs in the IDE (`docs/screenshots/`).
- The origin of most art could not be determined from the files. See `ASSET_CREDITS.md`.
