# GHOAT — Overhaul Report (Stages 1–6)

**Date:** 2026-12-03 · **Repository:** https://github.com/ved-cmpt/GHOAT · **Baseline:** verified by the owner in GameMaker 2026.1.1.34

All six stages were completed autonomously while the owner was away. Every decision is logged with its reasoning in [`DECISIONS.md`](DECISIONS.md), and every play test is in [`TEST_PLAN.md`](TEST_PLAN.md). All six stages were play-tested and merged into `main` on 2026-12-04.

## Stages and branches

| # | Stage | Branch → base | Status |
|---|---|---|---|
| 1 | Bugs, UX and gamepad support | `fix/core-ux` → `main` | Merged |
| 2 | Guard AI | `feat/guard-ai` → `fix/core-ux` | Merged |
| 3 | Art direction (docs) + menus and UI redesign | `feat/ui-redesign` → `feat/guard-ai` | Merged |
| 4 | Farm, barn and bank environments | `feat/level-redesign` → `feat/ui-redesign` | Merged |
| 5 | Audio, plus this report | `feat/audio` → `feat/level-redesign` | Merged |
| 6 | Polish pass after the first play test | `feat/polish-pass` → `feat/audio` | Merged |

Each branch was cut from the previous one, so each pull request showed only its own stage. They were merged in order with merge commits.

---

## What changed, stage by stage

### Stage 1 — Bugs and UX (`fix/core-ux`)
- **Input layer** (`scrInput`, `oInput`): named actions for keyboard, mouse, Xbox and PlayStation pads.
  - On-screen prompts switch to the last device used: key caps, coloured A/B/X/Y buttons, or drawn ✕○□△.
  - Final controls: jump on Space/W/↑ or A/✕. Dash on Shift, X/□ or RB/R1. Throw on click (aimed), F, or RT/R2 (right-stick aim). Interact on E or Y/△. Pause on Esc or Start.
- **NPC prompts** (`scrInteract`): one shared system. Only the nearest NPC answers. Name plates are always shown, and a faint prompt appears from a distance and turns solid when E will work.
- **Barn overlap:** the goat's long hint is now a HUD toast instead of text over its head.
- **Job board:** the Scout shows BOARD LOCKED or JOB BOARD, plus an arrow once the board is open.
- **Pause menu:**
  - Opens on RESUME.
  - "Quit to Title" is renamed **MAIN MENU**, with a "LOOT IS LOST" warning in heists.
  - RESTART only appears in heists.
  - Fixed: the ESC that closed the shop or skipped a conversation could also reopen the pause menu on the same frame.
- **VAULT / DEPOSITORY:** the overlap is fixed.

### Stage 2 — Guard AI (`feat/guard-ai`)
- **State machine:** patrol → suspicious (a "?" meter that fills faster up close) → chase → search (the last known spot) → return, plus a telegraphed attack, stun and KO.
- **Memory:** chasers keep tracking the goat for 2.5 s or more after losing sight.
- **Coordination:** radio alerts send nearby guards to search. Dashes, broken doors and glass, and the alarm make noise.
- **Difficulty:** `apply_difficulty(level)` scales senses, speed, memory, search time, radio range and attack wind-up.
- **Readability:** a vision cone that stops at walls and changes colour with the guard's state.
- **Audit fixes:** B5 (methods rebuilt every frame) and B6 (knockback and hop into walls).

### Stage 3 — Art direction (`docs/ART_DIRECTION.md`)
- References studied (not copied): Katana ZERO, Monaco, Dead Cells, Celeste, Owlboy.
- Three palettes proposed. **Chosen: "Night Ledger"**: soot blacks, bone text, one vault-red accent, ember for warnings. No blue or gold.
- UI style: notched "bank ticket" panels, text-list menus with a red bar, pixel fonts at whole-number scales.

### Stage 4 — Menus and UI (`feat/ui-redesign`)
- **`scrUI`** holds the whole look: palette tokens, three Kenney CC0 pixel fonts converted to sprite fonts, and shared panels, menu rows and sliders.
- **Title:**
  - The splash shows the night city with Bearington Central, sweeping searchlights, rain, and the goat on a rooftop.
  - A short menu, where **START GAME** opens Continue / New Game.
