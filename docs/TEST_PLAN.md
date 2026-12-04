# GHOAT — Test Plan

Manual play tests for each overhaul PR. Run them in GameMaker on Windows (`F5`), ideally once with keyboard and mouse and once with a gamepad. Tick each box. Any red error in the Output window counts as a failure.

**Before testing a save-related change,** back up `%LOCALAPPDATA%\Goat_Robs_a_Bank\goat_upgrades.ini` (the folder name follows the project name).

---

## Stage 1 — Core UX (`fix/core-ux`)

### Build
- [ ] The project opens with no missing-resource warnings
- [ ] It builds and runs with no compile errors

### Input and prompts
- [ ] Title menu: W/S, arrows, d-pad and left stick all move the selection. Enter, A or Cross confirms. Esc, B or Circle goes back
- [ ] Footer prompts change from key caps to pad buttons when you touch the pad, and back when you press a key or move the mouse
- [ ] PlayStation pad: prompts show ✕ ○ □ △ shapes and R2 / L1 / OPTIONS labels. Xbox pad: coloured A B X Y
- [ ] Farm: walk towards Mama Goat. A faint `[E] TALK` prompt appears from a distance and turns solid near her. E or Y opens the conversation
- [ ] Barn: the Elder and Scout name plates never overlap each other or any other text
- [ ] Barn: only the nearest NPC's prompt is solid. Standing between them never opens both
- [ ] Elder: E opens the conversation the first time, then straight to the shop
- [ ] Scout before the lesson: plate shows **BOARD LOCKED** (red), prompt says TALK, then LESSON
- [ ] Scarecrow: the prompt shows the dash key for the current device. Two dashes knock it down
- [ ] Scout after the lesson: plate shows **JOB BOARD** (green), a bobbing arrow marks him, E opens the job board
- [ ] The hint "The training scarecrow is outside the barn…" appears as a bar near the top of the screen, not over the goat

### Gameplay controls
- [ ] Space, W and ↑ jump. A or Cross jumps on a pad. Releasing early gives a short hop
- [ ] Shift dashes. X/Square **and** RB/R1 dash on a pad
- [ ] With Horn Throw owned: left click throws at the cursor, F throws straight ahead, RT/R2 throws along the right stick (or straight ahead with the stick centred)
- [ ] Without Horn Throw: any throw input shows "Buy HORN THROW from the Elder!" as a top-of-screen hint

### Pause menu
- [ ] Esc / Start opens it on **RESUME**. Pressing Enter / A immediately resumes
- [ ] Farm and barn: no RESTART row. Heist: **RESTART JOB** is the second row
- [ ] The last row reads **MAIN MENU**. In a heist it shows "LOOT IS LOST"
- [ ] Volume, fullscreen, FPS and tips change with left / right and with a click
- [ ] Open the shop, press Esc: the shop closes and the pause menu does **not** open
- [ ] In a conversation, press Esc: the conversation ends and the pause menu does **not** open
- [ ] B / Circle closes the pause menu. Start toggles it

### Heist
- [ ] The objective line names the dash key for the current device
- [ ] Vault level: "VAULT" and "DEPOSITORY - LEVEL 05" no longer overlap
- [ ] Results card: the prompt shows the confirm button for the current device. Enter, E, A, Cross or a click continues

### Regression
- [ ] Full loop: title → farm → barn → scarecrow → job board → Job 01 → win → wolf report → farm
- [ ] Lose by health and by timer. Both return to the farm with the loot lost
- [ ] Quit and Continue: money, upgrades and flags are kept

---

## Stage 2 — Guard AI (`feat/guard-ai`)

Use Job 01. For a harder run, finish the job once first: difficulty rises with each completed heist.

- [ ] Guards patrol their routes, including up and down the stairs, as before
- [ ] Each guard shows a faint vision cone that stops at walls and flips when it turns
- [ ] Step into a cone at the far edge: a "?" appears and its meter fills slowly. Step out: the guard pauses, walks to where you were, looks around (turning both ways), then walks back to its route
- [ ] Step into a cone up close: the meter fills fast and the guard switches to "!" and chases
- [ ] Break line of sight during a chase (round a corner or up a flight): the guard keeps following for a couple of seconds, then searches, then returns
- [ ] When a guard starts chasing, a red ring expands from it and nearby guards come running to search
- [ ] Dash near an unaware guard (not in its cone): it turns and investigates
- [ ] Break the office door: guards within earshot investigate
- [ ] A guard's swipe has a visible lean-back and orange flash first. Dashing away during it avoids the hit
- [ ] Dash a guard into a wall: it is knocked back but never ends up inside the wall
- [ ] A guard chasing along a floor never climbs into a wall
- [ ] Loot the vault: the backup guard comes for the goat, and the alarm draws other guards
- [ ] Pause during a chase: guards freeze, then carry on after resuming
- [ ] No errors in the Output window during a full heist

---

## Stage 4 — Menus and UI (`feat/ui-redesign`)

### Fonts and theme
- [ ] All text uses the pixel fonts. Nothing is blurry or uneven, in windowed and fullscreen
- [ ] No text uses the old navy/gold theme or GameMaker's default font, apart from the signs inside the bank backdrop
- [ ] Spaces between words look right (the space glyph has width)

