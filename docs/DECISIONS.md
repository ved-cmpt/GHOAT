# GHOAT — Decision Log

Decisions made during the overhaul (December 2026), while the owner was away. Each one records what was decided, why, and what to change if the owner disagrees. Newest stage last.

---

## Tooling (applies to every stage)

**D0.1 — Verification without a GameMaker licence on the command line.**
GameMaker LTS 2026 is installed on this machine, but the command-line asset compiler (Igor) needs a logged-in licence, so a full build could not run headless. Instead every change was checked with:

1. **Igor's project loader**, which fully deserialises the `.yyp` and every `.yy` file with GameMaker's own schema and stops with a line-numbered error on any mistake. Every stage ends with `SUCCESSFUL LOAD AND LINK`. It then stops at the licence check, before compiling GML.
2. **A GML checker** (Node.js and the acorn parser, run from a scratch folder, not shipped). It transpiles GML to JavaScript to catch syntax errors, then checks every call and identifier against the runtime's own `GmlSpec.xml` (all built-in functions, constants and argument counts) plus every function, variable and resource in the project. It also checks that every event file matches its object's event list and that every resource folder is registered in the `.yyp`. It was validated against deliberately broken code, and the untouched baseline passes with zero findings.

This catches typos, wrong argument counts, unknown constants and malformed resources. It **cannot** catch runtime logic errors, so every PR still needs a play test (see `docs/TEST_PLAN.md`).

**D0.2 — `tools/gm_resources.py`.** New scripts, objects, sprites and sounds are created by one Python helper that writes the exact JSON layout the 2026 IDE uses and registers the resource in the `.yyp` in the IDE's own sort order. The sound schema (`$GMSound` v2) was confirmed field by field against Igor's loader.

---

## Stage 1 — Bugs and UX (`fix/core-ux`)

**D1.1 — One input layer (`scrInput` + `oInput`).** Every key check now goes through named actions (`jump`, `dash`, `interact`, `confirm`, `back`, …). `oInput` is persistent, created by `game_state_init()`, and polls the gamepad once per frame in Begin Step, so every object sees the same input. Raw `keyboard_check` calls were removed from gameplay and menus.

**D1.2 — Final control scheme** (as approved, plus the owner's later changes):

| Action | Keyboard / Mouse | Xbox | PlayStation |
|---|---|---|---|
| Move | A/D, arrows | Left stick, D-pad | Left stick, D-pad |
| Jump | Space, W, ↑ | A | Cross |
| Dash | Shift | X **or RB** | Square **or R1** |
| Throw | Left click (aim at cursor) or F (straight ahead) | **RT** (right stick aims) | **R2** (right stick aims) |
| Interact | E | Y | Triangle |
| Pause | Esc | Start | Options |
| Menu back | Esc, Backspace | B | Circle |
| Shop tab | Tab | LB | L1 |
| Hide tips | H | View | Share |

Charge Attack (hidden until Phase 4) moved to right click / LT / L2, and Spirit Form to Q / L3, so they don't collide with the new bindings.

**D1.3 — Pad detection.** The pad family comes from the controller's description and GUID (Sony's vendor id `054C`). Anything not recognised as PlayStation shows Xbox labels. PlayStation face buttons are drawn as ✕ ○ □ △ shapes with primitives, because the built-in font has no glyphs for them.

**D1.4 — "Pressing E shows no prompt or menu."** The code did open the shop and job board, but each NPC measured "close enough" with a different formula, from sprite height, and the prompt only appeared inside a small radius. It also looked different for each character: a gold bubble for the Elder and Scout, plain text for Mama Goat. Now:
- `scrInteract` measures horizontal distance on the same floor, and ranges grew slightly (Elder 130, Scout 140, Mama 120).
- Only the **nearest** character answers, so two prompts never compete.
- Every character always shows a name plate. From up to 420 px away a faint `[E] TALK` prompt appears, and it turns solid with a red underline when E will work.

**D1.5 — Barn text overlap.** The likely cause was the goat's hint text. After the Scout's lesson the goat showed a long hint over its own head ("Training scarecrow is outside the barn…", about 580 px wide) at the same height as both NPC labels. Goat hints are now drawn by the HUD as a screen-space toast near the top of the screen, never in the world.

