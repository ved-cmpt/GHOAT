# GHOAT: Greatest Heist of All Time

**Developed by ved-cmpt**

<p align="center">
  <a href="https://github.com/ved-cmpt/GHOAT/releases/latest">
    <img src="https://img.shields.io/github/v/release/ved-cmpt/GHOAT?label=Download%20for%20Windows&style=for-the-badge&color=2ea44f" alt="Download for Windows">
  </a>
  &nbsp;
  <a href="https://ved-cmpt.github.io/GHOAT/">
    <img src="https://img.shields.io/badge/Play%20in%20Browser-HTML5-c8343a?style=for-the-badge" alt="Play in Browser">
  </a>
</p>

<p align="center">
  <strong><a href="https://github.com/ved-cmpt/GHOAT/releases/latest">⬇ Download for Windows</a></strong> · <strong><a href="https://ved-cmpt.github.io/GHOAT/">▶ Play in Browser</a></strong>
</p>

A 2D stealth-action heist platformer built in **GameMaker**. A goat from a struggling farm family robs the banks of Mr. Bearington, the greedy bear who owns the town, to keep the farm alive.

Sneak in, grab the cash, slip past or flatten the wolf guards, crack the vault and get out before the clock runs out. Then head home, spend the loot on new abilities and fix up the family farm.

**Version:** v1.0 · **Platforms:** Windows, web browser (HTML5)

---

## Screenshots

| Title screen | Farm at dusk | Barn and shop |
|---|---|---|
| ![Title screen: the masked goat on a rooftop at night, with a bank tower and the main menu](docs/screenshots/title.png) | ![The farm at dusk, with the goat beside Mama Goat outside the farmhouse](docs/screenshots/farm.png) | ![Inside the barn: the Elder at the upgrade shop and the Scout by the job board](docs/screenshots/barn.png) |

| Dialogue | Bank heist | Results |
|---|---|---|
| ![A conversation with the Elder, with a character portrait and dialogue box](docs/screenshots/dialogue.png) | ![The goat running down the bank stairs with $300 of loot while a wolf guard is left behind](docs/screenshots/bank-heist.png) | ![The results screen after a failed job, with a Daily Bleat headline](docs/screenshots/results.png) |

---

## Features

**The loop:** prepare on the farm → take a job → rob the bank → escape → upgrade → next heist.

- **Heist platforming:** variable-height jumps, coyote time, jump buffering, and a dash that smashes doors and bowls over guards
- **Horn throw:** a boomerang attack aimed with the mouse or the right stick
- **Stealth and guards:** wolf guards patrol with vision cones, grow suspicious, search where they last saw you, chase, attack and radio for backup
- **Risk and reward:** loot only counts if you escape. Get caught and the whole job is lost
- **A full heist:** break in through the skylight, work down through the bank, smash the vault, then race to the sewer hatch before the 2:30 timer runs out
- **Farm hub:** an upgrade shop for goat abilities and farm improvements, a job board with a route map, and a family whose dialogue reacts to how the jobs go
- **Escalating security:** the bank hires more wolves after every successful job
- **Storybook dialogue:** illustrated character portraits with six expressions, emote bubbles, a typewriter effect and a voice for every character
- **Presentation:** an illustrated story intro, animated How to Play demos, results screens with the next morning's newspaper, screen shake and hit feedback
- **Full gamepad support:** Xbox and PlayStation controllers, with on-screen prompts that follow the last device used
- **Save and continue,** settings for music and SFX volume, a pause menu and contextual tips

---

## What I built

- **Dialogue system:** a data-driven conversation system with per-line expressions, emotes and emphasis, slide-in portraits, typewriter text, per-character voice blips, and dialogue that changes with story progress
- **Guard AI:** a state machine (patrol, suspicious, search, chase, attack, stunned) with line of sight, a suspicion meter, memory of the last known position and radio calls that pull in nearby guards
- **UI redesign:** the "Night Ledger" visual style: pixel fonts, a shared panel and colour system, the title screen, job board, shop, HUD, pause menu and results screens
- **Audio:** music with crossfades between rooms, sound effects with pitch variation, synthesised character voices and dialogue sounds, and separate music and SFX volume
- **Gamepad support:** a named-action input layer covering keyboard, mouse, Xbox and PlayStation controllers, with prompts that switch to match the device
- **Art:** the dusk farm scene, the barn interior, character portraits and emotes, UI icons, and the title and story art, generated with Python tools (`tools/`)
- **Game feel and structure:** per-bank heist configuration, pickups and effects, screen shake, dash trails, door transitions and a save system

