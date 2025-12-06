/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.level1;

import bindbc.sdl;
import std.random, std.stdio;

import scene;
import tilemap;
import gameobject;
import engine_config;
import ui_element;
import resourcemanager;

import scripts.block_script;
import scripts.planting_script;
import enemies.enemy;
import enemies.enemytype;

import factory;
import crops.crop;
import crops.croptype;

Scene MakeLevel1Scene(SDL_Renderer* renderer) {
    Scene s = new Scene("level1"); 
        
    TileSet tileSet = TileSet(renderer, s.mCamera, "./assets/sprites/tiles.bmp", 4, 4, 16, 16, 4);
    s.mTileMap = TileMap(tileSet);

    // Initialize factory
    Factory.mScene = s;

    Factory.CreatePlayer(renderer);
    Factory.CreateBlock(renderer, 288, 288, 64, 64);
    Factory.CreatePlantingTool(renderer, "tool", -100, -100, 32, 32);
    // GameObject plantingTool2 = CreatePlantingTool("tool", 100, 100, 64, 64, renderer, s);

    // --- Load CropType data ---
    CropType[] cropTypes = CropType.LoadCropsFromJSON("./assets/crop_data.json");

    // --- Load EnemyType data ---
    EnemyType[] enemyTypes = EnemyType.LoadEnemiesFromJSON("./assets/enemy_data.json");

    // Spawn 10 random crops
    foreach(i; 0 .. 10) {
        int row = uniform(0, s.mTileMap.mMapHeight);
        int col = uniform(0, s.mTileMap.mMapWidth);

        auto cropType = cropTypes[uniform(0, cropTypes.length)];
        auto crop = new Crop(cropType, row, col);
        // Optionally, add an animation component to the crop
        s.AddGameObject(crop);
    }

    // Spawn 5 random enemies
    foreach(i; 0 .. 5) {
        int x = uniform(0, SCREEN_WIDTH);
        int y = uniform(0, SCREEN_HEIGHT);
        writeln("Spawning enemy at (", x, ", ", y, ")");

        auto enemyType = enemyTypes[uniform(0, enemyTypes.length)];
        auto enemy = new Enemy(enemyType, x, y); // uses Enemy constructor

        // auto scr_enemy = new EnemyScript(enemy, enemy.GetType().GetMobType(), this);  
        // enemy.AddComponent!(ComponentType.SCRIPT)(scr_enemy);
        // Optionally, add an animation component to the enemy

        s.AddGameObject(enemy); 
    }

    // add some GUI elements for testing
    uint screenX = 100;
    uint screenY = 10;
    UIElement* uie = new UIElement(
        renderer, 
        SDL_Color(0, 0, 0, 100), 
        SDL_FRect(screenX, screenY, 120, 120)
    );
    uie.SetUIElementTexture("uiTestSprite", SDL_FRect(13, 12, 22, 22));
    uie.SetUIElementText("hello!", SDL_Color(0, 0, 0, 255), ResourceManager.LoadFontResource("scoreFont", 72), SDL_FRect(screenX+10, screenY+20, 120, 72));
    s.mUIElements ~= uie;

    return s;
}