**D1.6 — Pause menu.**
- RESUME is the first row and the default selection. It used to open on the volume slider, where Enter did nothing.
- RESTART JOB only appears in a heist.
- "Quit to Title" is renamed **MAIN MENU**. In a heist it carries a red "LOOT IS LOST" warning.
- A new `input_consume()` stops the ESC that closes the shop or skips a conversation from reopening the pause menu on the same frame. That bug depended on instance order.
- The pause menu refuses to open in rooms without a playable goat (cutscenes).

**D1.7 — Job board visibility.**
- The Scout's plate reads **BOARD LOCKED** (red) until the scarecrow lesson is done, then **JOB BOARD** (green).
- A bobbing arrow marks the Scout from across the barn once the board is open.
- The prompt word says what E does: TALK, LESSON or JOBS.

**D1.8 — VAULT / DEPOSITORY overlap.** The subtitle is now placed below the *measured* height of the scaled title, so it can't overlap at any font size.

**D1.9 — Device-aware text.** Tutorial tips, the Scout's lesson, the scarecrow and the menu footers name the control for the device in use (for example "DASH with SHIFT" or "DASH with X"). The upgrade descriptions no longer name keys at all.

---

## Stage 2 — Guard AI (`feat/guard-ai`)

**D2.1 — State machine.** `patrol → suspicious → chase → search → return`, plus `attack`, `stunned` and `dead`.
- Guards no longer chase the instant they see the goat. A **suspicion meter** (shown under the "?") fills faster the closer the goat is.
- A glimpse that fades out sends the guard to *search* the spot instead of forgetting it.
- This gives room for stealth, while a guard that has properly seen you is relentless.

**D2.2 — Memory.** A chasing guard keeps tracking the goat's real position for `memory_time` frames after losing sight, as if it can still hear the hooves. That is 2.5 s at level 0, rising with difficulty. Then it walks to the last known position and **searches** for `search_time`: it turns around and checks random points within `search_radius`. Then it **returns** to the nearest point of its route.

**D2.3 — Radio alerts.** When a guard starts chasing, it radios every guard within `alert_radius`, which reaches a little further along a floor than across floors. They run to the reported spot and search with heightened suspicion, so a second sighting turns into a chase about three times faster. An expanding red ring shows the call.

**D2.4 — Noise.** `guard_noise()` (in `scrGuardAI`) lets calm guards hear things. Walls halve the range.

| Noise | Range |
|---|---|
| Dash | 240 px |
| Breaking a door | 480 px |
| Breaking the skylight | 520 px |
| Horn breaking a door | 420 px |
| Vault alarm | 900 px |

**D2.5 — Difficulty.** `apply_difficulty(level)` scales sight range, chase and search speed, notice rate, memory, search time, search radius, radio range and attack wind-up. In Job 01 the level is `heists_completed` (capped at 3). The vault's backup guard gets level + 1. Stage 5's per-bank config adds a base difficulty per bank.

**D2.6 — Telegraphed attacks.** A swipe now has a visible wind-up: the guard leans back and flashes orange for 18 frames, fewer at higher difficulty. It only lands if the goat is still in reach, so attacks can be dodged.

**D2.7 — Readability.** Each guard draws a faint vision cone that stops at walls. It is bone-coloured on patrol, amber when suspicious or searching, and red when chasing.

**D2.8 — Audit fixes.**
- **B5:** the helper methods were rebuilt every frame in Step. They now live in Create.
- **B6:** knockback is a decaying velocity applied through `move_x()`, which never enters a wall. The "hop" that let guards climb into walls now needs head room and a floor underneath.

---

## Stage 3 — Art direction (docs only)

**D3.1 — Palette A, "Night Ledger".** Soot blacks, bone text and one vault-red accent, with ember for warnings and moss for success. No blue and no gold. Options B and C are recorded in `docs/ART_DIRECTION.md` if the owner wants to switch. Every colour is a token in `scrUI`, so a switch means changing one block of code.

