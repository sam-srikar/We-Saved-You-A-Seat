# We Saved You a Seat ♡: rules for building this game

A single-player, first-person Roblox horror game about decorating a house. The player is a designer living with a cheerful anime family whose requests get stranger each night. `SCRIPT.md` holds the story, dialogue and scene order. Read it before building any scene.

Current scope: **nights 1 and 2 only**. Do not build later nights, shops, currencies, pets, leaderboards or multiplayer.

The person you are working with is new to Roblox Studio. Explain in plain words, and give exact clicks when they must do something themselves. If a setting can't be changed by script, say which one and where it is.

## How to work

- Build one step at a time. Stop when that step's checks pass.
- After each step, playtest it, read the console output, and take screenshots from the player's eye height. Compare them with the art rules below and fix what breaks them before saying you're done.
- Say plainly what you tested and what you didn't.
- Never delete or replace something you didn't make without asking.

## Art rules

The look is a quiet black-and-white indie game with a trace of faded color. When unsure, remove something.

**Palette. Use only these colors.**

| Name | Hex | Use |
|---|---|---|
| Ink | `#121214` | Outlines, night, black screens |
| Charcoal | `#1E1F23` | Floors, dark furniture |
| Slate | `#2E3036` | Walls at night, cabinets |
| Ash | `#5A5D66` | Walls by day, mid tones |
| Fog | `#A9ABB3` | Trim, secondary text |
| Bone | `#E6E4E0` | Text, plates, paper, highlights |
| Dusk blue | `#4C5768` | Muted accent |
| Faded sage | `#5C6660` | Muted accent |
| Dusty mauve | `#6B5B6E` | Muted accent |
| Dried rose | `#3D0F15` | A dark, almost black red. **Reserved.** Only for things the house has touched, plus the kitchen's "Heavy curtains" |

- About 85% of any view is black, grey or white. At most one muted accent object per view.
- Dried rose is a clue. Never use it as decoration. The one exception is the "Heavy curtains" option in the kitchen, which matches the painted door on purpose.
- Lamps give a dim, slightly warm white. No colored lights, neon material, glow, sparkles or rainbow gradients.

**Shapes and surfaces**
- Flat, smooth surfaces (SmoothPlastic). No noisy textures, no wood grain, no brick.
- Simple furniture with clean silhouettes and believable proportions. Slightly low ceilings and a narrow hallway.
- Every room has empty space. Every prop needs a reason to be there.
- Build furniture from parts to exact measurements. Don't insert free Creator Store models. They clash in style and can contain hidden scripts.
- `generate_mesh` is allowed only for shapes that parts can't make, such as hair. Clear the generated texture and give it one flat palette color. Don't use `generate_avatar` for the family.

**Lighting**
- Soft lighting style, low ambient light, global shadows on. A few local lights, each with a visible source.
- One subtle color correction with lowered saturation, and light fog at the hallway's far end.
- It must be dark but readable on a phone at half brightness.

**Screen and text**
- One clean font throughout. Bone text on a translucent ink bar at the bottom of the screen.
- No emoji, badges, thick outlines, bouncing buttons or big colored buttons. Menus fade; they don't bounce.
- Hide the default player list, chat, health and backpack.

## Characters

Original designs only. Don't copy or reference characters from any existing anime or game.

- R15 rigs with slim, simplified anime proportions: slightly large head, narrow shoulders, small hands, plain clothing in flat color.
- Hair is a few large, sharp chunks with a clear silhouette, not strands.
- A thin ink outline using `Highlight`, with fill fully transparent and depth mode set to Occluded so it never shows through walls.
- **Faces are drawn with UI, not image decals.** Put a `SurfaceGui` on a thin transparent part in front of a blank head. Draw the eyes with rounded Frames and the brows, lids and mouth with `Path2D`. This stays sharp up close and lets expressions animate.
  - One exception: Mom's realEyes and longSmile expressions use the uploaded face image, only at "Who, dear?" and her night 2 scare.
  - Her face over the bed on night 1 is drawn, and is its own expression, "BedScare". Use it nowhere else.
