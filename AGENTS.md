# Notes for agents working on Sunreef

## Voxel engine

Minecraft is the reference for how the world works. The core requirement is a single editable 3D grid of voxels. Build and prove that engine before adding animals, enemies, crafting or other features.

- Each block has an independent position and material. The surface, soil, caves, tunnels and player-built structures occupy the same world. A floor, air gap and roof can share the same horizontal coordinates.
- Use the same block data for rendering, aiming, mining, placement and collision. Mine one targeted block at a time and place a block against a chosen face. The player must be able to dig down, turn and tunnel sideways under intact ground without switching modes.
- Optimize the view while preserving the world. Cached faces, sprites and distance-based detail are fine if edits update them. A painted floor, a depth counter per column or a separate corridor game cannot substitute for editable terrain.
- Verify with a recorded first-person run. Dig a shaft, carve a window, show that the remaining block stops movement, clear enough space to walk through, then place a block to close the passage. Turn away and back, check collision again and show that the roof and surface above the tunnel stayed intact. Report any missing behavior before calling the engine complete.