**D3.2 — UI style.**
- Flat, square-cornered panels with notched "bank ticket" corners.
- Text-list menus with a red selection bar.
- Pixel fonts at integer scales.
- Vignette and scanlines on menus only.

**D3.3 — Fonts.** Kenney's CC0 pixel fonts (High Square for titles, Mini Square for labels and the HUD, Kenney Pixel for body text). They are converted to GameMaker sprite fonts by `tools/build_ui_assets.py`, because a hand-written GameMaker font resource needs IDE-generated glyph tables.

**D3.4 — Stage 3 ships inside the Stage 4 PR.** The owner's branch list has no separate branch for a docs-only stage, so `docs/ART_DIRECTION.md` is the first commit of `feat/ui-redesign`.

---

## Stage 4 — Menus and UI redesign (`feat/ui-redesign`)

**D4.1 — `scrUI` holds the whole look.** The palette tokens (`UI_INK`, `UI_RED`, …), the three pixel fonts and shared drawing pieces (`ui_text`, `ui_panel` with notched corners, `ui_menu_item`, `ui_slider`, `ui_vignette`, `ui_scanlines`, `ui_heart`, `ui_money`). The old `gui_text()` now maps its old fractional scales to the nearest whole pixel-font scale, so world labels (nav arrows, hatch, popups) switch to the new font without being rewritten one by one.

**D4.2 — Sprite fonts.** Kenney's TTFs are rendered glyph by glyph into sprite strips and loaded with `font_add_sprite_ext(..., prop=true, sep=1)`. A proportional sprite font measures each glyph from its pixels, so the space glyph carries two almost invisible pixels (alpha 6/255) to give it a width. Text only covers ASCII 32–126, so the Elder's em dash (audit B12) is replaced with a hyphen.

**D4.3 — Title flow.**
- First launch shows a **splash**: the night city, the goat on a rooftop facing Bearington Central, sweeping searchlights, rain and "PRESS TO BEGIN".
- The menu itself is a short text list: START GAME, STORY, HOW TO PLAY, SETTINGS, QUIT.
- **START GAME** opens Continue (with the bank balance and job count) / New Game / Back.
- Returning from a game skips the splash.

**D4.4 — Story intro** (`oStoryIntro`, `docs/STORY.md`).
- Six generated pixel-art panels built from the real goat, bear and wolf sprites, with typed captions and a title card. It runs about two minutes at the default pace.
- CONFIRM finishes the line or moves on, and BACK skips the whole intro.
- It plays automatically before a New Game, and from STORY on the title.

**D4.5 — How to Play is interactive.** Each topic (Move, Jump, Dash, Throw, Talk, Loot, Guards, Escape) plays a looping animated demo built from the game's own sprites, next to its control badge and a one-line explanation. A practice *room* was considered, but a new room means hand-writing a large room `.yy` that can't be play-tested here. The demos give the same "show, don't tell" without that risk.

**D4.6 — Job board.**
- Five circular nodes joined by a route, which is red where unlocked.
- Node states: open, done (oxblood), locked (padlock) and coming soon.
- The selected node pulses, and the details card shows the bank, a description, difficulty pips, the best haul and a START prompt.
- Keys, d-pad, stick and mouse (hover, then click) all work. Locked jobs shake and explain why.

**D4.7 — Restyled screens.**
- **Pause:** notched panel, text rows, divider lines.
- **HUD:** pixel hearts top left. Loot top right with the **bank balance in red**. A pixel timer turns ember at 1:00 and red at 0:30. A red SPOTTED tag.
- **Results card:** a ledger layout plus "THE DAILY BLEAT" newspaper clipping.
- **Shop:** cards, word tabs and the red balance. The mouse now works (hover selects, clicking the selected card buys, clicking a tab switches).
- **Dialogue:** a night backdrop with light pools behind the speakers, panels with each speaker's colour as an accent, and red name plates.

