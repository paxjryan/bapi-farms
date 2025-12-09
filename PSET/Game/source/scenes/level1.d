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

import scripts.block_script;
import scripts.tool_script;
import enemies.enemy;
import enemies.enemytype;

import factory;
import crops.crop;
import crops.croptype;

import tools.tool;
import tools.tooltype;

import scenes.menu;

Scene MakeLevel1Scene(SDL_Renderer* renderer) {
    Scene s = new Scene("level1"); 
        
    TileSet tileSet = TileSet(renderer, s.mCamera, "./assets/sprites/Tiles/Grass/Grass_complete.bmp", 4, 4, 16, 16, 4);
    s.mTileMap = new TileMap(tileSet, "./assets/maps/default_map.json");

    // Initialize factory
    Factory.mScene = s;
    Factory.mRenderer = renderer;

    GameObject player = Factory.CreatePlayer();
    Factory.CreateBlock(288, 288, 64, 64);
    // GameObject plantingTool2 = CreatePlantingTool("tool", 100, 100, 64, 64, renderer, s);

    // Load CropType data
    Factory.mCropTypes = CropType.LoadCropsFromJSON("./assets/crop_data.json");

    // Load EnemyType data
    Factory.mEnemyTypes = EnemyType.LoadEnemiesFromJSON("./assets/enemy_data.json");

    Factory.mToolTypes = ToolType.LoadToolsFromJSON("./assets/tool_data.json");

    // Spawn 10 random crops
    foreach(i; 0 .. 50) {
        Factory.CreateRandomCrop();
    }

    // Spawn 5 random enemies
    foreach(i; 0 .. 5) {
        Factory.CreateRandomEnemy(player);
    }
    foreach (toolType; Factory.mToolTypes) {
        Factory.CreateTool(toolType);
    }    

    // GUI elements
    UIElement menuBut = new UIButton(renderer, SDL_FRect(850, 10, 100, 50), "Menu", 36);
    menuBut.SetOnClickHandler(&GotoMenu);
    s.mUIElements ~= menuBut;

    return s;
}