- **Story intro:** six generated panels built from the real goat, bear and wolf sprites. About 2 minutes, skippable. Plays before a New Game and from STORY. Script in `docs/STORY.md`.
- **How to Play:** an animated demo per topic, plus control badges.
- **Job board:** five circular nodes on a route (open, done, locked, coming soon) with a details card. Works with keys, pad and mouse.
- **Restyled:** HUD (with the **bank balance in red**), pause menu, results card (with "THE DAILY BLEAT" clipping), shop (now with mouse support) and dialogue.

### Stage 5 — Environments (`feat/level-redesign`)
- **`scrHeistConfig`:** per-bank time limit, guard level, hires, backup guard, objectives and headlines, so `oHeist` has no hard-coded coordinates (B2).
- **`oSceneDecor`:** set dressing layered over the untouched backgrounds and rooms.
  - **Farm:** props, flowers, butterflies, foreground tufts.
  - **Barn:** colourful clutter, light shafts, lantern pools, dust, foreground depth.
  - **Bank:** a lighting pass, dust and a vignette.
- **Pickups:** glow, bob, glint, and a pop-and-sparkle collect. The "+$" popup is kept.

### Stage 6 — Audio (`feat/audio`)
- 38 sounds:
  - 27 Kenney CC0 effects.
  - 2 CC0 chiptunes by Juhani Junkala (heist and escape).
  - 9 synthesised by `tools/build_audio.py`: whooshes, siren, alert, jingles, and menu and farm loops.
- **`scrAudio` / `oAudio`:**
  - Pitch-varied effects and crossfading music per place, ducked under menus.
  - The vault alarm loop, ticks in the last ten seconds, and win/lose jingles.
- **MUSIC and SOUND FX sliders** next to MASTER, saved with the settings.

---

## How the work was verified

GameMaker LTS 2026 is installed here, but the command-line compiler (Igor) refuses to compile without a logged-in licence. Two substitutes were used on **every stage**:

1. **Igor's project loader**, which parses the `.yyp` and every `.yy` with GameMaker's own schema and stops on any error. All five branches reach `SUCCESSFUL LOAD AND LINK`. It was also used to discover the exact `$GMSound` v2 schema field by field.
2. **A static GML checker** (Node + acorn, kept outside the repository). It transpiles GML to JavaScript for a syntax parse, checks every call and identifier against the runtime's `GmlSpec.xml` (built-ins and argument counts), plus project symbols, undeclared `_locals`, event files versus event lists, `.yyp` registration, and user names that shadow built-ins.
   - It reports **0 findings** on every branch.
   - It was proven against deliberately broken code, and the untouched baseline is clean.

Visual work was previewed by compositing the generated art over the real backgrounds, and by mock-rendering the title layout with the real fonts and coordinates.

**These checks catch structure, syntax and naming errors. They cannot prove runtime behaviour.** Please run the test checklist below in the IDE.

---

## Known risks

| Risk | Why | What to do if it shows up |
|---|---|---|
| **Runtime errors not caught statically** | No licensed build could run. The checker can't see logic errors such as a variable read before it is set | Run the smoke test below with the Output window open. Each error names the object and line |
| **Sprite-font spacing** | Proportional widths come from each glyph's pixels. The space glyph carries two near-invisible pixels so it isn't zero-width | If words run together, set `prop` to `false` in `ui_init()` (`scrUI`) for monospaced text |
| **Performance** | Each guard's vision cone uses about 60 `collision_line` checks per frame. Lighting adds additive circles. The bank backdrop was already heavy (B8) | Turn on SHOW FPS. If the heist drops below 60, lower `_rays` in `oWolfCop/Draw_0.gml` or the light pool count in `oSceneDecor` |
| **IDE upgrade on open** | The project was saved by IDE 2026.0.0.16 and you run 2026.1.1.34. New `.yy` files follow the format Igor accepts, but the IDE may reformat some files | Commit any reformatting as a separate "IDE format update" commit |
| **Gamepad family detection** | PlayStation is detected from the description or GUID (vendor 054C). Unusual drivers may show Xbox labels | Cosmetic only. Inputs still work |
| **Music style mix** | The menu and farm loops are synthesised. The heist and escape are chiptunes by another composer | Swap tracks in `tools/build_audio.py` (`JUNKALA` / `synth`) and re-run it |
| **`oBearNPC` is unreachable** | Mr. Bearington's NPC is built but placed in no room. Its photo sprite was replaced with pixel art (`tools/build_bear_npc.py`) | Place it in a level or cutscene, or remove it (audit B10, Roadmap 8.2) |
| **Old UI sprites unused** | `sMenuSplash`, `sMenuLevels`, `sUpgradeMenuBG` and `sPromptBubble_*` are no longer drawn but were kept | Remove in Roadmap 8.2 once you approve |

