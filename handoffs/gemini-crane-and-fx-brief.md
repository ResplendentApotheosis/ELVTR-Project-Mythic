# Gemini brief: Paper Crane flight art and effect pictures

For the owner to paste into Gemini. Match the existing look of `assets/board/special_crane.png` (cream origami paper crane, warm brown outline, soft flat shading). Attach that picture to every request as the style reference.

## 1. Paper Crane, 3 flight poses (needed first)

Prompt:

> Using the attached paper crane as the exact style reference (cream origami paper, warm brown outline, soft flat shading, same proportions, same camera angle, same lighting), draw the SAME crane in three poses on one sheet, side by side, equal size, no background (transparent or plain white), no disc, no shadow, no text.
> Pose A: wings raised high, tips pointing up (top of the flap).
> Pose B: wings straight out level, flat (middle of the flap).
> Pose C: wings pushed down and slightly back, tips pointing down (bottom of the flap).
> The body, neck, head and tail must be identical in all three poses. Only the wings change. Keep the crane centred in each cell with the same margin. 1024 x 1024 per pose.

Files to save: `crane_fly_a.png`, `crane_fly_b.png`, `crane_fly_c.png` in `art/source/board/`. The game alternates A, B, C, B about 8 times a second. If Gemini draws the poses on one sheet, cut it into three files of equal size.

Optional: a fourth picture, `crane_fly_hit.png`: the same crane with wings flung wide open, slightly startled (used for the hop when a blast hits it).

## 2. Other pictures that would help (all optional; the game draws code versions until these exist)

All with a transparent background, one object per file, same paper-craft style, 512 x 512:

| File | Picture | Used for |
|---|---|---|
| `fx_orb_ball.png` | small glowing ball of light, soft white-gold core, faint colour halo | the ball that flies from a Jade Orb to each target |
| `fx_dust_puff.png` | soft round dust cloud, cream and tan, painted look | Crane landing thud |
| `fx_spark.png` | 4-point star sparkle, gold-white | pops, lantern glow |
| `fx_rocket_flame.png` | small paper-style flame tail pointing down | Rockets taking off |
| `fx_firecracker_burst.png` | round burst of red and gold paper confetti with a bright core | Firecracker blast |
| `fx_wing_swish.png` | thin curved white motion streak, tapered both ends | Crane flight trail |

Not needed: new Rocket, Firecracker or Orb pieces. The ones in `assets/board/` are enough. The game scales, rotates and tints them.

Log each picture in `ASSET_LOG.md` (date, tool, who prompted, who cut it out).
