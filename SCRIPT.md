# We Saved You a Seat ♡: script for nights 1 and 2

**The secret (never stated in this version):** the real family moved out years ago. The lonely house made copies of them. The fifth chair is for the player.

**Tone:** warm, polite, slightly wrong. Nobody ever threatens the player. Lines are short. Leave pauses.

`{name}` is the player's Roblox display name. It appears once, at the very end. Nobody says the name or asks for it before then.

## The house

One narrow hallway with five doors: the kitchen, Mom and Dad's room, Ren's room, Yuki's room, and the player's room. A storage closet opens off the kitchen. Only the kitchen, hallway, closet, player's room and Ren's room can be entered. Ren's door opens for one scene only, on day 2.

## What the game remembers

- `style`: whichever the player chose most in the kitchen: warm, plain or bare
- `talkedToYuki`: yes or no
- `sawPhoto`: yes or no
- `chair`: obeyed or refused

## Decorating

The kitchen has six spots. The player looks at a spot, flips between three options, and confirms. Pieces fade into place with a soft, solid sound. No free placement, no money, no timer.

| Spot | Warm | Plain | Bare |
|---|---|---|---|
| Ceiling light | Paper lantern | Simple shade | Single bulb |
| Window | Heavy curtains | Thin blind | Nothing |
| Table | Cloth and small vase | Cloth | Bare table |
| Wall | Round clock | Empty frame | Blank wall |
| Shelf | Stacked bowls | Three cups | One cup |
| Floor | Large rug | Small mat | Bare floor |

The table always has **four** chairs. The player can't move them.

Ren's room, on day 2, uses the same way of decorating with three spots. These choices don't count toward `style`.

| Spot | Options |
|---|---|
| Display case | Tall, wide, or wall-mounted. All clear acrylic with thin ink edges and five small stands |
| Trading cards | A neat grid, a row, or one stack. Card backs only, in one plain design |
| Case light | Soft from above, soft from below, or none |

---

## Day 1

### 1. Arrival (about 1 minute)

Black screen. Text fades in, one line at a time, with a longer pause before the last one.

> A loving family is looking for a live-in designer.
> Your room is ready.
> You'll fit right in.
> We measured.

A door opens. The hallway, late afternoon. Mom stands perfectly centered.

**MOM:** You're here. You're exactly on time.
**MOM:** We've been looking forward to you.

Ren leans out from behind her.

**REN:** You're taller than the last one.
**MOM:** There wasn't a last one, sweetheart.

*(Ren looks at the floor. Mom's smile doesn't change.)*

**MOM:** Your bags are already in your room.
**MOM:** Let's start with the kitchen. Make it cozy.

### 2. Decorate the kitchen (about 4 minutes)

Ren sits on the counter and watches. He says one line after the second, fourth and sixth piece. The view turns to him each time. For the first line he has the original too-wide smile, stretched wider (wide eyes, tiny irises, a grin full of teeth), which drops just after he finishes. Before that first turn there are about 2 seconds of silence, and his scare sound plays once, on the frame his face comes into view.

**REN:** She likes it when things match.
**REN:** Dad's working late. He's always working late.
**REN:** It looked like this before, too.

### 3. Dinner (about 1.5 minutes)

Mom and Ren sit. Two chairs are empty. All four places are set. The player stands, because there's nowhere to sit.

Mom looks slowly around the room.

- *warm:* **MOM:** Oh, it's just how I remember it.
- *plain:* **MOM:** Neat. Simple. We can grow into it.
- *bare:* **MOM:** You left so much room. How thoughtful.

**MOM:** Yuki eats in her room. She's shy with guests.

**PLAYER chooses:**
- "Is anyone else coming?" → **MOM:** Souta's working late. We're all home, though. We're always all home.
- "Should I grab a chair?" → **MOM:** Not tonight.

**REN:** *(quietly)* Not tonight.

**MOM:** It's late. Your bed is made.

### 4. Night 1 (about 3 minutes)

The player's room. A bed, a lamp, a window showing only fog. One small, closed charcoal suitcase stands beside the bed. It can't be opened. Text: *Get some sleep.*

Three soft taps from the hallway.

**PLAYER chooses:**
- "Go to sleep" → the player lies down at once. Skip to scare 1, in bed.
- "Check who's outside" → the player opens their door and walks out.