**Audit status:**
- **Resolved:** B2, B5, B6, B11, B12, B13, L2, L6 (title), L7, L8, L10, L11. L1 is partly resolved: the old `draw_ui_text` copies now delegate to `scrUI`.
- **Still open:** B3, B4, B7, B8, B9, B10, L3, L4, L5, L9, L12, L13.

---

## Assets used

| Asset | Source | Licence |
|---|---|---|
| Kenney Mini Square, Kenney Pixel, Kenney High Square fonts | kenney.nl/assets/kenney-fonts | CC0 1.0 |
| 27 sound effects | Kenney: Interface Sounds, UI Audio, Impact Sounds, Digital Audio, Casino Audio | CC0 1.0 |
| `mus_heist`, `mus_escape` | Juhani Junkala, "5 Action Chiptunes" (OpenGameArt) | CC0 1.0 |
| Title backdrop, story panels, farm and barn props | Generated by `tools/build_ui_assets.py` and `tools/build_scene_assets.py` | Original to this project |
| 9 synthesised sounds and loops | Generated by `tools/build_audio.py` | Original to this project |

Every file is listed individually in [`ASSET_CREDITS.md`](ASSET_CREDITS.md). Every licence was read on the asset's official page and in its bundled licence file. **Nothing needs to be downloaded by hand.** To regenerate assets, see the docstrings at the top of each tool (they need Pillow, numpy, soundfile, and scipy optionally).

---

## Step-by-step test checklist

Test on `feat/audio`, which has everything, or PR by PR. The detailed per-stage lists are in [`TEST_PLAN.md`](TEST_PLAN.md). This is the 15-minute smoke test. Keep the Output window open: **any red error is a failure**. Note the object and line it names.

1. **Open** `Goat Robs a Bank.yyp` in GameMaker 2026.1.1.34. There should be no missing-resource warnings. Press **F5**.
2. **Splash:** the night city, searchlights, rain, the goat on the roof, and the noir music. Press Enter, or A on a pad.
3. **Title:** move with W/S, the d-pad and the stick, and hear the menu sounds. Open **SETTINGS**: change MASTER, MUSIC and SOUND FX (drag and use the arrows), toggle FULLSCREEN, then go back.
4. **HOW TO PLAY:** step through all eight topics and check that every demo animates.
5. **STORY:** watch two panels, then press Esc to skip.
6. **START GAME → NEW GAME** (confirm if asked). The story plays. Skip it. The farm loads with farm music.
7. **Farm:** the props, flowers and butterflies show, the sky and fence are unchanged, and you hear footsteps on grass. Walk to Mama Goat: the faint `[E] TALK` turns solid. Talk to her (E, or Y on a pad).
8. **Barn:** lanterns, light shafts and dust show, nothing overlaps, and the Elder and Scout plates are readable. Talk to the Scout (BOARD LOCKED), go out and dash the scarecrow twice, come back (JOB BOARD plus an arrow), and open the board.
9. **Job board:** five nodes. Pick a locked one (it shakes, with an error sound), then **Job 01**.
10. **Heist:**
    - The HUD shows red BANK, the timer and the objective.
    - Dash across the skylight (glass sound).
    - Let a guard see you from far away (the "?" meter fills), then up close (the "!" sting, the radio ring, and nearby guards come).
    - Collect cash and gold (sparkles plus "+$").
    - Pause: Resume is first, there is a RESTART JOB row, and MAIN MENU says LOOT IS LOST. Press Esc to resume.
