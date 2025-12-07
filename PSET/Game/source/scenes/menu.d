/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.menu;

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
import scripts.planting_script;
import enemies.enemy;
import enemies.enemytype;

import factory;
import scenes.level1;
import crops.crop;
import crops.croptype;

Scene MakeMenuScene(SDL_Renderer* renderer) {
    Scene s = new Scene("menu"); 

    // Initialize factory
    Factory.mScene = s;

    // add some GUI elements for testing
    UIElement startGameBut = new UIButton(renderer, SDL_FRect(300, 100, 300, 100), "Start Game");
    startGameBut.SetOnClickHandler(&GotoLevel1);
    s.mUIElements ~= startGameBut;
    
    UIElement levelEditBut = new UIButton(renderer, SDL_FRect(300, 300, 300, 100), "Level Editor");
    levelEditBut.SetOnClickHandler(&GotoLevelEditor);
    s.mUIElements ~= levelEditBut;
    
    UIElement quitGameBut = new UIButton(renderer, SDL_FRect(300, 500, 300, 100), "Quit Game");
    quitGameBut.SetOnClickHandler(&QuitGame);
    s.mUIElements ~= quitGameBut;

    return s;
}

void GotoLevel1(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
	Scene firstScene = MakeLevel1Scene(gameApp.mRenderer);
	gameApp.SetActiveScene(firstScene);
}

void GotoLevelEditor(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    // ... OPEN LEVEL EDITOR
}

void QuitGame(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
	gameApp.mGameIsRunning = false;
}