Design decisions are recorded in [docs/DECISIONS.md](docs/DECISIONS.md), and the full change log is in [docs/OVERHAUL_REPORT.md](docs/OVERHAUL_REPORT.md).

---

## Controls

Keyboard, mouse and gamepads all work. On-screen prompts switch to whichever device you used last.

| Action | Keyboard / Mouse | Xbox | PlayStation |
|---|---|---|---|
| Move | `A` / `D` or `←` / `→` | Left stick / D-pad | Left stick / D-pad |
| Jump (hold for higher) | `Space`, `W` or `↑` | A | Cross |
| Dash | `Shift` | X or RB | Square or R1 |
| Throw horn *(upgrade)* | Left click (aims at the cursor) or `F` (straight ahead) | RT (aim with the right stick) | R2 (aim with the right stick) |
| Double jump *(upgrade)* | Jump in mid-air | A in mid-air | Cross in mid-air |
| Talk / interact | `E` | Y | Triangle |
| Advance dialogue (first press shows the whole line) | `Enter`, `Space`, `E` or click | A or Y | Cross or Triangle |
| Leave a conversation | `Esc` | B | Circle |
| Menus: select / confirm / back | `W` `S` / `Enter` / `Esc` | D-pad / A / B | D-pad / Cross / Circle |
| Pause | `Esc` | Start | Options |
| Switch shop tab | `Tab` | LB | L1 |
| Hide tips | `H` | View | Share |

---

## Tech stack

- **Engine:** GameMaker 2026 (IDE 2026.1.1.34, runtime 2026.1.1.30)
- **Language:** GML
- **Targets:** Windows PC and web browsers (HTML5, hosted on GitHub Pages)
- **Tools:** Python scripts in `tools/` (Pillow, NumPy, SciPy, soundfile) that generate scene art, portraits, UI icons and synthesised audio
- **Fonts:** Kenney Pixel, Mini Square and High Square (CC0)
- **Audio:** Kenney CC0 sound packs, CC0 chiptunes from OpenGameArt, and effects synthesised by `tools/build_audio.py`
- **Workflow:** Git and GitHub, with feature branches and pull requests

All third-party assets are CC0 or permissively licensed. Sources are listed in [docs/ASSET_CREDITS.md](docs/ASSET_CREDITS.md).

---

## How to run

**Requirements:** [GameMaker](https://gamemaker.io/) 2026.1 or later, on Windows.

1. Clone the repository:
   ```bash
   git clone https://github.com/ved-cmpt/GHOAT.git
   ```
2. Open `Goat Robs a Bank.yyp` in GameMaker.
3. Select the **Windows** target and press **Run** (`F5`). A Windows build produces `GHOAT.exe`.

The game has no external runtime dependencies. The Python scripts in `tools/` are only needed to regenerate art or audio, not to build or play.

---

## Project structure

```
Goat Robs a Bank.yyp     GameMaker project file
objects/                 Game objects: player, guards, heist controller, menus, NPCs, dialogue, HUD
rooms/                   rm_menu, rm_farm, rm_barn, Room1 (the bank), rm_bear_cutscene
scripts/                 Shared systems: game state and saves, input, UI, audio, dialogue, guard AI, heist config
sprites/                 Sprite resources
sounds/                  Music and sound effects
options/                 Platform build options
tools/                   Python asset-generation scripts
docs/                    Design decisions, story, test plan, roadmap and asset credits
```

---

## Roadmap

- New in-world sprites for the family and barn characters to match their portraits
- Walk and attack animations for the wolf guards
- An art pass on the bank interior
- Text-speed and reduced screen-shake settings
- Jobs 02–05: four more banks with new security

Details are in [docs/DEVELOPMENT_ROADMAP.md](docs/DEVELOPMENT_ROADMAP.md).