11. **Vault:** smash the door and grab the sack (the vault jingle, the alarm loop, the escape music, and the backup guard comes). Escape through the hatch.
12. **Results card:** the ledger, red BANK BALANCE, the newspaper clipping, and the win jingle. Then the wolf's report, then the farm.
13. **Shop:** in the barn, open the Elder's shop. Hover and click cards, switch tabs with Tab, LB or a click, buy Horn Throw (purchase sound), then close with Esc. The **pause menu must not open**.
14. **Throw:** in a new heist, click to throw at the cursor, F to throw straight, and RT/R2 with the right stick to aim.
15. **Fail paths:** lose all hearts once and let the timer run out once. The ticks play in the last 10 s, then the lose jingle and LOST. The alarm stops.
16. **Persistence:** quit, relaunch, START GAME → CONTINUE. Money, upgrades and volume settings are kept.

If everything passes, merge #1 → #5 in order. If something fails, comment on the PR that introduced it (the table at the top) and I'll fix it on that branch.

---

## Polish pass test checklist

From the owner's first play test. Details and reasons are in [`DECISIONS.md`](DECISIONS.md) (P1–P9). Start a **New Game** once, so the dialogue can be checked from the first visit.

**1. Dialogue (the critical bug)**
- [ ] Farm: walk to Mama Goat and press E (or Y / Triangle). The conversation **appears**, with portraits, panels and typed text, and the HUD returns afterwards
- [ ] Barn: the Elder talks the first time, then opens the shop. The Scout's lesson and later the job board open on the **first** E press
- [ ] Win a job, then talk to Mama, the Elder and the Scout: each has new lines about the win, once. Talking again gives the normal lines
- [ ] Get busted once, then let the timer run out once: Mama, the Elder and the Scout react differently to each, and the results card shows a newspaper for both

**2. Farm**
- [ ] The dusk farm shows the sky, Bearington's skyline, hills, farmhouse, oak, silo, coop and barn. Far layers drift slower than the farm when walking
- [ ] Windows glow, the chimney smokes, fireflies drift, and the barn door is lit
- [ ] The barn door still leads into the barn. Mama Goat, the scarecrow and the BARN arrow are where they were
- [ ] Buy each farm upgrade and come back:

| Upgrade | Expected change |
|---|---|
| Greener Grass | Green grass, flowers and garden |
| New Fence | Straight new fence |
| Sprinkler | Spraying in the garden |
| Chicken Coop | A painted coop with hens |
| Fresh Paint | A red barn with a GOAT FARM sign |

**3. Barn**
- [ ] The new interior shows the red wainscot, the dusk window and doorway, and darker floors
- [ ] Hanging lights, the JOBS corkboard with red pins, the shelves of jars, the toolbox, the tool wall, the rug and the loft cat are all still there and line up
- [ ] The exit on the left still goes back to the farm

**4. Job board**
- [ ] The five nodes sit on one straight, evenly spaced line inside a panel
- [ ] All names and status lines are at the same height
- [ ] A green check sits on the 01 ring after a win, with no overlapping DONE text
- [ ] LAST SCORE no longer touches the BANK sign

**5. Shop**
- [ ] GOAT GEAR / THE FARM sit on their own row under "THE ELDER'S SHOP", with no overlap
- [ ] No coloured bars on top of the cards and no underlines. The selected card is lighter with a bone outline
- [ ] The new icons: hoof, horn, chevrons, grass, fence, sprinkler, coop and paint

**6. Panels**
- [ ] On the results card, shop, pause menu, job card and tips bar, the accent colour runs along the whole top edge, through both corner cuts. No short bars or leftover pieces

**7. Results**
- [ ] CLEAN GETAWAY! / BUSTED! / TIME'S UP! are bold and easy to read
- [ ] "THE DAILY BLEAT" and its headline are crisp dark ink on paper, on both win and loss
- [ ] The ENTER (or A / Cross) key cap is fully visible on both cards

**8. HUD**
- [ ] On the farm and in the barn, "BANK" and the red amount sit on a dark plate, crisp, with no doubled outline

---

## Dialogue pass: sweep

I walked the whole flow (title, story, farm, barn, dialogue, shop, job board, heist, results and back) in the code, looking for anything unfinished, off-style or lacking feedback.

### Found and fixed

