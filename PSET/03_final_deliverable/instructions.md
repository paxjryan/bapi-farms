# BAPI Farms

Welcome to our farming simulator! Grow plants, defeat hostile enemies, and collect harvested crops to progress on to the next level. Plus, use the tile editor to generate, save, and load your own maps.

### Notes on building the project
Non-Mac: Run 'dub' in the Game directory.

Mac: Run ./setup_mac_venv.sh and then run 'dub' in the Game directory.

Unfortunately there is still a windowing bug on WSL specifically where opening the tile editor then causes the mouse to become invisible when returning to the game - it should work OK on Windows, Mac, or Linux, though.

### How to play

- [WASD] To move
- [E] To pick up/set down tools and crops
- [Left Click] To use the tool you're holding
    - Seed packets: plant a new crop
    - Watering can: help a crop grow faster!
    - Hoe: harvest a crop (use [E] to pick up the yield)
    - Axe: attack enemies