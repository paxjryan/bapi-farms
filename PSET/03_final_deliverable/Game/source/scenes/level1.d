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
    
    s.mTileMap = new TileMap(grassTileSet, dirtTileSet, cobblestoneTileSet, waterTileSet, "./assets/maps/level1.json");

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
    int blockWidth = cast(int)(TILE_WIDTH * 2);
    int gap = cast(int)(TILE_WIDTH / 4);
    int step = blockWidth + gap; // distance to next block
    int numBlocks = cast(int)(WORLD_WIDTH / step);

    for (int i = 0; i < numBlocks; i++) {
        int x = -cast(int)(WORLD_WIDTH / 2) + blockWidth / 2 + i * step;
        int y = cast(int)(WORLD_HEIGHT * 7 / 16);
        int w = blockWidth;
        int h = cast(int)TILE_WIDTH;

        Factory.CreateInvisBlock("invis", x, y, w, h);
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
    CreateBorderInvisBlocks();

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

    int mapW = s.mTileMap.mMapWidth;
    int mapH = s.mTileMap.mMapHeight;
    int tileSize = s.mTileMap.mTileSize;

    for (int x = 0; x < mapW; x++)
    {
        for (int y = 0; y < mapH; y++)
        {
            Tile tile = s.mTileMap.mMap[x][y];
            TileType type = tile.tileType;

            int worldX = (x - mapW / 2) * tileSize+32;
            int worldY = -(y - mapH / 2) * tileSize-32;

            if (type == TileType.water)
            {
                auto block = Factory.CreateInvisBlock("invis", worldX, worldY, tileSize, tileSize);
                s.mTileMap.SetEntityAt(x, y, block);
                continue;
            }

            if (type != TileType.dirt && type != TileType.grass)
                continue;

            if (x <= mapW / 4 || y <= mapH / 4)
                continue;

            if (toolIndex < Factory.mToolTypes.length)
            {
                auto toolType = Factory.mToolTypes[toolIndex];
                Factory.CreateTool(toolType, worldX, worldY);
                toolIndex++;
                continue;
            }

            if (plantIndex < Factory.mCropTypes.length)
            {
                auto cropType = Factory.mCropTypes[plantIndex];
                Factory.CreatePlanteable(cropType, worldX, worldY);
                plantIndex++;
                continue;
            }
        }
    }
}

void CreateBorderInvisBlocks() {
    int blockWidth = cast(int)(TILE_WIDTH * 2);
    int blockHeight = cast(int)TILE_WIDTH;
    int gap = cast(int)(TILE_WIDTH / 4);

    int stepX = blockWidth + gap;
    int numBlocksX = cast(int)(WORLD_WIDTH / stepX);

    for (int i = 0; i < numBlocksX; i++) {
        int x = -cast(int)(WORLD_WIDTH / 2) + blockWidth / 2 + i * stepX;
        Factory.CreateInvisBlock("invis", x, cast(int)(WORLD_HEIGHT * 7 / 16), blockWidth, blockHeight);
        Factory.CreateInvisBlock("invis", x, cast(int)(WORLD_HEIGHT * 9 / 16), blockWidth, blockHeight*2);
        Factory.CreateInvisBlock("invis", x, cast(int)(-WORLD_HEIGHT * 7 / 16), blockWidth, blockHeight*2);
    }

    int verticalHeight = blockHeight * 2;
    int stepY = verticalHeight + gap;
    int numBlocksY = cast(int)((WORLD_HEIGHT - verticalHeight) / stepY) + 1;

    int leftX = -cast(int)(WORLD_WIDTH / 2) + blockWidth / 2;
    for (int i = 0; i < numBlocksY; i++) {
        int y = -cast(int)(WORLD_HEIGHT / 2) + verticalHeight / 2 + i * stepY;
        Factory.CreateInvisBlock("invis", leftX, y, blockWidth, verticalHeight);
    }

    int rightX = cast(int)(WORLD_WIDTH / 2) - blockWidth / 2;
    for (int i = 0; i < numBlocksY; i++) {
        int y = -cast(int)(WORLD_HEIGHT / 2) + verticalHeight / 2 + i * stepY;
        Factory.CreateInvisBlock("invis", rightX, y, blockWidth, verticalHeight*2);
    }
}