| Area | Finding | Fix |
|---|---|---|
| Dialogue | Blurry upscaled portraits; Mama, the Elder and the Scout shared the player's portrait | Crisp 4x pixel busts per character with six expressions (Q1) |
| Dialogue | Static, silent, with an empty box for the listener | Slide in and out, breathing, bounce, shake, emotes, emphasis, per-character voices, a single box (Q2, Q3) |
| Barn | "E SHOP" prompt touching the "ELDER UPGRADES" plate | Prompt raised, clear of the plate |
| Barn | The Scout's arrow covering the shelf items | Replaced by a pulsing red outline on his plate |
| Job board | Moon clipped by the route panel | Panel moved below it |
| Shop | The farm card listed 3 of 5 improvements | All five, with prices or OWNED |
| Shop | No feedback on a purchase beyond text | The card flashes when bought (plus the existing purchase sound) |
| Bank | The roof sign said "GOAT NATIONAL BANK", but it's Bearington's bank in the story | Now "BEARINGTON BANK / FIRST BRANCH" |
| Bank | Signs drawn in the default font at fractional scales (blurry, off-style) | All signs use the pixel fonts at whole-number scales |
| Heist | Route arrows were the old bright yellow sprite | Redrawn as red pixel chevrons with labels on dark plates |
| Heist | Guard "?" / "!" used the old navy and yellow icon | Use the same emote bubbles as the dialogue |
| Heist | Hits and breaks had no physical feedback | Screen shake on getting hurt, broken doors and glass, a guard KO and grabbing the vault |
| Heist | Getting hurt was easy to miss | Red edge flash on the screen |
| Heist | Dash had no visual trail | Fading red after-images |
| Results | Totals appeared instantly | The haul counts up, with ticks |
| Farm / barn | Walking through the barn door cut instantly | A short fade-out (plus a footstep), matching the fade-in on arrival |

### Suggested next steps (not done)

1. **In-world NPC sprites:** Mama Goat, the Elder and the Scout still use the old front-view `sPlayer` goat (tinted) on the farm and in the barn. Side-view sprites that match their new portraits would finish the cast.
2. **Wolf guard animation:** `sWolfCop` is a single frame (audit L9). Walk, run, swipe, stun and KO frames would make the new AI read even better.
3. **Bank art pass:** the procedural backdrop is functional but plain next to the new farm and barn. A tile-based bank in the dusk palette is the next big visual win (roadmap 3A.2–3A.3).
4. **Expressions in the story intro:** the same portraits could narrate the six story panels.
5. **Accessibility:** a text-speed setting (instant / fast / normal) and a "reduce screen shake" toggle.
6. **Jobs 02–05:** the per-bank config, guard AI and job board are ready for the next bank.

### Dialogue pass test checklist
- [ ] **Portraits:** every portrait is sharp (no blur), in windowed and fullscreen. Mama, the Elder, the Scout, the Bear and the Wolf each have their own face
- [ ] **Expressions:** they change line by line (happy, worried, angry, surprised, smug). Emote bubbles pop above the speaker's head
- [ ] **Opening and closing:** the conversation slides in (portraits from the sides, box from below) and slides out at the end
- [ ] **Animation:** the speaker breathes, hops on a new line, and shakes on angry or shocked lines. The listener is dimmed and slightly lower, with no empty box
- [ ] **Text:** letters type out. ENTER / E / A / a click shows the whole line, and the next press moves on. Red *emphasised* words wobble
- [ ] **Voices:** each character has their own typing voice. Open, advance, close and emote sounds play. Turning SOUND FX down lowers them all
- [ ] **Barn:** "E SHOP" no longer touches "ELDER UPGRADES". The Scout's plate pulses red once the board is open, with nothing covering the shelf
- [ ] **Job board:** the moon is fully visible above the route panel
- [ ] **Shop:** the farm card lists all five improvements. Buying something flashes its card
- [ ] **Bank:** the roof sign reads BEARINGTON BANK, and every sign uses the pixel font
- [ ] **Heist:** red route chevrons, emote-style ? and ! over guards, screen shake on hits and breaks, red edge flash when hurt, dash after-images
- [ ] **Results:** the stolen amount counts up with ticks
- [ ] **Barn door:** the screen fades out before changing room, both ways
