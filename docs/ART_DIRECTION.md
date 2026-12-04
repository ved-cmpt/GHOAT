# GHOAT — Art Direction (Stage 3)

**Status:** decided (option A, "Night Ledger"). The owner asked for the choice to be made autonomously, then applied in Stages 4–5. The other options are kept here so the decision can be revisited.

## 1. The problem

The current UI is navy and gold everywhere, with rounded "app-style" buttons, soft drop shadows and GameMaker's default font scaled up. It reads as a generic template: friendly, glossy and childish. It doesn't fit a game about a masked goat robbing a crooked bear's bank. The farm art (flat vector) and the pixel-art characters also don't share one visual language.

**Keep:** the goat and bear character sprites, the farm's sky, clouds and weather, its ground, fence and greenery, and the overall game loop.

## 2. References: what to learn, not copy

| Game | What it does well | What GHOAT takes from it |
|---|---|---|
| **Katana ZERO** | Neon noir. Very dark backgrounds with one hot accent colour. UI kept to thin rules and condensed type. Text that appears with intent | Dark scenes with **one accent colour**, and condensed display type for headings |
| **Monaco** | A heist game whose UI *is* the floor plan. Vision cones and alert states are readable at a glance. A top-down blueprint language | Vision cones (done in Stage 2), and a blueprint / city-map metaphor for the job board |
| **Dead Cells** | Painterly pixel backgrounds with strong silhouettes, rim lighting and lots of depth layers. A HUD that stays in the corners | Layered parallax, rim light on silhouettes, and corner-anchored HUD |
| **Celeste** | Crisp pixel type. Menus are a few words on a vivid background, not boxes. Generous spacing | Text-list menus with a single selection marker, and an integer-scaled pixel font |
| **Owlboy** | Warm, saturated pixel scenery with lots of small props and lighting. Characters always read against the background | Prop density and warm interior lighting for the farm and barn (Stage 5) |

Common thread: **restraint**. Dark, desaturated fields; a single strong accent; pixel type at integer scales; square edges; motion and light used for emphasis instead of gradients and rounded corners.

## 3. Palette options

### A. "Night Ledger" (chosen)
A crime-noir ledger: soot blacks, bone paper, and one vault red. Ember amber is used only for warnings (suspicion, timers).

| Token | Hex | Use |
|---|---|---|
| `INK` | `#141218` | Screen backgrounds, text shadow |
| `SOOT` | `#1F1B24` | Panels |
| `ASH` | `#3B3440` | Borders, locked items |
| `SMOKE` | `#6B6170` | Disabled text |
| `DUST` | `#A99D8C` | Secondary text |
| `BONE` | `#ECE3CF` | Primary text |
| `VAULT RED` | `#C8343A` | Accent: selection, money, alarms |
| `OXBLOOD` | `#7A1F26` | Accent shadow |
| `EMBER` | `#E8A840` | Warnings: suspicion, low time |
| `MOSS` | `#8DB46E` | Success: purchased, unlocked |

Why: it has the most character with the fewest colours, it sits well on top of the existing warm farm art, and the red accent makes money, danger and selection the same idea. That is the game's whole risk-and-reward loop. The owner also asked for a red bank balance.

### B. "Banker's Green"
Old-money felt and cream paper with oxblood and copper. Classy and distinct, but close to a casino or poker look, and green fights the farm's green fields.

`#1E2B24` felt · `#2E4237` baize · `#EFE6D2` cream · `#8E2A2E` oxblood · `#B5653A` copper · `#6E7F73` sage

### C. "Sodium Noir"
Violet-black streets under sodium lamps, with rose and mint highlights. Very Katana ZERO. Striking, but the neon reads as "cyberpunk", which isn't this game's tone.

`#17121F` night · `#2B2036` plum · `#E0627A` rose · `#F09A3E` sodium · `#7FD1B9` mint · `#E9E4F2` haze

## 4. UI style (applies to option A)

- **Shapes:** flat fills and square corners with 2 px borders. Panels have **notched corners** (a 6 px diagonal cut), like a stamped bank ticket. No rounded rectangles, gradients or soft drop shadows, only a hard 1-scale-pixel ink shadow under text.
- **Type:** three CC0 pixel fonts by Kenney, always drawn at **integer scales**:
  - *Kenney High Square* (condensed) for titles and headings
  - *Kenney Mini Square* (bold small caps) for buttons, labels and HUD numbers
  - *Kenney Pixel* (mixed case) for dialogue and body text
- **Menus:** text lists rather than button boxes. The selected row gets a vault-red bar, shifts right 8 px and turns bone-coloured. Unselected rows are dust-coloured.
- **Motion:** short and purposeful: slide-ins of 8–12 frames, a typewriter for dialogue, and pulses only for danger.
- **Atmosphere:** a soft vignette and very faint scanlines on menu screens, never during gameplay.
- **HUD:** corners only. Hearts top left. Loot and the **red** bank balance top right. Timer top centre in the condensed font, turning ember and then red as time runs out.
- **Prompts:** key caps and pad buttons drawn as badges (Stage 1). PlayStation shapes are drawn as primitives.

## 5. Environments (Stage 5)

- **Farm:** keep the sky, clouds, weather, ground, fence and greenery. Add props (well, wheelbarrow, mailbox, laundry line, flower patches, scarecrow post, lantern) and a warm evening light pass. The farm should look lived-in but poor at first, and recover with each upgrade.
- **Barn:** break up the all-brown interior. Add a cool daylight shaft from the door and window, warm lantern pools, coloured props (tool wall, red toolbox, blue tarp, green crates, the Scout's map table), a depth layer of foreground beams, and dust motes.
- **Bank:** per-level heist config first, then visual polish of the procedural backdrop: lighting pools under chandeliers, a vignette and floating dust. Cash and gold pickups get a glow, sparkle and collect burst.

## 6. Assets

| Pack | Author | Licence | Used for | Status |
|---|---|---|---|---|
| Kenney Fonts | Kenney (kenney.nl) | CC0 1.0 | All UI text (converted to sprite fonts) | **Downloaded automatically** |
| Interface Sounds, UI Audio | Kenney | CC0 1.0 | Menu clicks and confirms | Downloaded (Stage 6) |
| Impact Sounds | Kenney | CC0 1.0 | Hits, doors, glass | Downloaded (Stage 6) |
| Digital Audio | Kenney | CC0 1.0 | Jump, dash, horn | Downloaded (Stage 6) |
| Casino Audio | Kenney | CC0 1.0 | Cash and gold pickups | Downloaded (Stage 6) |
| Music Jingles | Kenney | CC0 1.0 | Win and lose stings | Downloaded (Stage 6) |
| 5 Action Chiptunes | Juhani Junkala (SubspaceAudio), OpenGameArt | CC0 1.0 | Heist music | Downloaded (Stage 6) |

**Nothing needs to be downloaded by hand.** Every pack above was fetched from its official page, its licence was read on that page and in the bundled `License.txt`, and it is logged in `ASSET_CREDITS.md`. All new illustrations (title screen, story panels, props, lighting) are generated by scripts in `tools/` and are original to this project.

**Optional upgrades the owner may want later** (not used, so not needed):
- *Kenney Input Prompts* (CC0) for painted controller glyphs, instead of the primitive-drawn badges.
- A hand-drawn pixel-art tileset for the bank, if the procedural backdrop is replaced (Roadmap 3A.2).