- Large, simple eyes with one highlight. No nose, or a tiny mark. Expressions: neutral, smile, too-wide smile, blank, looking at player.
- Idle motion is small: breathing, a slow blink every 3 to 6 seconds, the head following the player a little late.
- When something is wrong, take motion away. No blinking and no breathing is scarier than twitching.

| Character | Look |
|---|---|
| **Mom (Hana)** | Tall, very straight posture. Ink hair in a low bun with blunt bangs. Bone apron over a slate dress. Her smile never changes. |
| **Ren** (little brother, about 8) | Small. Messy ash hair, oversized charcoal sweater, sleeves past his hands. Wide eyes. |
| **Yuki** (teen sister) | Heard through her door, and one whisper at the end. No model. |
| **Dad (Souta)** | "Working late." No model. Only a knock, footsteps and a shadow. |

## Feel and performance

- Target a steady 60 frames per second, including on a mid-range phone. Movement starts and stops softly, with a very slight head bob that can be turned off.
- Camera moves, scares, doors and interface run on the player's device, in LocalScripts, so they never wait for the server. Story progress is kept in one place on the server.
- Use `RunService` or tweens for motion. Never move things with `wait()` loops.
- Keep scenes small: anchor everything that doesn't move, use few shadow-casting lights, reuse meshes.
- Clean up connections, sounds and temporary parts after every scene.

## Scare rules

Four scares in this version: Ren's smile in the kitchen on day 1, Ren on night 1, Mom over the bed at the end of night 1, and Mom on night 2. Their power comes from restraint.

1. **Load early.** Scare models, poses, animations and sounds are loaded and in memory before the scene begins. Nothing is created or downloaded at the moment of the scare.
2. **Quiet first.** Drop all ambience for 1.5 to 2.5 seconds beforehand. Never use rising music.
3. **Trigger on the player's own action**, such as turning around or reaching a spot, not a visible timer. The one over the bed is the exception: it follows the player's eyes closing. Add a small random delay of up to 0.4 seconds.
4. **Picture and sound land in the same frame.** The figure is already in position; it never slides in.
5. **Short.** Mom over the bed lasts exactly 1 second. Mom on night 2 lasts 3 seconds: 1 still, 1.5 leaning in slowly with the sound down to about 10%, 0.5 as her smile widens. Both cut to black and silence. No shaking.
6. **Fake one out.** Build the same silence once with nothing at the end.
7. No strobe or repeated flashing. Limit sound volume so it startles without hurting.
   - The scare sounds are used nowhere else: `MomNight1` (over the bed), `MomNight2` (the 3 second one) and `Ren` (his two scares: his first wide smile in the kitchen, and night 1 in the hallway or beside the bed). Don't swap them.
   - Mom's play at full scare volume. Over the bed it runs the whole 1 second. On night 2 it drops to about 10% over 0.3 seconds as she leans in. Both stop in the same frame as the cut to black. Ren's is 0.6 seconds long and plays once, a little quieter than Mom's.
   - Nothing else plays under them. They play from `SoundService`, not from a spot in the room.
8. The title screen offers a "Softer scares" option: lower volume, no sudden close-up. It lowers all three scare sounds, and covers both of Mom's close-ups.

Trigger scares through one `ScareController` module, with every timing value, sound ID, volume and fade time at the top of the file so it's easy to tune.

## Content limits (Roblox rules)

- No gore, blood, weapons, torture, or harm shown to anyone. People vanish off screen.
- Nothing about suicide or self-harm, and never present hopelessness as appealing.
- No romance or flirting.
- Show only the player's Roblox display name, only to that player. Never use other personal details, and never pretend to access their device.
- Use only sounds from Roblox's Creator Store or that we made.

Expected content rating: Moderate, because of fear.

## Code layout

- `ReplicatedStorage/Shared`: `Palette`, `Dialogue` (all lines as data), `Decor` (spots and options), `Config`
- `ServerScriptService`: `StoryService` (current scene, choices, flags)
- `StarterPlayer/StarterPlayerScripts`: `SceneRunner`, `DialogueUI`, `DecorateMode`, `CharacterFace`, `ScareController`, `Audio`
- `Workspace/House`: one folder per room, plus `Markers` for camera and character positions
- Dialogue text lives only in `Dialogue`. Colors come only from `Palette`.
- Include a developer-only way to jump to any scene, and make sure it can't be used in the published game.