**D4.8 — Kept on purpose.** `sMenuSplash`, `sMenuLevels`, `sUpgradeMenuBG` and the other old UI sprites are no longer drawn, but they are **not deleted** (owner's rule). They are listed for cleanup in Roadmap 8.2.

---

## Stage 5 — Farm, barn and bank (`feat/level-redesign`)

**D5.1 — Per-bank heist config first (audit B2, roadmap 3A.1).** `scrHeistConfig` has `heist_config(room)`, which returns the bank's time limit, base guard level, escalation hire spots, backup-guard spot, the "at the vault" depth, the objective texts and newspaper headlines. `oHeist` and the HUD read only from it, so a new bank is one `case` plus a room. A script table was chosen over marker objects placed in the room, because editing the 1,600-line `Room1.yy` by hand can't be checked in the IDE here.

**D5.2 — Set dressing without touching the backgrounds.** `sFarmBG` and `sBarnBG` are unchanged, so the sky, clouds, ground, fence and greenery stay as they are. New art is layered on top by `oSceneDecor`, which `oPlayer` creates in pairs, like the HUD:
- A **back** instance between the background and the characters (farm depth 45, barn 40, bank 245).
- A **front** instance at depth −40 for foreground silhouettes and a GUI vignette.

No room files were edited.

**D5.3 — Farm.**
- Mailbox (flag up), tire swing, a laundry line (with a red bandana like the goat's), a wheelbarrow of pumpkins, a lantern post by the barn door, barrels, crates and a pitchfork.
- Wildflowers along the fence, path stones to the door, pebbles, foreground tufts and fluttering butterflies.
- The existing grass and sprinkler upgrades still change the farm on top of this.

**D5.4 — Barn: "brown everywhere".**
- Colour comes from stocked shelves (jars, paint cans, a red toolbox, a blue tarp, green crates, a radio, seed sacks), a tool wall, a green potted plant, a red rug, red map pins on the JOBS board and a cat on the loft.
- Lighting: a cool daylight shaft from the window, a warm one from the door, three flickering lantern pools and drifting dust.
- Depth: a dark foreground beam, post and hay pile, plus a vignette.

**D5.5 — Bank.**
- A lighting pass dims the painted backdrop slightly, then adds warm pools at the stairwell lamps, a cool moonlight shaft under the skylight, a teal glow from the security monitors, a gold glow at the vault and a pulsing red checkpoint lamp.
- Dust motes and a vignette.
- The backdrop's own sign text still uses the built-in font: it is drawn at fractional scales that a pixel font can't render cleanly.

**D5.6 — Pickups.**
- Cash and gold glow (green and gold), cast a small floor shadow, bob, and flash a four-point glint now and then.
- Collecting pops the item up and out with a ring flash and a burst of sparks, then removes it after the animation.
- The "+$" popup stays: now "+$50" in the pixel font, ember for gold and the vault.

---

## Stage 6 — Audio (`feat/audio`)

**D6.1 — Sources.** No hand downloads were needed.
- **Kenney CC0 packs** (Interface Sounds, UI Audio, Impact Sounds, Digital Audio, Casino Audio) for 27 effects, copied unmodified.
- **Juhani Junkala's "5 Action Chiptunes"** (CC0, OpenGameArt) for the heist (Level 1) and the escape (Level 3), converted from WAV to Ogg.
- **`tools/build_audio.py` synthesis** for the gaps: dash and horn whooshes (filtered noise sweeps), a seamless two-tone alarm siren, the guard's "!" sting, win, lose and vault jingles, and two music loops.
- Every file and its licence is listed in `ASSET_CREDITS.md`.

**D6.2 — Music per place.**

| Where | Track | Character |
|---|---|---|
| Menus and story | `mus_menu` (synth) | Slow noir A minor (70 BPM, pad, upright-style bass, brushed ride), to match the Night Ledger look |
| Farm and barn | `mus_farm` (synth) | Easy-going G major chiptune |
| Heist | `mus_heist` (Junkala, Level 1) | Driving chiptune |
| Escape | `mus_escape` (Junkala, Level 3) | Switches in when the vault is robbed |

Tracks crossfade (0.7 s out, 0.9 s in) and duck to 45% while a menu or conversation is open.

**D6.3 — Volume settings.** MUSIC and SOUND FX sliders sit next to MASTER, in both the pause menu and the title Settings, and are saved in `goat_settings.ini`. Every effect goes through `sfx()` and every track through `music_play()`, so the sliders always apply.

**D6.4 — Where sounds play.**

| Area | Sounds |
|---|---|
| Goat | Jump, double jump, dash, horn throw and catch, hurt, landing, and footsteps that match the floor (grass, wood, stone) |
| World | Door and glass hits and breaks (dash or horn), horn ricochet |
| Guards | Punch, KO thud, alert sting plus radio beep on a chase |
| Loot | Cash (paper), gold (clink) and the vault jingle |
| Heist | Siren loop from the vault robbery to the end of the job (quieter while paused), clock ticks in the last ten seconds, win or lose jingle on the results card |
| UI | Move, confirm, back, error, open and close, dialogue and story blips, shop purchase |

**D6.5 — `oAudio`.** It is persistent, created by `game_state_init()` like `oInput`, and owns the music choice, the alarm and the jingles. Gameplay objects never start or stop music themselves, so leaving a room mid-alarm can't leave a siren running.

---

## Polish pass (`feat/polish-pass`, after the owner's first play test)

The feedback screenshots were not in `docs/screenshots/feedback/` (that folder doesn't exist). I used the matching captures from the play-test session instead: `Pictures/Screenshots` 898–912, 2026-12-03 20:10–20:28. They were read but **not** copied into the repository.

**P1 — The real cause of "E TALK does nothing".**
- Every conversation was created with `instance_create_depth(0, 0, -20000, oDialogue)`. GameMaker only draws instances between depth −16000 and 16000.
- So the conversation **ran but was never drawn**: it froze the game, hid the HUD and the prompts, and swallowed every E press. The screenshots show exactly that: the goat next to Mama Goat, no prompt, no HUD.
- The Scout's board opened only "sometimes": E was invisibly paging through his lines, and the board opened after the last one.
- The bug predates the overhaul; Stage 1's prompt work didn't touch it.
- **Fix:** `dialogue_open()` in `scrDialogue` creates every conversation at `DEPTH_DIALOGUE` (−15500, in front of the shop).
- **Prevention:** the GML checker now flags any depth outside ±16000. It catches all eight old call sites.

**P2 — Dialogue that follows progress.**
- Each job now saves its result (`won`, `busted` or `timeout`).
- Mama Goat, the Elder, the Scout and Mr. Bearington each have 2–5 lines for:
  - the first visit
  - after a win
  - after being busted
  - after running out of time
- News is told once per character (`story_news` / `story_mark_heard`). Mama falls back to her upgrade reactions.
- The Elder still goes straight to the shop when there is no news.
- Failed jobs now get their own newspaper headline.

**P3 — Farm redesigned from scratch** (`tools/build_farm_assets.py`). The owner's "redesign the entire farm" overrides the earlier "keep the sky, ground and fence".
- **Scene:** a dusk scene in the title screen's style and palette: a Bayer-dithered sky, streak clouds, a low sun, and Bearington's skyline (bank tower included) on the horizon.
- **Depth:** parallax hills with a tree line and a windmill, a new two-storey farmhouse with lit windows and a chimney, an old oak with a tire swing, a corrugated silo, a gambrel barn whose doorway is centred on the room's door trigger, a coop, and a layered soil ground.
- **Atmosphere** (drawn at runtime): window glow, the barn lantern, chimney smoke and fireflies.
- **Upgrades:** the poor-to-nice idea is now visible for all five farm upgrades:

| Upgrade | Before | After |
|---|---|---|
| Greener Grass | Dry, cracked ground and a withered garden | Lush grass, flowers and a thriving garden |
| New Fence | Broken, leaning fence | Sturdy new fence |
| Chicken Coop | A lean-to shack | A painted coop with hens |
| Fresh Paint | Faded, peeling barn with missing boards and no sign | Red barn with a GOAT FARM sign |
| Sprinkler | — | Sprays over the garden |

- The room's original background layer is hidden at runtime. `sFarmBG`, the room file and every instance position are unchanged.

**P4 — Barn redesigned** (`tools/build_barn_assets.py`).
- **Base art:** new in the same dusk palette, with a faded oxblood wainscot under a darker board wall, cool dusk light in the window and doorway, darker floor planks with straw, and a stone threshold.
- **Kept:** the layout matches the old background exactly, so the liked lamp, corkboard, shelves, workbench, loft, props and lights all line up.

**P5 — Job board.**
- Nodes sit on one straight line, evenly spaced, inside a route panel. The panel also keeps the city's BANK sign from colliding with LAST SCORE.
- Every name and status line is at the same height.
- A green check badge replaces the DONE text that overlapped the 01 circle.
- There is more room between the header, route and details card.

**P6 — Shop.**
- The tabs have their own row under the heading.
- No coloured card bars and no partial underlines. Selection is a lighter card with a bone outline.
- All ten upgrade icons are redrawn in the Night Ledger style (`sIcon*`, `tools/build_ui_assets.py --only icons`). The old `sUpgrade*` sprites are kept.

**P7 — One panel rule.** A panel's accent colour now recolours its **whole top edge, including both corner cuts**. No short rule inside the panel. This applies everywhere (`ui_panel`), and card-level bars were removed.

**P8 — Results card.**
- **Verdict:** the condensed display font is replaced by the bold label font at 6× for CLEAN GETAWAY! / BUSTED! / TIME'S UP!.
- **Same layout for win and loss:** both get a newspaper.
- **Newspaper text:** now drawn without drop shadows, which had smeared dark-on-paper text.
- **Prompt:** full contrast and inside the card. Only a small marker blinks, so the ENTER key cap no longer fades out.

**P9 — HUD.** The bank amount and loot sit on a dark plate with shadow-free text. The 4× drop shadow was what made "$2,750" look doubled on the bright old sky. "BANK" is now bone, not dust.

---

## Dialogue pass (`feat/polish-pass`, second round)

**Q1 — Crisp portraits.**
- The old portraits were 520 px placeholders upscaled from soft-edged sprites, so they looked blurry.
- Every character now has a 120 × 120 pixel-art bust (`tools/build_portraits.py`), drawn at exactly 4× with texture filtering switched off for the draw (`gpu_set_texfilter(false)`, then restored).
- Each portrait follows that character's own sprite:

| Character | Portrait |
|---|---|
| Goat | Black mask, red bandana, saddlebag strap |
| Mama Goat | Her farm sprite's rose tint, cream blaze, curled horns, headscarf and apron |
| Elder | Blue-grey, white beard, spectacles |
| Scout | Warm tan, red cap |
| Mr. Bearington | Crown, red robe with fur collar |
| Wolf | Navy police cap and uniform, badge |

- Nobody shares the player's portrait any more.

**Q2 — Storybook dialogue** (`oDialogue`).
- **Lines:** each line is `{ side, text, emo, emote }`. `emo` picks one of six expressions, `emote` pops a bubble (! ? heart, sweat, anger, ...), and `*words*` are emphasised in wobbling red. Every existing line was tagged.
- **Opening and closing:** portraits slide in from the sides and the box slides up, then the reverse on close.
- **Speaker animation:** the active speaker breathes (2 px bob), hops when a line starts, and shakes on angry or surprised lines.
- **Text:** the typewriter shows about 54 letters a second. CONFIRM or a click completes the line, and the next press moves on.
- **One box:** only the speaker's box is drawn. The listener stays on screen, dimmed and lowered, so the old empty "..." bubble is gone.

**Q3 — Dialogue sound.** Synthesised by `tools/build_audio.py --voices` and played through `sfx()`, so the SOUND FX slider applies.
- Each character "talks" with their own blip every second letter: a bleating goat, a soft high Mama, a low wavering Elder, a quick bright Scout, a growling Bearington and a rough wolf.
- There are also sounds for opening, advancing, closing and the emote pop.

**Q4 — Small fixes.**

| Where | Fix |
|---|---|
| Barn | The talk prompt sits 14 px higher, clear of the name plate |
| Barn | The Scout's floating arrow, which covered the shelf items, is replaced by a pulsing red outline on his name plate |
| Job board | The route panel moved below the moon, so it's never clipped |
| Shop | The farm card lists all five improvements, with prices or OWNED |

**Q5 — Sweep.** See "Dialogue pass: sweep" in `OVERHAUL_REPORT.md`.
