# Sound brief for Zodiac Forest

Written 26 Dec 2026 by the art and docs chat, for the owner and for the sound agent the crew will create. Plain English first; the numbers come from the GDD section "Feel, juice & sound" and are not new. Updated the same night with the owner's answers (section 9) and sound direction (section 3).

## 1. Where we are

- The game has **no sound code and no sound files yet**. There is no `SfxQueue` in `src/`, and no `assets/audio` folder.
- The GDD names a research file, `mv_sound_analysis.md`. It is **not in the repo**. The GDD's own numbers are the spec until someone finds that file.
- Sound is on the GDD's cut list at item 3: "Recorded sound library: use stock sounds and keep the three-layer timing rules". So stock sounds are an accepted fallback. We should still aim for a few sounds that are really ours: the match hit, the Crane, the Orb.
- Sound must wait for the animation build. The sounds hit on the animation's contact frames, so they can only be timed once the new animations exist. The list and the sourcing can be done now.

## 2. What the GDD already decides

**Every move is three sounds**

| Layer | When | Level | Character |
|---|---|---|---|
| Swap tick | 100 to 300 ms before the move registers | 10 to 12 dB below the hit | Soft, low (about 400 Hz), about 115 ms decay |
| Match hit | 0 to 150 ms after | Loudest | Short, punchy (about 570 Hz), about 90 ms decay |
| Collect ring | 250 to 300 ms after | Nearly as loud as the hit | Brighter (about 970 Hz), about 200 ms tail as pieces fly to the goal counter |

Each layer is pitched above the last, so every move resolves upwards.

