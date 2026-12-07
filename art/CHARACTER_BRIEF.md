# Zodiac Forest: character brief and Scenario prompts

Draft, 6 Dec 2026. Covers the four heroes and the Proboscis Monkey (34 images, see `art/ART_PLAN.md` › Scope). The GDD's "The four heroes" and "Art & audio direction" win if anything here disagrees.

**Status:** nothing generated yet. Hero poses confirmed by the owner on 6 Dec 2026: the design master doubles as the idle pose, ready is a playful fight stance, cheer and celebrate are one pose, and the sixth pose is surprised / amazed.

**Each hero carries their board piece (owner, 6 Dec 2026):** Kancil wears the gold bell, Binturong holds the blue fan, Red Panda's favourite fruit is the peach, and Peafowl's piece link is open (the owner is considering changing the green leaf piece to a simple green peafowl feather). **Kancil's design master is locked** (revised 7 Dec after a 12-person survey, see `art/surveys/2026-12-07-kancil-master.md`: rounder ears and body, shorter legs, less like a film fawn; large ears and eyelashes kept): `art/source/heroes/kancil/kancil_master_reference.png`.

## Order of work (Starter month 1)

| Step | What | Images (about) |
|---|---|---|
| 1 | Kancil design master: 6–8 tries, you pick one (**done 6 Dec**) | 8 |
| 2 | Design masters for Binturong, Red Panda and Peafowl, then a side-by-side check that the four look like one cast | 24 |
| 3 | Kancil's 5 other poses and Hoof Tap, 6 tries each (the master is already the idle pose) | 36 |
| 4 | Claude cuts them out, lines them up and puts them in `assets/heroes/` | — |

