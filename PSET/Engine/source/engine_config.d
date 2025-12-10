/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module engine_config;

/// Print debug messages
const DEBUG = false;
/// Render visible rectangles for hitboxes, object transform components and x and y axes in world space
const HITBOXES_VISIBLE = DEBUG && false;

/// Width of the window in which to display the game
shared static int SCREEN_WIDTH = 1280;
/// Height of the window in which to display the game
shared static int SCREEN_HEIGHT = 960;

/// Width of the game world
shared const float WORLD_WIDTH = 1500;
/// Height of the game world
shared const float WORLD_HEIGHT = 1600; 

/// Width of the main tilemap, in number of tiles
shared const int MAP_WIDTH = 20;
/// Height of the main tilemap, in number of tiles
shared const int MAP_HEIGHT = 20;
/// Width of a tile displayed on screen in the TileMap
shared const int TILE_WIDTH = 64;
/// Height of a tile displayed on screen in the TileMap
shared const int TILE_HEIGHT = 64;