**Rhythm and materials**
- Cascade hits every 120 to 180 ms. If several land within about 40 ms, delay or drop some.
- Breaks are 3 to 7 tiny randomised "shard" hits 60 to 120 ms apart, never one sample.
- Randomise every sound: plus or minus 1 to 2 semitones, plus or minus 2 dB, 4 to 6 variants.
- Element families: **Earth** (stone, wood, roots) deep dry knocks. **Water** (ice, dew, goo) viscous pitch glides, rising when dew spreads and falling when goo clears. **Fire** (lanterns, embers) crackle-and-snap shards with an airy tail. **Air** (feathers, chimes) swept whooshes and glassy ticks. **Curse** (the Nian's own hazards only) low drones and one heavy heartbeat.
- Big combos build in stages: a shimmer bed, rhythmic zaps, one big release, a separate final pop. The Paper Crane gets a rising charge and one crystalline ping.
- The Firecracker blast is 0.2 s with a short phone haptic.

**Godot setup:** a pool of 8 to 12 `AudioStreamPlayer` voices, one `AudioStreamRandomizer` per sound family, separate SFX and Music buses, music ducked 3 to 6 dB during big combos, shard sequences scheduled by a small timer queue.

**Rule:** game logic resolves instantly; a separate animation and sound queue plays the results. Sound never changes a rule or an event.

**Music:** pentatonic, upbeat loops: map, play, boss, win. Budget line: about US$20.

## 3. The sound list

**Owner's sound direction (26 Dec 2026).** These come first and decide what the rest sounds like:
- **Tiles dropping and cascading** should sound like weighted plastic or single plywood coins or pieces falling, or cups clicking. A solid, dry, physical "clack", never a soft thud or a synthetic blip.
- **The Paper Crane** gets a **strong flutter** (a flurry of paper and wings), loud enough to be a signature of the game.

**How the falling clack works.** Each piece that comes to rest plays one clack (a piece passing through plays none, as in the GDD's fall rule). Columns are staggered 0.02 s, so many pieces land within about 40 ms. The GDD says to delay or drop sounds that land that close. So the sound agent plays one short **rattle** per cascade step, made of at most 3 or 4 clacks with random pitch and volume, and drops the rest. Each following cascade step goes up one small pitch step, so a long chain sounds like it is climbing. With the voice pool at 8 to 12 this fits easily.

**How the Crane flutter works.** Take-off is a strong flutter burst. The flight is a continuous flutter that fades as the Crane travels. The landing keeps the GDD's one crystalline ping, with a short flutter settling under it. This replaces the GDD's "rising charge" as the lead sound; the charge can stay as a quiet layer under the flutter. A Crane carrying a Rocket or Firecracker flutters the same, with the item's own sound at the landing.

"Cue" is the moment in the animation that triggers it. Priority: **P1** the game feels wrong without it, **P2** the specials and obstacles, **P3** polish. Roughly 75 sounds in all, but code variation (pitch and volume) means 1 to 3 recorded takes each is enough, not 4 to 6.

**Core move (P1)**
1. Swap tick. 2. Invalid swap bounce (soft thud). 3. Match hit, in 3 sizes (3, 4, 5 or more pieces). 4. Collect ring. 5. Cascade hit, pitched up one step per chain step. 6. **Piece lands: the falling clack and rattle** (weighted plastic, plywood coins or cups clicking; see above). This is a P1 signature sound, not a soft detail. 7. Shard hits for breaks (3 to 7 per break, by element).

**Specials (P2)**
8. Special created (a 0.35 s shimmer), four flavours: Rocket, Firecracker, Crane, Orb. 9. Rocket fire (whoosh plus beam). 10. Firecracker blast (0.2 s, with haptic). 11. **Crane flutter** (strong): take-off burst, flight flutter that fades, landing flutter settle plus one crystalline ping; the old rising charge as a quiet layer. This is a P1 signature sound. 12. Orb armed (a quiet hum while it waits), Orb fire (the glitter wave, nearest target first, a dissolve at the end). 13. Combo stages: shimmer bed, zaps, big release, final pop, plus one version for each combo. 14. Orb + Orb. 15. Crane bump ticks (like Newton's cradle). 16. Win finale: Rockets appear (one soft pop), take-off together, moves counter ticks.

**Hero boosters (P2).** Each starts with the icon pop (a bright UI chime, about 0.3 s), then:
17. Hoof Tap (hoof thud plus a ring). 18. Tail Slam (whoosh, then a heavy thump). 19. Peach Toss (throw whoosh, a pop per cell as the peach passes, a juicy splat at the end). 20. Feather Fan (flutter sweep over 0.3 s).

**Obstacles, by element (P2)**
21. Withered bramble: wood crack (Earth). 22. Creep moss: soft tear (Earth). 23. Creep goo: wet hit; clear = falling glide (Water). 24. Healing dew: rising glide as it spreads (Water). 25. Paper-screen lantern: paper tear, crackle, a warm "lit" whoosh (Fire). 26. Harvest cart: wood creak, a sparkle per freed piece, a roll-off. 27. Fallen pillar: stone knock, crack, crumble (Earth). 28. Pangolin: unroll, a happy chirp as it rolls off. 29. Mummified creature: cloth unwrap, a freed chime. 30. Lost hatchling: a peep. 31. Soul fragment collected: a clear chime. 32. Frozen idol: ice crack (Water). 33. Water gourd: cork pop plus splash. 34. Creep Wraith's goo spreading: a low drone (Curse), plus one heavy heartbeat for the Nian.

**Interface and story (P1 for taps, P3 for the rest)**
35. Button tap, popup open and close. 36. Level start. 37. Level win jingle, level fail sting. 38. Coin tally ticks. 39. Streak chest open. 40. Story panel advance and the hero quip pop. 41. Map: level unlock, guardian wakes. 42. Tutorial prompt appears, hint wiggle.

**Music (P1 for two, P3 for the others)**
Map, play (a loop that can run for minutes), boss (for the Nian levels), win. **All upbeat** (owner, 26 Dec 2026), in line with the GDD's pentatonic, upbeat loops, so even the boss track stays lively and only gets heavier. Start with **map and play**.

**Voices.** None: the heroes' quips stay as text (owner, 26 Dec 2026).

## 4. Where the sounds come from

The rule for every source: **log it in `ASSET_LOG.md` before it is added to the game**: the file, where it came from (with a link), the author, the licence, whether a credit is needed, and who made it (Third party, Human or AI → Human). The store's AI disclosure depends on this.

The owner will not record sounds, so the order is **stock first** (decided 26 Dec 2026):
1. **CC0 stock** (no credit needed). Kenney's audio packs are CC0. Freesound lets you filter to CC0 only; **only use CC0 there**, since the site mixes licences. For the falling clack, look for poker chips or coins on wood, plastic tokens and dice dropped on a table, wooden blocks and cups clicking. For the Crane flutter, look for a bird or pigeon wing flap, a flurry of wings and paper flapping or flicking, and layer two or three.
2. **Free music**, as long as it is upbeat (owner, 26 Dec 2026): CC0 loops first, and any free track with a clear game-use licence. Buy a paid track or loop pack only if the free ones sound cheap, from the music budget of about US$20, and only if the licence allows games, commercial use and a mobile and web build.
3. **AI-generated sound is allowed in principle** (owner, 26 Dec 2026), but each tool's current commercial-use terms must be checked and written in the DECISION_LOG before its sound goes in the game. The 13 Dec 2026 confirmation covers Gemini images only. Anything AI-made is logged "AI → Human". Useful for the Crane flutter or a stylised Orb wave if stock falls short.
4. **Layering and editing stock** (mixing, pitching, trimming) is allowed and logged as Third party plus Human, with every source file listed.

This chat cannot reach those websites, so the owner downloads the files (or the crew agent does, if its machine can) and sends them here for checking and logging.

**Do not use** anything from Match Villains or any other game (the GDD says no MV names, art or characters), and no clips without a clear licence.

## 5. Files and format (recommendations)

- Folders: `assets/audio/sfx/<element or group>/` and `assets/audio/music/`.
- Names: `sfx_<name>_<number>.ogg` and `music_<name>.ogg`, using the same letters-digits-underscore rule as the art.
- Format: OGG Vorbis. Sound effects in mono at 44.1 kHz, peaks no louder than minus 1 dBFS. Music in stereo. Keep the total small, since the web build downloads everything.
- Loop points: music loops must loop without a click, and the agent checks that.
- Loudness: the match hit and the falling clack are the reference. The swap tick is 10 to 12 dB below it and the collect ring is just under it, as the GDD says.

## 6. How it connects to the game

- The sound agent works from the same animation events as the animation agent. A sound starts on the animation step's **contact frame**, not on the logic event, so it lines up with what the player sees.
- Voices: a pool of 8 to 12. If more than that are asked for, drop the quietest and keep the hit, the collect ring and any special.
- Settings the game needs (owner, 26 Dec 2026): a sound off switch, a music off switch, and it respects the phone's silent switch. Haptics for the Firecracker and big combos are on by default with an off switch.
- Music ducks 3 to 6 dB during big combos and the win finale.
- Tests: the test-engineer writes them first, as for animation: for example, one sound per cue, never more voices than the pool, no sound when muted, and sound never changes events.

## 7. Draft agent for the crew chat

For the crew to create as `.claude/agents/sound-audio.md`, in the style of `animation-juice`:

```
---
name: sound-audio
description: Sound agent for Zodiac Forest. Owns the audio buses and voice pool, SfxQueue, the cue map from animation steps to sounds, music playback, ducking, mute and volume settings, haptics, and the list of sounds still needed. Delivers the sound part of the GDD section "Feel, juice & sound". Never changes game rules or events.
tools: Read, Write, Edit, Glob, Grep, Bash
model: inherit
---

You are the Sound agent for Zodiac Forest (Godot 4.7 / GDScript, web and Android). The owner is learning Godot: short plain English, explain a term in a few words the first time.

## Your job
Make the game meet the sound parts of the GDD section "Feel, juice & sound": three-layer move sound, cascades on a 120 to 180 ms pulse, shard-style breaks, element families, randomised variants, music ducking. Meet its numbers; do not invent new ones.

## Where you write
src/audio/ and the audio hooks in src/presentation/ (cue calls only), tools/timing/ for probes. Never edit tests/, spec/, levels/, docs/, research/, data/ or assets/ (sound files come from the art and docs chat; list what is missing). Never change a game rule or an event.

## Read first
handoffs/sound-brief.md, the GDD section Feel, juice & sound, handoffs/animation-timing-log-2026-12-26.md, spec/interaction_rules.md (IR-1xx, IR-2xx on presentation), tests/API_CONTRACT.md.

## Rules of work
- Sound starts on the animation step's contact frame; logic never waits for sound.
- You cannot hear audio. Test by logging each cue (name, start time, voice, bus, volume) in the headless sim and checking the timings and voice counts against the brief.
- Tests come from the test-engineer, written before your code.
- Never use a sound that is not in ASSET_LOG.md. If a file is missing, play nothing and list it.
- Report: what changed, cue timings, sounds still needed, anything unverified.
```

Because nobody on the crew can listen, **the owner is the only ear**. The agent builds the wiring and timing; the owner listens to each batch and says "too loud", "too harsh", "fine".

## 8. Order of work

1. Animation build finishes and the owner plays it. (now)
2. The owner's answers are in section 9. The sound agent is created in the crew chat.
3. P1 sounds sourced and logged (the falling clack, the Crane flutter, core move, taps, map and play music). Wire them, owner listens. Get the clack and the flutter right first: they decide how the game feels.
4. P2 (specials, boosters, obstacles). Owner listens in batches by element.
5. P3 polish, only if time allows. If a milestone slips, this is the first to go (cut list item 3).

## 9. Owner decisions (26 Dec 2026)

1. **Voices:** none. Hero quips stay as text.
2. **Music:** free is fine, as long as it is upbeat. Buy only if the free loops sound cheap.
3. **Recording:** the owner will not record. Use stock sound wherever possible.
4. **AI-made sound:** allowed, once each tool's terms are checked and recorded in the DECISION_LOG.
5. **Phones:** a sound off switch and a music off switch, respect the silent switch, haptics on with an off switch.
6. **Direction:** tiles falling and cascading sound like weighted plastic, plywood coins or cups clicking. The Crane gets a strong flutter.

7. **Everything else:** the owner is not particular. The sound agent and the art and docs chat choose within the GDD's element families, and the owner listens and corrects.
