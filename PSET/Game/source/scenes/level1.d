/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.level1;

import bindbc.sdl;
import std.random, std.stdio;

import gameapplication;
import scene;
import tilemap;
import gameobject;
import engine_config;
import ui_element;
import resourcemanager;
import goal_indicator;

import scripts.player_script;
import scripts.block_script;
import scripts.tool_script;
import scripts.objective_script;
import scripts.goals_ui;
import enemies.enemy;
import enemies.enemytype;

import factory;
import crops.crop;
import crops.croptype;

import tools.tool;
import tools.tooltype;

import scenes.menu;

Scene MakeLevel1Scene(SDL_Renderer* renderer, GameApplication* gameApp) {
    Scene s = new Scene("level1", gameApp); 
        
    // Load all tilesets
    TileSet grassTileSet = TileSet(renderer, s.mCamera, "./assets/sprites/tiles_final/Grass.bmp", 4, 4, 16, 16);
    TileSet dirtTileSet = TileSet(renderer, s.mCamera, "./assets/sprites/tiles_final/dirt.bmp", 4, 4, 16, 16);
    TileSet cobblestoneTileSet = TileSet(renderer, s.mCamera, "./assets/sprites/tiles_final/cobblestone.bmp", 4, 4, 16, 16);
    TileSet waterTileSet = TileSet(renderer, s.mCamera, "./assets/sprites/tiles_final/water.bmp", 4, 4, 16, 16);
    
    s.mTileMap = new TileMap(grassTileSet, dirtTileSet, cobblestoneTileSet, waterTileSet, "./assets/maps/default_map.json");

    // Initialize factory
    Factory.mScene = s;
    Factory.mRenderer = renderer;

    // Load types data for this level into factory
    Factory.mCropTypes = CropType.LoadCropsFromJSON("./assets/crop_data.json");
    Factory.mEnemyTypes = EnemyType.LoadEnemiesFromJSON("./assets/enemy_data.json");
    Factory.mToolTypes = ToolType.LoadToolsFromJSON("./assets/tool_data.json");

    // Add background trees
    foreach(i; 0 .. 25) {
        Factory.CreateBackgroundTree(   cast(int)(WORLD_WIDTH/2 - 2*i*(WORLD_WIDTH/50)) + cast(int)uniform(-32,32),        TILE_HEIGHT*MAP_HEIGHT/2 + cast(int)uniform(120, 140)); // back line 1
        Factory.CreateBackgroundTree(   cast(int)(WORLD_WIDTH/2 - 2*i*(WORLD_WIDTH/50)) + cast(int)uniform(-32,32),        TILE_HEIGHT*MAP_HEIGHT/2 + cast(int)uniform(80, 110)); // back line 2
    }
    foreach(i; 0.. 50) {
        Factory.CreateBackgroundTree( -(TILE_WIDTH*MAP_WIDTH/2 + cast(int)uniform(20, 100)),     cast(int)(WORLD_HEIGHT/2 - i*(WORLD_HEIGHT/50))); // left
        Factory.CreateBackgroundTree(   TILE_WIDTH*MAP_WIDTH/2 + cast(int)uniform(20, 100),      cast(int)(WORLD_HEIGHT/2 - i*(WORLD_HEIGHT/50))); // right
    }

    // ---- GUI elements ----
    UIElement healthLabel = new UIElement(renderer, SDL_Color(0, 0, 0, 100), SDL_FRect(25, 25, 100, 30));
    healthLabel.SetUIElementText("health ", SDL_Color(255, 255, 255, 255), ResourceManager.LoadFontResource("scoreFont", 36), SDL_FRect(30, 25, 90, 30));
    s.mUIElements ~= healthLabel;

    UIElement playerMaxHealth = new UIElement(renderer, SDL_Color(255, 0, 0, 150), SDL_FRect(125, 25, 200, 30));
    s.mUIElements ~= playerMaxHealth;

    UIElement playerHealth = new UIElement(renderer, SDL_Color(0, 255, 0, 220), SDL_FRect(125, 25, 200, 30));
    s.mUIElements ~= playerHealth;

    UIElement levelLabel = new UIElement(renderer, SDL_Color(0,0,0,0), SDL_FRect(SCREEN_WIDTH - 250, 20, 240, 40));
    levelLabel.SetUIElementText("Level: 1", SDL_Color(255,255,255,255), ResourceManager.LoadFontResource("scoreFont", 36), SDL_FRect(SCREEN_WIDTH - 250, 20, 240, 40));
    s.mUIElements ~= levelLabel;
    
    // Goals UI
    UIElement[] goalLines;

    float startY = 70;
    float height = 26;

    foreach (i; 0 .. 10) {
        auto el = new UIElement(
            renderer,
            SDL_Color(0,0,0,0),
            SDL_FRect(20, startY + i * height, 420, height)
        );

        el.SetUIElementText(
            "",
            SDL_Color(255,255,255,255),
            ResourceManager.LoadFontResource("scoreFont", 24),
            SDL_FRect(20, startY + i * height, 420, height)
        );

        s.mUIElements ~= el;
        goalLines ~= el;
    }

    // ---- Players, enemies, and tools ----
    GameObject player = Factory.CreatePlayer(playerHealth, 200, goalLines);

    FillRequiredObjects(s);

    // Add goal indicators after player so we can add them to player script
    GoalIndicator tomatoGoalIndicator = new GoalIndicator(renderer, s, SDL_FRect(25, 75, 48, 48), "tomato", SDL_FRect(96, 32, 16, 16), 5);
    GoalIndicator carrotGoalIndicator = new GoalIndicator(renderer, s, SDL_FRect(200, 75, 48, 48), "carrot", SDL_FRect(96, 64, 16, 16), 4);
    PlayerScript playerScr = player.GetScript!PlayerScript();
    playerScr.mGoalIndicators ~= tomatoGoalIndicator;
    playerScr.mGoalIndicators ~= carrotGoalIndicator;

    // Spawn 5 random enemies
    foreach(i; 0 .. 5) {
        Factory.CreateRandomEnemy(player);
    }

    // Hide the mouse cursor
    SDL_HideCursor();
       
    return s;
}

void FillRequiredObjects(Scene s){
    int toolIndex = 0;
    int plantIndex = 0;

    for (int x = 0; x < s.mTileMap.mMapWidth; x++) {
        for (int y = 0; y < s.mTileMap.mMapHeight; y++) {
            TileType type = s.mTileMap.mMap[x][y].tileType;
            int worldX = (x - MAP_WIDTH/2) * s.mTileMap.mTileSize;
            int worldY = -(y - MAP_HEIGHT/2) * s.mTileMap.mTileSize;

            if (type == TileType.water) {
                auto block = Factory.CreateInvisBlock("invis", worldX, worldY, s.mTileMap.mTileSize, s.mTileMap.mTileSize);
                s.mTileMap.SetEntityAt(x, y, block);
            } else if ((type == TileType.dirt || type == TileType.grass) && (y > s.mTileMap.mMapHeight/4 && x > s.mTileMap.mMapWidth/4)) {
                if (toolIndex < Factory.mToolTypes.length) {
                    auto tool = Factory.CreateTool(Factory.mToolTypes[toolIndex], worldX, worldY);
                    toolIndex++;
                } else if (plantIndex < Factory.mCropTypes.length) {
                    auto crop = Factory.CreatePlanteable(Factory.mCropTypes[plantIndex], worldX, worldY);
                    plantIndex++;
                }
            }
        }
    }
}