About 70 images (about 350 of the month's 1,500 credits). Binturong's poses and the Monkey come in month 2, Red Panda and Peafowl in month 3, as in the art plan's timeline. Locking all four hero masters now (step 2) keeps the cast consistent and meets the GDD's "hero designs locked" milestone.

## How a character stays the same across 7 images

Starter has no model training, so consistency comes from reference images:

1. **Design master first.** One full-body image per character, in the standard view (below), standing relaxed with a friendly smile and the mouth slightly open as if talking. This image *is* the locked design, and it is also the idle / talking pose, so it ships as a game file too.
2. **Every pose uses the master as its reference image**, and the prompt starts with "the same character". Only the pose and the expression change; never the colours, markings or piece item.
3. **Also attach one approved board image** (the gold bell, `art/source/board/piece_y_1024.png`) as a style reference, so the painting matches the board.
4. **Reject a try** if it changes markings, eye colour or the piece item, adds a black outline, text, a ground shadow or a background, or crops the tail, ears or train.

## Format for every character image

- Square, plain white background, full body, nothing cropped.
- **Same view in every pose:** three-quarter view, facing the viewer's right. The game can mirror an image to face left, so no letters or one-sided symbols on items or robes.
- **Same scale in every pose:** the head stays the same size and the feet stand on the same ground line, so swapping poses during an animation doesn't make the character jump or shrink.
- No motion lines and few effects: movement, sparkles and dust come from Godot (tweens and particles), not the image.
- Delivered as: originals and 1024 px masters in `art/source/heroes/<hero>/`; game files as 512 × 512 px transparent PNG in `assets/heroes/<hero>_<pose>.png`, feet on a shared baseline. Checked small (about 128 px) and in greyscale. (512 px is a proposal; it can change when the hero view is built.)

## Character style prefix

The board prefix with the object words swapped for character words, and no sparkles or glow (owner, 6 Dec, same as the board): loose sparkles break the cut-out and change from pose to pose, so Godot adds them as particles instead. The shine in the eyes and the rim light stay. "Asian forest at dusk with paper lanterns" is dropped because on a full-body character it tends to paint a scene behind it, which spoils the cut-out.

```
2D storybook game art, chibi style, sense of wonder and innocence, soft painterly shading, rich deep jewel colours, warm golden key light from top left, cool teal shadows, soft rim light, no black outline, crisp readable silhouette, single cute chibi animal character about 2.5 heads tall, big glossy eyes with bright highlights, full body, three-quarter view facing right, plain white background, no ground shadow, no text
```

## Design notes and master subject lines

These are the subject lines the owner was given on 6 Dec (claude.ai project handoff), with three changes so each master can also be the idle pose: "mouth slightly open as if talking", "standing relaxed" (Red Panda's playful ready stance moved to the Ready pose), and the Monkey's raised finger and lantern glow taken out (the finger is his lecturing pose; a glow behind him spoils the cut-out). Each hero carries their board piece, so a hero's piece on the board points back to them (GDD: each hero owns one piece colour). Kancil is locked; the other lines swap the 6 Dec scarves for the piece items.

| Character | Subject line (paste after the prefix) |
|---|---|
| Kancil (yellow) | **Locked.** Attach `kancil_master_reference.png` (the owner's chosen image, mirrored to face right) to every pose; describe him as: Kancil a small clever mouse-deer, warm brown fur, cream muzzle, white stripe down the chest, big glossy amber-brown eyes, large rounded pink-lined ears, round compact body, short slender legs and dark hooves, small white-tipped tail, a small gold temple bell with a red tassel on a red cord around the neck |
| Binturong (blue) | Binturong a big gentle bearcat, about 2.5 heads tall, slightly larger and rounder than the others, shaggy dark charcoal fur with soft silver tips, long bushy curling tail, small tufted ears, sleepy kind amber eyes, holding a small open deep sapphire-blue paper folding fan with bamboo ribs in one paw, shy curious smile, mouth slightly open as if talking, standing relaxed, Asian forest festival feel |
| Red Panda (red) | Red Panda a bold bouncy red panda, about 2.5 heads tall, rich russet-red fur, white face markings, big fluffy ringed tail, dark legs, bright eager eyes, holding a plump deep-red peach with one small green leaf in both paws (its favourite fruit), cheeky grin, mouth slightly open as if talking, standing relaxed on hind legs, Asian forest festival feel |
| Peafowl (green) | Peafowl a proud green peafowl, about 2.5 heads tall, iridescent deep emerald and teal feathers, tall crest, long eyespot tail train held up behind, warm kind eyes, small gold accents, confident showy smile, beak slightly open as if talking, standing relaxed, Asian forest festival feel |
| Proboscis Monkey (month 2) | a wise old proboscis monkey, about 2.5 heads tall, big long nose, round belly, warm orange-tan fur with cream face and arms, bushy white eyebrows, small round spectacles, simple jade-green temple robe with a red sash, a string of jade beads, hands clasped behind his back, knowing smile, mouth slightly open as if talking, standing relaxed |

No staff for the Monkey: Monkey's Staff is cut, and a staff would hint at a booster that doesn't exist.

**Avoid box** (Scenario's negative prompt, every image): `black outline, thick lineart, flat colours, photorealistic, text, watermark, logo, frame, border, multiple objects, busy background, cropped, ground shadow, sparkles, glitter, floating particles, glow halo`

**Style reference for the other characters:** attach the Kancil master as well as the bell, so the whole cast shares one painting style and size.

**Peafowl's piece link waits on the leaf-or-feather decision.** If the green piece becomes a feather, Peafowl needs no extra item (the piece comes from its own train). If it stays a leaf, add `a single deep emerald leaf tucked behind the crest`.

**Props in action poses:** when a booster pose needs the paws (Red Panda's bamboo stick, Binturong's tail swing), the piece item stays visible: the peach tucked under one arm, the fan held in the other paw.

**If Kancil drifts** towards a tall fawn (a Gemini try did, and it also drifted towards a famous film fawn: avoid), add `tiny round mouse-deer, short body, no spots`.

## Poses (confirmed by the owner, 6 Dec 2026)

Six poses per hero, as the GDD's asset list says. The idle pose is the design master itself. For the other five, each pose line goes after the prefix as: `the same character as the reference image, <pose line>, same colours, markings and piece item`.

| Pose | Where it shows | Pose line |
|---|---|---|
| Idle / talking | Story cards, dialogue, the map | none: this is the design master |
| Ready | Level start | see the per-hero lines below (a playful fight stance) |
| Cheer / celebrate | Big combo callout, level won, fragment freed | jumping with joy, big open smile, eyes squeezed shut in delight |
| Worried | Few moves left | nervous, ears back, a small sweat drop, looking up |
| Try again | Level failed | a little sheepish but encouraging, small warm smile, one paw raised as if saying "let's try again" (nobody blames the player) |
| Surprised / amazed | Story moments: the fragment starts to glow (30), the Monkey's reveal (25), the Rat waking (50) | eyes wide and sparkling, mouth open in an amazed "oh", leaning back a little, one paw near the cheek |

**Ready, per hero** (a playful fight stance, like play-fighting, never fierce: the tone is wonder and innocence, and Kancil "wins by thinking, not fighting"):

| Hero | Ready pose line |
|---|---|
| Kancil | crouched low on four legs, ears up, clever sly grin, ready to spring, eyes sizing up the problem |
| Binturong | up on hind legs, soft paws raised like a big gentle boxer, tail curled behind, brave but slightly unsure smile |
| Red Panda | up on hind legs, arms up and paws in little fists, play-fighting and bouncing, eager grin |
| Peafowl | wings half-spread, crest up, chin high, striking a dramatic heroic pose |

Per-hero changes to the shared lines: Kancil stands on four legs, so "jumping" becomes "hopping with front hooves up" and "one paw" becomes "one front hoof". Peafowl uses wings for paws and holds the train up behind (not fanned) except in Cheer / celebrate (half-fanned) and Feather Fan (fully fanned).

**Booster action poses** (one each; Godot moves them):

| Hero | Booster | Pose line |
|---|---|---|
| Kancil | Hoof Tap (level 11) | rearing up on hind legs, one front hoof stamping down, focused clever look |
| Binturong | Tail Slam (23) | long bushy tail swung high overhead in a big curl, about to slam down, determined happy face |
| Red Panda | Bamboo Dash (29) | dashing forward low and fast, holding a short bamboo stick out in front, ears back, gleeful |
| Peafowl | Feather Fan (36) | train fully fanned in a wide half-circle, eyespots glowing gold, wings spread, eyes closed proudly |

**Monkey's six** (month 2; not yet confirmed; his master is his idle pose too): idle (the master, hands behind back); lecturing (one finger raised, eyes closed); the level 25 reveal (arms spread wide, solemn wonder); pointing the way (arm out to the right); surprised (eyes wide, nose twitching); approving (slow nod, warm smile).

## The 12 guardians (template)

Same character prefix as the heroes. Every guardian wears the same small jade-and-gold guardian collar with a round jade medallion, so the twelve read as one set. Guardians are on the player's side, so warm colours (and red) are fine for them.

**Order for each guardian** (one design, three images, all from the same reference):

1. **Restored** (design master): `{animal}, a wise ancient zodiac guardian, about 2.5 heads tall, a little grander than the heroes, calm kind eyes, a small jade-and-gold guardian collar with a round jade medallion, standing proud and still`
2. **Statue** (edit of 1): `the same character as the reference image, now a weathered statue of carved jade-grey stone on a small round stone plinth, eyes closed, patches of moss, a few fine cracks, only stone and moss colours`
3. **Cracked and glowing** (edit of 2, the reveal stage): `the same statue as the reference image, warm gold and jade light shining out through many cracks, a few small stone chips lifting off`

**MVP needs:** the Rat (all three), plus a statue for each of the other 11 for the level 25 poster (compose the 12 in Krita; AI miscounts). The other 11 restored images are post-MVP, but each statue still needs its restored image first as the reference.

| Guardian | {animal} |
|---|---|
| Rat (first, MVP) | a small round rat with big round ears, bright clever eyes, twitchy whiskers and a long thin tail |
| Ox | a sturdy young ox with short curved horns, broad shoulders and a calm patient face |
| Tiger | a bold tiger cub with strong black stripes and big paws |
| Rabbit | a gentle rabbit with long upright ears and a fluffy round tail |
| Dragon | a small chibi Chinese dragon, long serpent body, little antlers, flowing whiskers, cloud-like mane, four short legs |
| Snake | a smooth coiled snake with a calm wise face, head raised |
| Horse | a small sturdy mountain pony with a flowing mane |
| Goat | a goat with spiralled horns and a little beard |
| Monkey | a golden snub-nosed monkey, golden-orange fur, pale blue face, tiny snub nose (not the Proboscis Monkey) |
| Rooster | a proud rooster with a tall comb and long sweeping tail feathers |
| Dog | a loyal dog with perked ears and a curled tail |
| Pig | a round cheerful pig with a soft snout and curly tail |

The Monkey is a golden snub-nosed monkey (handoff decision), so he doesn't look like the Proboscis Monkey guide. The other eleven are the classic zodiac animals; give any of them a regional species if you prefer.

## The Nian and its forces

Villains use a cold Curse prefix instead of the character prefix: indigo, violet, ash grey and ink-black smoke, never red, orange or fire (GDD: those belong to the player's side), storybook-spooky, not scary. They **face left**, towards the heroes, who face right. Smoke stays close to the body so the cut-out works.

```
2D storybook game art, storybook-spooky but not scary, soft painterly shading, cold curse palette of deep indigo, violet, ash grey and ink-black smoke, cool violet rim light, no red, no orange, no fire, no warm glow, no black outline, crisp readable silhouette, single character, full body, three-quarter view facing left, plain white background, no ground shadow, no text
```

**Villain avoid box:** `red, orange, fire, flames, warm glow, blood, gore, horror, realistic, black outline, thick lineart, text, watermark, logo, frame, busy background, cropped, floating particles, sparkles`

| Villain | Where it shows | Subject line |
|---|---|---|
| The Nian | Main villain (posters, cliffhanger) | the Nian, a huge folklore beast, lion-like, a shaggy ink-black and indigo mane, one short curved horn on its forehead, a wide toothy grin with blunt rounded teeth, glowing violet eyes, ash-grey body with stone-like scales, thick heavy paws, wisps of ink-black smoke curling close to its mane, looming and mischievous rather than scary, bigger and less chibi than the heroes, about 3 heads tall |
| Creep Wraith | Hard levels from 15 (story cards) | a Creep Wraith, a floating ghost of ink-black smoke and violet goo, loosely wrapped in tattered grey bandage strips like a mummy, two round glowing violet eyes, long wispy arms, no legs, its tail fading into smoke, sneaky and sulky rather than scary |
| Stone Golem | Hard levels from 40 (story cards) | a Stone Golem, a hulking chunky creature built from cracked dark slate and ash-grey boulders, glowing indigo-violet cracks and cursed swirls carved on its chest, small glowing violet eyes, huge heavy fists, clumsy and grumpy rather than scary, about 3 heads tall |

The Golem is dark slate with violet cracks and no moss, so it never looks like a guardian statue (jade-grey stone with moss, warm light when it cracks).

## After generating

Drop the chosen originals into `art/source/heroes/<hero>/` (or attach them in a chat). Claude removes the white background (flood-fill from the edges only, as for the board, so light areas inside stay), scales every pose to the master's head size, sets the feet on one baseline, exports the 512 px game files and adds a row per file to `ASSET_LOG.md`.

**Code still to build (presentation only, a crew task, after the first Kancil images):** the game has no hero view yet; heroes only appear as booster button captions. It needs a hero image lookup (like `ObstacleTheme.TEXTURES`) and a callout view in `src/presentation/` that shows the right pose with the hero's line at level start, big combos, few moves left, fail, win and booster use (GDD › The four heroes › How they talk).
