# Sunreef

> **Tech demo.** **Purpose:** Prove that a block world you can dig, build and walk through in first person can run on the watch. **Goal:** Dig from the meadow down to the cavern, change any block above the bottom layer, and have the walls, the view and the animals all follow.

Made for the fēnix 9 Pro 51 mm. The island has 17 × 17 columns, each ten blocks tall. The bottom layer is unbreakable. The watch saves what you dig and build, so you carry on from the same spot next time. **New island** on the title starts again.

## From the meadow to the cavern

<p align="center">
  <a href="media/sunreef.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="media/friends.png">
    <img src="media/meadow.png" width="32%" alt="Pip earns a flower crown after three pats.">
  </picture></a>
  <a href="media/sunreef.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="media/cave.png">
    <img src="media/tunnel.png" width="32%" alt="The player digs down four blocks and mines a passage into the cavern.">
  </picture></a>
  <a href="media/sunreef.mp4"><picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="media/block.png">
    <img src="media/cedar.png" width="32%" alt="A cedar block closes the way back through the tunnel.">
  </picture></a>
</p>

**[Watch the round trip (MP4, 64 seconds, with sound)](media/sunreef.mp4)** · Recorded in [monkeyjump](https://github.com/sbrown345/monkeyjump).

Give Pip, Cloud and Bean their flower crowns, then dig down four blocks. At 0:25 you can see through the opening but the lower block still stops you. Mine it, walk through and turn around. At 0:40 a single cedar block closes the passage again.

**The controls are still experimental.** I’m trying to make it easier to aim and build without covering the block I want to hit.

## Controls

- Tap the centre to step forward. Swipe up or down to walk forward or backward. The watch's Up and Down keys also move you. You need two clear blocks to pass.
- Drag horizontally to look around. Two pixels turn one degree, so a 180-pixel drag turns 90°. Lift your finger to keep that heading. Tap an edge to turn 15°. Tap the compass line to turn one degree per pixel from the centre. Walking uses the nearest of eight directions.
- Tap **Aim** to cycle through level, down, slightly down and up. A pale outline marks the targeted face. **Mine** removes the targeted block. Select a material along the bottom and use **Build** or Enter to place it against that face.
- Tap **Dig** to remove the block underfoot. You fall until you reach solid ground. **Climb** spends a selected block to lift you one level if there is headroom. The line under them shows your heading and how many blocks you are above or below the meadow.
- Back saves and returns to the title, where **Help** explains the buttons and **Sound** turns the sounds on or off. Until you choose, sound follows the watch's tones setting.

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

Pip and Cloud are the two sheep in the starting meadow. Bean is the rabbit between them. Tap an animal to make it hop and show a heart. Three pats earn a flower crown that they keep. Each animal follows a short surface route and checks the blocks ahead before moving.

Replay the interactions and turn away and back with `bun "$MJ/src/cli.ts" run bin/release/Sunreef.prg "$(cat animals.txt)"` after a release build.

## See how it works

Run `bun "$MJ/src/cli.ts" web . out/sunreef.html --build --debug`, open the page and press **DevTools**. **Island** lifts the meadow off the cavern and says what each animal is doing. **Reach** cuts the ground open along your view, and says what every button would do now and why a step is blocked. **Picture** shows which blocks the watch finds, paints and keeps.

## Turn performance

While you turn, dig down or climb, the renderer reads only the first five rings of the visible block list. Distant blocks and the targeting outline return on the next still frame. That frame is then copied into a buffer in slices between frames, so the animals can move without redrawing the island. The world and collision data stay unchanged.

Replay `look.txt` to check precise turns, crossing north, horizontal swipes and forward and backward walking. The earlier 20 FPS benchmark used fixed 15° steps. Drag speed and event delivery now determine how many frames a turn takes.

Longest frames on a release build, predicted by monkeyjump for the fēnix 9 Pro 51 mm with firmware 8.26:

| | Before | Now |
| --- | ---: | ---: |
| Digging down from the meadow | 227 ms | 67 ms, then 109 ms to bring back the distance |
| Finishing a turn | 175 ms | 106 ms |
| Standing one block down with the animals in view | 107 ms | 22 ms |

Mining a block in the cavern can still take about 210 ms, and the first frame of a step about 200 ms. Physical watch performance remains unverified.

## Sounds

`python3 tools/sound.py` makes every sound in `resources/audio`.
