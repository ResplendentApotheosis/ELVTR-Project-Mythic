# Zodiac Forest: character brief and Scenario prompts

Draft, 6 Dec 2026. Covers the four heroes and the Proboscis Monkey (34 images, see `art/ART_PLAN.md` › Scope). The GDD's "The four heroes" and "Art & audio direction" win if anything here disagrees.

**Status:** nothing generated yet. Hero poses confirmed by the owner on 6 Dec 2026: the design master doubles as the idle pose, ready is a playful fight stance, cheer and celebrate are one pose, and the sixth pose is surprised / amazed.

**Owner decision still needed before generating:** each character's design notes, especially the small accessory that ties each hero to their piece colour (Kancil's gold bell, for example). Change anything you like; the prompts follow your notes.

## Order of work (Starter month 1)

| Step | What | Images (about) |
|---|---|---|
| 1 | Kancil design master: 6–8 tries, you pick one | 8 |
| 2 | Design masters for Binturong, Red Panda and Peafowl, then a side-by-side check that the four look like one cast | 24 |
| 3 | Kancil's 5 other poses and Hoof Tap, 6 tries each (the master is already the idle pose) | 36 |
| 4 | Claude cuts them out, lines them up and puts them in `assets/heroes/` | — |

About 70 images (about 350 of the month's 1,500 credits). Binturong's poses and the Monkey come in month 2, Red Panda and Peafowl in month 3, as in the art plan's timeline. Locking all four hero masters now (step 2) keeps the cast consistent and meets the GDD's "hero designs locked" milestone.

## How a character stays the same across 7 images

Starter has no model training, so consistency comes from reference images:

1. **Design master first.** One full-body image per character, in the standard view (below), standing relaxed with a friendly smile and the mouth slightly open as if talking. This image *is* the locked design, and it is also the idle / talking pose, so it ships as a game file too.
2. **Every pose uses the master as its reference image**, and the prompt starts with "the same character". Only the pose and the expression change; never the colours, markings or accessory.
3. **Also attach one approved board image** (the gold bell, `art/source/board/piece_y_1024.png`) as a style reference, so the painting matches the board.
4. **Reject a try** if it changes markings, eye colour or the accessory, adds a black outline, text, a ground shadow or a background, or crops the tail, ears or train.

## Format for every character image

- Square, plain white background, full body, nothing cropped.
- **Same view in every pose:** three-quarter view, facing the viewer's right. The game can mirror an image to face left, so no letters or one-sided symbols on accessories.
- **Same scale in every pose:** the head stays the same size and the feet stand on the same ground line, so swapping poses during an animation doesn't make the character jump or shrink.
- No motion lines and few effects: movement, sparkles and dust come from Godot (tweens and particles), not the image.
- Delivered as: originals and 1024 px masters in `art/source/heroes/<hero>/`; game files as 512 × 512 px transparent PNG in `assets/heroes/<hero>_<pose>.png`, feet on a shared baseline. Checked small (about 128 px) and in greyscale. (512 px is a proposal; it can change when the hero view is built.)

## Character style prefix

The board prefix with the object words swapped for character words. "Asian forest at dusk with paper lanterns" is dropped because on a full-body character it tends to paint a scene behind it, which spoils the cut-out.

```
2D storybook game art, chibi style, sense of wonder and innocence, soft painterly shading, rich deep jewel colours, warm golden key light from top left, cool teal shadows, soft rim light, gentle glow and tiny sparkles, no black outline, crisp readable silhouette, single cute chibi animal character about 2.5 heads tall, big glossy eyes with bright highlights, full body, three-quarter view facing right, plain white background, no ground shadow, no text
```

## Design notes and master subject lines

Each hero keeps their real animal's markings (GDD: real animals from around Yunnan and northern Myanmar) and wears one small item in their piece colour.

| Character | Design notes (proposal) | Piece link |
|---|---|---|
| **Kancil** | The smallest of the four. Warm russet-brown coat, cream belly, white stripes on the throat, small rounded ears, big dark eyes, slender legs with tiny hooves, no antlers. Cheeky half-smile. Stands on four legs | Small gold temple bell on a red cord (the yellow bell piece) |
| **Binturong** | The biggest and roundest. Shaggy black fur with silver-grey tips, pale muzzle with long white whiskers, tufted ears with white rims, warm amber eyes, very long bushy tail curling at the tip. Sits or stands upright; gentle, slightly sleepy, a little hungry | Deep sapphire-blue scarf with gold trim (the blue fan piece) |
| **Red Panda** | Rust-red fur, white face mask and ear rims, red-brown tear marks under the eyes, black legs and belly, bushy tail with darker rings. Stands on hind legs, bouncy and bold | Small peach charm on a cord around the wrist (the red peach piece) |
| **Peafowl** | Green peafowl, not the blue Indian kind: iridescent emerald and bronze-green scaled feathers, tall narrow upright crest, turquoise-blue and yellow bare face skin, long train folded behind with gold-green eyespots. Chest out, proud | Small gold-rimmed emerald leaf pin on the chest (the green leaf piece) |
| **Proboscis Monkey** (month 2) | Elder temple guide. Long drooping nose, orange-brown fur, pale cream-grey arms and legs, white tail, round belly, wise and fussy. No staff (Monkey's Staff is cut; a staff would hint at a booster that doesn't exist) | None: red-lacquer temple sash with gold trim |

**Master subject lines** (paste after the prefix):

| Character | Subject line |
|---|---|
| Kancil | Kancil, a tiny lesser mouse-deer, warm russet-brown coat, cream belly, white stripes on the throat, small rounded ears, slender legs with tiny hooves, no antlers, a small gold temple bell on a red cord around the neck, clever cheeky half-smile, mouth slightly open as if talking, standing relaxed on four legs |
| Binturong | a big round binturong bearcat, shaggy black fur with silver-grey tips, pale muzzle with long white whiskers, tufted ears with white rims, warm amber eyes, very long bushy tail curling at the tip, a deep sapphire-blue scarf with gold trim, gentle sleepy smile, mouth slightly open as if talking, sitting upright |
| Red Panda | a red panda, rust-red fur, white face mask and ear rims, red-brown tear marks under the eyes, black legs and belly, bushy ringed tail, a small peach charm on a cord around one wrist, bold bouncy grin, mouth slightly open as if talking, standing on hind legs |
| Peafowl | a green peafowl, iridescent emerald and bronze-green scaled feathers, tall narrow upright crest, turquoise-blue and yellow face skin, long train folded behind with gold-green eyespots, a small gold-rimmed emerald leaf pin on the chest, proud chest out, eyes half-closed and pleased, beak slightly open as if talking |
| Proboscis Monkey | an elderly proboscis monkey temple guide, long drooping nose, orange-brown fur, pale cream-grey arms and legs, white tail, round belly, a red-lacquer temple sash with gold trim, wise fussy expression, mouth slightly open as if talking, standing upright with hands behind his back |

## Poses (confirmed by the owner, 6 Dec 2026)

Six poses per hero, as the GDD's asset list says. The idle pose is the design master itself. For the other five, each pose line goes after the prefix as: `the same character as the reference image, <pose line>, same colours, markings and accessory`.

| Pose | Where it shows | Pose line |
|---|---|---|
| Idle / talking | Story cards, dialogue, the map | none: this is the design master |
| Ready | Level start | see the per-hero lines below (a playful fight stance) |
| Cheer / celebrate | Big combo callout, level won, fragment freed | jumping with joy, big open smile, eyes squeezed shut in delight, gold sparkles around |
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

Per-hero changes to the shared lines: Kancil stands on four legs, so "jumping" becomes "hopping with front hooves up" and "one paw" becomes "one front hoof". Peafowl uses wings for paws and keeps the train folded except in Cheer / celebrate (half-fanned) and Feather Fan (fully fanned).

**Booster action poses** (one each; Godot moves them):

| Hero | Booster | Pose line |
|---|---|---|
| Kancil | Hoof Tap (level 11) | rearing up on hind legs, one front hoof stamping down, focused clever look, a small gold spark ring under the hoof |
| Binturong | Tail Slam (23) | long bushy tail swung high overhead in a big curl, about to slam down, determined happy face |
| Red Panda | Bamboo Dash (29) | dashing forward low and fast, holding a short bamboo stick out in front, ears back, gleeful |
| Peafowl | Feather Fan (36) | train fully fanned in a wide half-circle, eyespots glowing gold, wings spread, eyes closed proudly |

**Monkey's six** (month 2; not yet confirmed; his master is his idle pose too): idle (the master, hands behind back); lecturing (one finger raised, eyes closed); the level 25 reveal (arms spread wide, solemn wonder); pointing the way (arm out to the right); surprised (eyes wide, nose twitching); approving (slow nod, warm smile).

## After generating

Drop the chosen originals into `art/source/heroes/<hero>/` (or attach them in a chat). Claude removes the white background, scales every pose to the master's head size, sets the feet on one baseline, exports the 512 px game files and adds a row per file to `ASSET_LOG.md`.

**Code still to build (presentation only, a crew task, after the first Kancil images):** the game has no hero view yet; heroes only appear as booster button captions. It needs a hero image lookup (like `ObstacleTheme.TEXTURES`) and a callout view in `src/presentation/` that shows the right pose with the hero's line at level start, big combos, few moves left, fail, win and booster use (GDD › The four heroes › How they talk).
