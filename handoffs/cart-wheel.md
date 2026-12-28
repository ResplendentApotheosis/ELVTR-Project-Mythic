# Cart wheel for the roll-away

From the art chat, for `animation-juice` and the builder. This answers the request for a separate wheel picture.

## Why

The cart is drawn from above. Its old wheels were thin edge-on slivers baked into the picture, so they could not visibly turn. Now the wheel is its own picture, drawn face-on, and the game rotates it.

## New files (the old cart pictures are unchanged)

| File | Size | What |
|---|---|---|
| `assets/board/cart_wheel.png` | 384 x 384 | One wooden cartwheel seen straight on: 8 evenly spaced spokes, iron rim, riveted hub. Centred in the picture, transparent background. |
| `assets/board/obstacle_cart_body_open.png` | 640 x 640 | The open cart with the wheel slivers removed. Same canvas as `obstacle_cart_open.png`, so nothing else moves. |
| `assets/board/obstacle_cart_body_tied.png` | 640 x 640 | The same for the tied cart. |

Switch both carts to the body pictures. Keep the old pictures in the repo until the switch is tested, then they can be deleted by the owner.

## Where the wheels go

All numbers are on the 640 x 640 cart picture. Scale them by the same factor as the cart.

- Left wheel centre: x = 63, y = 316.
- Right wheel centre: x = 577, y = 316.
- Draw both wheels **behind** the cart body, so only the outer half shows. About 43 px of each wheel then sticks out of the body, the same as the old slivers.
- Wheel height: 192 px (the 384 picture scaled by 0.5).
- Wheel width: 86 px. That is a horizontal squash of about 0.45, which makes the wheel look side-on.

## How to turn it (important)

The squash must be applied **after** the rotation. In Godot, put the wheel sprite in a parent node that has the squash (scale x about 0.45, y 1), and rotate only the child sprite. If you rotate a node that is already squashed, the wheel will skew and look wrong.

- Rotation speed: match the roll speed, so the rim moves at the same speed as the cart. Turn the right wheel and the left wheel the same way, in the direction of travel.
- The wheels only turn during the roll-away. At rest they stand still.

A test picture with a placeholder wheel and the real wheel is in the art chat; both showed the spokes clearly turning at 0, 11, 22 and 33 degrees.

## Dust

No new art is needed. `assets/fx/fx_dust_puff.png` already exists and can be used at the base of each wheel during the roll-off.

## Related

The suggested motion (settle with a small bounce, tip back a little, then roll out sideways and fade past the board edge) is in `handoffs/playtest-2026-12-27.md`, section 3.
