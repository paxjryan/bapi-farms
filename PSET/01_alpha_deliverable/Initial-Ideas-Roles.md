# Roles/Initial Todos

Initial areas of interest (generally, we can float between teams to help each other as necessary):
- Isai: Engine (+ gameplay/art floating)
- Pax: Engine/Floating
- Bradley: Gameplay
- Aya: Tools/Art


Initial Todos:
- Engine: Get the ball rolling and sketch out a framework on a list of todos for the rest of the project
- Tools/Art: Look into sourcing art for now
- Gameplay: Possibly do some work/outline on movement/player mechanics (waiting on Engine's direction)

# Game:

Primary Concept:
This game will be a farming simulator, similar to Stardew Valley in terms of gameplay and Minecraft in terms of mechanics. 
- Players will have access to plots where they can plant a variety of produce (each having a different requirement to successfully mature), and these items could then be used to trade or collect new items.
- Potential NPCs could include harmful NPCs (critters) or helpful NPCs (sellers and vendors).
- 3 levels
  - Something like: move on to the second level after gathering 12 carrots, 3rd after capturing one creature, gathering 10 potatoes, and something else
- Last level could segue into some open-world, no set objective, you can go back to previous levels.
- Tile editor-based

- Tilemap editor: for each level, ability to choose which types of plants are available and create starting configuration of plants/fields? Tilemap bitmasking for auto-tiling? Load/save levels in editor
- Game: moveable player (WASD/arrow keys), camera that follows player, ability to hoe/plant/water/collect plants, scoring system, menu/UI. Plant types are scriptable and have their own behaviors (eg growth time)?

- Player inventory (GUI)
- Collision (walls, rocks, monsters)
- Monsters and traps!

Extras
- Day/night cycle
- Load/save game in progress
- Option for player movement using mouse in addition to keyboard
- Tilemap editor undo/redo buttons (Command pattern)
- SFX and volume controls


