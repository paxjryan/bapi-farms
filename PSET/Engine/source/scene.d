/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module scene;

import scenetree;
import gamestate, gameobject, engine_config;
import camera;
import tilemap;
import ui_element;

import std.stdio, std.json;

/// Scene class for the current scene.
class Scene {
    this(string name) {
        mName = name;

        mSceneTree = new SceneTree("root");
        mGameState = new GameState();
        mCamera = new Camera(SCREEN_WIDTH, SCREEN_HEIGHT);
    }

    /// Syntactic sugar for mSceneTree.AddGameObject(goId, parentId = 0)
    void AddGameObject(GameObject go, size_t parentId = 0) {
        mSceneTree.AddGameObject(go, parentId);
    }
    
    /// Syntactic sugar for mSceneTree.RemoveGameObject(goId)
    void RemoveGameObject(size_t goId) {
        mSceneTree.RemoveGameObject(goId);
    }

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["name"] = mName;
        j["camera"] = mCamera.Serialize;
        j["gameState"] = mGameState.Serialize;
        j["sceneTree"] = mSceneTree.Serialize;
        j["tileMap"] = mTileMap.Serialize;
        return j;
    }

    /// The scene's name (e.g. "level1", "tutorial", "menu", etc.)
    string mName;

    /// The scene tree for this scene, containing all of the game objects.
    SceneTree* mSceneTree;
    /// The game state for the currently active scene.
    GameState* mGameState;
    /// The camera for the currently active scene.
    Camera* mCamera;
    /// The tilemap for the currently active scene (if any).
    TileMap mTileMap;
    /// The UI elements to be displayed for the currently active scene.
    UIElement*[] mUIElements;
}