### Title
- [ ] First launch: the splash shows the city, a moving goat on the rooftop, searchlights and rain. "PRESS TO BEGIN" blinks
- [ ] The menu lists START GAME, STORY, HOW TO PLAY, SETTINGS, QUIT, with a red selection bar
- [ ] START GAME → CONTINUE (shows the balance and jobs), NEW GAME, BACK. With no save, only NEW GAME and BACK
- [ ] NEW GAME with a save asks for confirmation, then plays the story intro, then loads the farm
- [ ] Quitting to MAIN MENU from the pause menu returns to the title list, not the splash

### Story
- [ ] STORY plays six panels with typed captions, about two minutes in total
- [ ] CONFIRM completes the line, then moves to the next panel. BACK skips to the menu
- [ ] The title card appears at the end, then the menu (or the farm for a New Game)

### How to Play
- [ ] Each topic shows a looping demo: walking, jumping, dashing into a wolf, the horn boomerang, a talk prompt, cash pickups with +$ popups, a guard's cone filling "?" then "!", and the escape timer
- [ ] Badges next to topics match the current device

### Job board
- [ ] Five nodes. Job 01 is open (or DONE after a win). Jobs 2–5 show padlocks and COMING SOON
- [ ] Left/right, the d-pad or hovering selects a node. CONFIRM or clicking Job 01 starts the heist
- [ ] Choosing a locked job shakes it and shows the reason
- [ ] BACK returns to the barn next to the Scout

### In game
- [ ] HUD: pixel hearts, loot, and the **BANK balance in red** top right. On the farm and in the barn the balance is red too
- [ ] The timer turns amber at 1:00 and red and pulsing at 0:30. A red SPOTTED tag shows during chases
- [ ] Pause: new panel. Rows and values readable, with the slider working
- [ ] Results card: ledger rows and the newspaper clipping after a win. A failure shows LOST and the red title
- [ ] Shop: cards, word tabs and the balance in red. Hovering selects a card, clicking the selected card buys, and clicking a tab switches
- [ ] Dialogue: dark backdrop, the speaker's panel highlighted with a red name plate, readable pixel text and the typewriter working
- [ ] The Elder's line "Horns, hooves, hide - I can strengthen them all." shows its dash

---

## Stage 5 — Farm, barn and bank (`feat/level-redesign`)

### Heist config
- [ ] Job 01 still has a 2:30 timer, and the objectives change in order: break in, then descend, then vault, then escape
- [ ] After one, two and three completed jobs, extra guards appear on the security landing, the vault floor and in the antechamber, as before
- [ ] Looting the vault brings the backup guard to the antechamber
- [ ] The "vault" tip appears once the goat is down at the vault

### Farm
- [ ] Sky, clouds, sun, hills, fence, tree, silo and barn look exactly as before
- [ ] New props: mailbox, tire swing, laundry line, wheelbarrow, lantern, barrels and crates, flowers, path stones, butterflies
- [ ] The goat walks in front of the props, and the foreground tufts pass in front of the goat
- [ ] Mama Goat, the scarecrow and the barn door are not hidden by props
- [ ] Greener Grass and Sprinkler still change the farm

### Barn
- [ ] Shelves, tool wall, rug, lanterns, map pins and the loft cat are visible
- [ ] Lantern pools flicker gently, light shafts come from the window and door, and dust motes drift
- [ ] The foreground beam, post and hay pile add depth and do not cover the Elder, the Scout or the exit door
- [ ] Name plates and prompts are readable over the new lighting

### Bank
- [ ] The backdrop is slightly darker with warm, cool and gold light pools. Characters and pickups stay bright
- [ ] Cash and gold bars glow, bob and glint. Collecting one pops it up with sparks and a "+$" popup
- [ ] The vault sack has a big glow, and its burst is larger
- [ ] No slowdown (show FPS in Settings and check it stays near 60)

---

## Stage 6 — Audio (`feat/audio`)

### Music
- [ ] Title, story and settings: the slow noir loop plays and loops without a gap
- [ ] Farm and barn: the farm loop plays. Moving between them doesn't restart it
- [ ] Heist: the chiptune starts. Robbing the vault crossfades to the escape track
- [ ] Opening the pause menu or a conversation lowers the music, and closing it restores the level
- [ ] Results card: the music fades and a win or lose jingle plays once

### Effects
- [ ] Jump, double jump, dash, horn throw, horn ricochet and horn catch
- [ ] Footsteps while walking: grass on the farm, wood in the barn, stone in the bank. A thump landing from a high drop
- [ ] Doors and glass sound different when hit and when broken
- [ ] A guard hit punches. A KO thuds. A guard that starts chasing plays the "!" sting and a radio beep
- [ ] Cash, gold and the vault sack each have their own pickup sound
- [ ] The vault alarm loops until the heist ends, and stops on win, fail, restart or quitting to the menu
- [ ] The clock ticks each second in the last ten seconds
- [ ] Menus: move, confirm, back and error sounds. Shop purchase and "not enough money" sounds. A dialogue blip when advancing

### Settings
- [ ] Pause and title Settings show MASTER, MUSIC and SOUND FX sliders. Each changes only its own sounds
- [ ] Sliders work with left / right and by dragging with the mouse
- [ ] Values are kept after quitting and relaunching

---

## Polish pass (`feat/polish-pass`)

See the checklist in [`OVERHAUL_REPORT.md`](OVERHAUL_REPORT.md#polish-pass-test-checklist).
