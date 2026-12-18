# Sunreef

A first-person voxel prototype for the fēnix 9 Pro 51 mm. The island has 17 × 17 columns, each ten blocks tall. The bottom layer is unbreakable. Edits last until you close the app.

## Controls

- Tap the centre to step forward. Swipe up or down to walk forward or backward. The watch's Up and Down keys also move you. You need two clear blocks to pass.
- Swipe left or right to turn 90°. Tap an edge to turn 15°. Tap the bearing strip to turn one degree per pixel from the centre. Walking uses the nearest of eight directions.
- Tap **Aim** to cycle through level, down, slightly down and up. A pale outline marks the targeted face. **Mine** removes the targeted block. Select a material along the bottom and use **Build** or Enter to place it against that face.
- Tap **Dig** to remove the block underfoot. You fall until you reach solid ground. **Pillar** spends a selected block to lift you one level if there is headroom. These controls stay in place while a message temporarily covers their labels.

## Replay the passage test

Run from this checkout with the Connect IQ SDK (`fenix9pro51mm` device installed) and [monkeyjump](https://github.com/sbrown345/monkeyjump). Set `MJ` to the absolute path of the monkeyjump checkout.

```sh
bun "$MJ/src/cli.ts" build . --release
mkdir -p out/visuals
bun "$MJ/src/cli.ts" record bin/release/Sunreef.prg out/visuals/sunreef.png "$(cat verify.txt)"
```

The script digs down four blocks and removes the crystal at eye height. The player can see into the cavern but cannot pass until the lower slate block is gone. After walking through, the player turns around, places cedar against the floor, looks away and returns to verify that the passage is blocked again. The route ends by reclaiming the cedar, building a pillar up the shaft and targeting the intact path.

The replay indexes blocks as `x + 17*z + 289*y`. At x=8 and z=9 it checks the floor (161), foot space (450), window (739), roof (1028) and surface path (1317) independently.

## Meadow animals

Pip and Cloud are the two sheep in the starting meadow. Bean is the rabbit between them. Tap an animal to make it hop and show a heart. Three pats earn a flower crown for the rest of the session. Each animal follows a short surface route and checks the blocks ahead before moving.

Replay the interactions and turn away and back with `bun "$MJ/src/cli.ts" run bin/release/Sunreef.prg "$(cat animals.txt)"` after a release build.

## Turn performance

During a turn the renderer reads only the first five rings of the visible block list. The bearing stays live. Distant blocks, the targeting outline and the rest of the header return on the next frame. The world and collision data stay unchanged.

On the fēnix 9 Pro 51 mm simulator profile for firmware 7.22, the 95th percentile for the 24 moving frames of four right swipes at spawn fell from 110.55 ms to 41.86 ms. A six-ring trial reached 52.45 ms. The 50 ms budget applies to the six 15° steps per swipe. The full-detail refresh after a turn can take longer.

To reproduce, start a release build, wait two seconds and swipe right four times with 1.5 seconds between swipes. Use Monkeyjump's `--trace` option and read the first six frame durations after each `onSwipe`.