**The hallway.** Light shows under Yuki's door. On approach:

**YUKI:** *(through the door)* You're the designer.
**YUKI:** Has she asked about the chair yet?

- "What chair?" → **YUKI:** Okay. Good. Then there's still time.
- "Are you all right?" → **YUKI:** I'm just tired of being remembered.

**YUKI:** If Dad comes home, don't turn around.
**YUKI:** Do me a favor. Count the doors before you go to sleep.
**YUKI:** Then count them again tomorrow.

The light under her door goes out. Set `talkedToYuki`.

**Fake-out.** Walking back, all sound drops away for 2 seconds. Nothing happens. A pipe ticks. Sound returns.

**Scare 1 (small).** The player reaches their own door and turns around, or opens it. Ren is standing one step behind them, completely still, not blinking. His scare sound plays once, 0.6 seconds, a little quieter than Mom's, in the same frame.

**REN:** You're supposed to be asleep.

He walks away at a normal pace. If the player went straight to bed, they instead open their eyes and he's beside the bed with the same sound and the same line.

**Scare 2 (Mom, over the bed).** Both paths. Ren has gone. The player gets into bed, or stays there.
1. Their eyes close. All sound stops for 2 seconds.
2. Their eyes open. Only the empty ceiling, for 2 seconds. They close again.
3. They open. Mom is leaning over the bed and her face fills the view: large outlined eyes with tiny pupils, a very wide thin smile, head slightly tilted. Her night 1 sound lands in the same frame. She doesn't blink, breathe or move.
4. Exactly 1 second, with the sound at full scare volume throughout. Cut to black and silence in the same frame, then breakfast.

Nobody mentions it in the morning.

---

## Day 2

### 5. Breakfast (about 2 minutes)

Morning light. The hallway has **four** doors. Where Yuki's was, a door is painted on the wall: flat, slightly crooked, in dried rose. Its painted handle can't be used. If touched, it sounds like solid wall.

In the kitchen, the table has three place settings and four chairs.

Mom never brings up Yuki first. Only the player does.

**MOM:** Good morning. Did you sleep?

