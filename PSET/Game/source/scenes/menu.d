/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.menu;

import bindbc.sdl;
import std.json;

import gameapplication;
import scene;
import factory;
import scenes.menu_config;
import scenes.menu_handlers;

/// Create and configure the menu scene
Scene MakeMenuScene(SDL_Renderer* renderer, GameApplication* gameApp) {
    Scene s = new Scene("menu", gameApp);
    Factory.mScene = s;
    
    JSONValue config = loadMenuConfig();
    
    // Create background
    s.mUIElements ~= createMenuBackground(renderer, config);
    
    // Create title banner (behind title)
    if (config["titleBanner"].type == JSONType.object) {
        s.mUIElements ~= createMenuTitle(renderer, config["titleBanner"]);
    }
    
    // Create title
    if (config["title"].type == JSONType.object) {
        s.mUIElements ~= createMenuTitle(renderer, config["title"]);
    }
    
    // Create buttons
    auto buttonTemplate = config["button"];
    auto buttons = config["buttons"].array;
    auto layout = calculateButtonLayout(buttonTemplate);
    auto handlers = getMenuHandlers();
    
    foreach(btnConfig; buttons) {
        string handlerName = btnConfig["handler"].str;
        s.mUIElements ~= createMenuButton(renderer, btnConfig, buttonTemplate, layout, handlers[handlerName]);
    }
    
    return s;
}

/// Handler to return to menu from other scenes
void GotoMenu(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    Scene menu = MakeMenuScene(gameApp.mRenderer, gameApp);
    gameApp.SetActiveScene(menu);
    // Re-enable the cursor when returning to menu
    SDL_ShowCursor();
}