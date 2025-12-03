/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module engine_config;

/// Print debug messages
const DEBUG = true;
/// Render visible rectangles for hitboxes, object transform components and x and y axes in world space
const HITBOXES_VISIBLE = DEBUG && true;

/// Width of the window in which to display the game
shared static int SCREEN_WIDTH = 1280;
/// Height of the window in which to display the game
shared static int SCREEN_HEIGHT = 960;

/// Width of the game world
shared const float WORLD_WIDTH = 1920;
/// Height of the game world
shared const float WORLD_HEIGHT = 1920; 