**PLAYER chooses, if `talkedToYuki` is yes:**
- "What happened to Yuki's door?" → **MOM:** Whose door? *(a pause that's too long)* That's only a wall. It's always been painted that way.
- "Where's Yuki?" → **MOM:** Who, dear? *(she is still smiling. For 0.15 seconds her eyes are real, with no sound. Then her normal face is back.)* It's just the three of us. And you.
- Say nothing → **MOM:** You're quiet today. That's all right. The house likes quiet.

**PLAYER chooses, if `talkedToYuki` is no:**
- "Wasn't there another door in the hallway?" → **MOM:** That's only a wall. It's always been painted that way.
- "Is Yuki coming to breakfast?" → **MOM:** Who, dear? *(she is still smiling. For 0.15 seconds her eyes are real, with no sound. Then her normal face is back.)* It's just the three of us. And you.
- Say nothing → **MOM:** You're quiet today. That's all right. The house likes quiet.

Ren waits until Mom turns to the sink.

If `talkedToYuki` is yes:

**REN:** *(whisper)* You counted, didn't you.
**REN:** Don't tell her you counted.

If `talkedToYuki` is no:

**REN:** *(whisper)* She knocked, you know.
**REN:** You slept through it.

Then, on every path: one slow, heavy knock from inside Mom and Dad's room. Ren stops moving.

**MOM:** *(without looking up)* Souta's working late.

It is morning. Nobody explains it.

### 6. Ren's room (about 2 to 3 minutes)

After breakfast, Ren waits in his doorway. His door is open for the first and only time.

**REN:** Can you do my room too?
**REN:** I want a clear case. For my figures and my trading cards.
**REN:** So nobody goes missing.

The room is small, tidy and too neat for a kid: a bed, a low desk, and one window showing only fog. The player decorates three spots: the display case, the trading cards and the case light.

**Reveal.** When the third piece is placed, the case is filled. Four simple figures: Mom, Dad, Ren, and Yuki, who faces the wall. Dad's face is blank. The fifth stand is empty, with a thin dried rose edge.

**REN:** That's everybody.

**PLAYER chooses:**
- "Why is that one facing the wall?" → **REN:** I'm not supposed to have that one.
- "Who's the empty one for?" → **REN:** It's not finished yet. *(He looks at the player a little too long.)*
- "They look great." → **REN:** They don't move when you're looking.

**MOM:** *(from the hallway)* Ren. Let our guest work.

If the player looks back from the doorway, every figure has turned to face them. No sound and no camera move. The figures only ever change while they are off screen.

### 7. The request (about 3 minutes)

**MOM:** One more small thing for today.
**MOM:** Set a fifth chair, please. They don't like to be late.

**PLAYER chooses:**
- "Who doesn't?" → **MOM:** You'll feel silly when you see.
- "All right." → **MOM:** Wonderful.
- "There are only three of you." → **MOM:** Is that how many you see?

Spare chairs are in the storage closet. The player can now do one of these:

**Obey.** Pick one of three chairs (tall, plain, low) and set it at the empty place. Mom touches its back gently. **MOM:** Perfect. That's their favorite. Set `chair = obeyed`.

**Snoop.** At the back of the closet is a photo: four people outside this house, their faces turned away from the camera. On the back: *Last day before the move. Say goodbye to the house!* Set `sawPhoto`. The player still decides about the chair.

**Refuse.** Tell Mom no. **MOM:** Of course. How silly of me. She turns back to the sink. When the player next looks at the table, there are five chairs. Nobody moved. Set `chair = refused`.

### 8. Night 2 (about 3 minutes)

The player's room, darker than before. Text: *Get some sleep.* The bed can't be used.

From the kitchen comes one long scrape of a chair on the floor. Then nothing.

The hallway. Every door but the kitchen is now painted on. The kitchen light is on. A thin line of light shows under Yuki's painted door. It goes out when the player gets close.

Mom and Ren sit at the table with their backs to the player, not breathing. Five places are set. The fifth chair is pulled out.

**Scare 3 (the big one).**
1. The player steps toward the table. All sound stops.
2. The light goes out. Two seconds of near-darkness. Only the window shows.
3. The light comes back. Both chairs are empty.
4. The player turns, or 4 seconds pass. Mom's face fills the view: real eyes and a long smile, eyes open, not blinking. Her night 2 sound, a different one from night 1, lands in the same frame.
5. It lasts 3 seconds. For the first second she is completely still and the sound is at full scare volume.
6. From 1 second the sound drops to about 10% over 0.3 seconds and stays there until the cut. She leans in very slowly, eyes locked on the player.
7. From 2.5 to 3 seconds her smile widens slightly. Cut to black, and the sound stops in the same frame. Hold in silence for 2 seconds.

### 9. The chair (about 2 minutes)

The light is warm. Everything is normal. Mom and Ren are seated and facing the player. There is food on the table.

**MOM:** Sit. It's getting cold.

The camera moves slowly toward the fifth chair. Just before its back comes into view:

**MOM:** We saved you a seat.

A one-second pause. The camera comes around to the back of the chair. A name is there: **{name}**

- *obeyed:* clawed into the wood, ragged and uneven, with a few long scratches running past the letters
- *refused:* the same, but deeper and messier, with the name scratched over itself

If `sawPhoto`, the photo stands on the table. It now shows five people.

Hold for 3 seconds.

**MOM:** You're exactly on time.

The view settles into the fifth chair, facing the table. Three soft taps come from the hallway, the same as night 1. Ren looks toward them. Mom doesn't.

**MOM:** That's only the wall.

Silence for 2 seconds. In the hallway, where every door is painted on, a door opens. Slow, heavy footsteps come closer and stop right behind the player.

A tall shadow falls across the table and the player's plate. Ren looks down.

**MOM:** Oh, good. Souta's home.

Hold for 2 seconds. The player can't turn around.

**YUKI:** *(a whisper, very close)* Don't turn around.

The view starts to turn anyway. Cut to black before anything is visible.

> WE SAVED YOU A SEAT ♡
> Night 3: Souta comes home.

After 2 seconds, smaller and in Fog, below them:

> Coming soon

---

## Timing

The scene estimates add up to about 21 minutes for someone who explores and reads everything. These are estimates to check with real players. An automatic playtest that never stops to look around takes about 7.5 minutes from Start to the last card when it checks the hallway and reads at a normal pace, and about 5.5 minutes when it goes straight to bed and skips quickly through the lines. About 1 minute of that is Ren's room.
