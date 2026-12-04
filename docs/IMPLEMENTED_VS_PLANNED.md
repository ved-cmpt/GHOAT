# GHOAT — Implemented vs Planned

This compares the game's design plan with what the code actually does as of the 2026-12-02 audit. Status comes from reading the source; nothing has been confirmed by running the game yet (see `PROJECT_AUDIT.md` §8).

**Legend:** ✅ Implemented · 🟡 Partial or prototype · 🔒 Built but unreachable or disabled · ❌ Not implemented

## Phase A — Bank Heist

| Planned feature | Status | Evidence and notes |
|---|---|---|
| 2D side-scrolling movement | ✅ | `oPlayer/Step_0.gml`. Walk speed 4, with smooth camera in the bank |
| Jumping and platforming | ✅ | Variable jump, coyote time, jump buffer, terminal velocity. The bank is mostly stairs and floors, with little actual platforming |
| Horn throwing / ranged combat | ✅ | `obj_horn_bullet`: mouse-aimed boomerang, 900 px range, one hit per target. Needs the HORN THROW upgrade |
| Melee / dash attack | ✅ | Dash damages guards (2), breaks doors and glass. This is the starter ability |
| Enemy attacks and player health | ✅ | 3 HP, 60-frame invincibility, knockback, hurt animation |
| Money collection | ✅ | Cash $50, gold bar $250, vault sack $1000, with floating "+$" popups |
| Bank security systems | 🟡 | Guards with vision cones and line of sight, breakable skylight and doors. Nothing else yet |
| Lasers | ❌ | No objects or code |
| Surveillance cameras | ❌ | No objects or code |
| Robbery timer | ✅ | 2:30. Turns red and pulses in the last 30 s. Expiry fails the heist |
| Alert / detection indicator | 🟡 | A per-guard "?" or "!" icon plus a HUD "SPOTTED!" flash. There is no global detection meter and no alarm escalation |
| Escape objective | ✅ | The sewer hatch unlocks after the vault is looted, and a backup guard spawns |
| Reach valuable locations (vault) | ✅ | Breakable vault door plus loot |
| Risk vs reward (stay longer, earn more) | 🟡 | Loot is only kept if you escape, and extra cash is optional. There is no growing pressure over time beyond the hard timer |
| ~5 heist levels | 🟡 | **1 of 5.** The job board lists five jobs; jobs 2–5 have no room |
| Each bank with its own identity | ❌ | Only one bank exists |
| Difficulty progression | 🟡 | Replays add up to 3 extra guards with better sight and speed |

## Phase B — Farm / Hideout

| Planned feature | Status | Evidence and notes |
|---|---|---|
| Return to farm after a heist | ✅ | `oHeist.return_to_farm()` |
| Spend collected money | ✅ | Elder's shop (`oUpgradeMenu`) |
| Ability upgrades | ✅ | Dash (starter), Horn Throw ($500), Double Jump ($1200) |
| Extra abilities | 🔒 | Charge Attack and Spirit Form are fully coded in `oPlayer`, but they were removed from the shop list. **Decision:** keep them; test and restore in Phase 4 |
| Equipment | ❌ | |
| Costumes | ❌ | The Scout's cap and Elder's beard are NPC cosmetics only |
| Different goat types (speed / toughness / combat) | ❌ | One playable goat |
| Farm improvements | 🟡 | Five farm upgrades can be bought. **Only Grass and Sprinkler change the visuals**; Fence, Coop and Paint only change Mama Goat's dialogue |
| Farm goes from gloomy to bright | 🟡 | Only the grass changes from dead to lush. The base farm art is already bright and sunny |
| Prepare for the next heist | ✅ | The Scout opens the job board |
| Save / load | ✅ | INI save covering balance, upgrades, farm, flags and settings. Continue and New Game included |
| Level unlocks | 🟡 | The `jobs_unlocked` counter exists, but there are no levels to unlock |

## Story and Characters

| Planned feature | Status | Evidence and notes |
|---|---|---|
| Goat protagonist | ✅ | Side-view pixel goat with mask, horns, red bandana and saddlebag. Six animation sets |
| Goat family | 🟡 | Mama Goat with reactive dialogue. Elder and Scout NPCs. All of them reuse the old front-view `sPlayer` sprite, tinted |
| Mr. Bearington (antagonist) | 🔒 | A pixel sprite (`sBearOffice`), an NPC object and a cutscene all exist, but **none can be reached in play**. He appears only as a photographic dialogue portrait |
| Wolf security guards | ✅ | `oWolfCop`. One static frame, with no walk or attack animation |
| Newspaper articles | 🟡 | A single "THE DAILY BLEAT" headline line on the win screen. Two variants |
| Family reactions | ✅ | Mama Goat's dialogue changes with what you have bought |
| Opening story / intro | 🟡 | Mama Goat's first conversation sets up the rent and the Bear |
| Ending / final boss | ❌ | |

## Presentation

| Planned feature | Status | Evidence and notes |
|---|---|---|
| Main menu | ✅ | Title, Continue/New, How to Play, Settings, Quit |
| Level select | ✅ | Job board |
| Settings | ✅ | Volume, fullscreen, FPS counter, tips |
| Pause menu | ✅ | Resume, settings, restart, quit to title |
| HUD (health, money, timer, objective) | ✅ | Drawn with primitives and the built-in font |
| Game-over and victory screens | ✅ | Shared results card |
| Tutorial | ✅ | Contextual tips (can be turned off) plus the scarecrow dash lesson |
| Transitions | 🟡 | Fade-to-black in menus and fade-in on room start. Room exits cut abruptly |
| Background music | ❌ | **No audio assets at all** |
| Sound effects | ❌ | |
| Particles and VFX | 🟡 | Built-in `ef_explosion` and `ef_spark` only, plus hit flashes |
| City environment | ❌ | Seen only through windows in the bank backdrop |
| Bank interior art (marble, chandeliers, vault, monitors) | 🟡 | Present, but drawn procedurally in `oBankBackdrop` rather than built from tiles or sprites |
| Consistent art style | ❌ | Pixel-art characters, flat-vector farm and barn, photographic portraits |
| Custom fonts | ❌ | |
