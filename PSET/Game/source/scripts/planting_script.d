module scripts.planting_script;

import std.stdio, std.math, std.algorithm;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
import scene;
import component;
import components;
import camera;
import centeredRect;

class ToolScript : ScriptComponent {
    GameApplication* mGameApp;
    int mGridSize;

    this(GameObject owner, GameApplication* gameApp, int gridSize = 64) {
        super(owner);
        mGameApp = gameApp;
        mGridSize = gridSize;
    }

    override void Update(float deltaTime) {}

    void UseTool(float targetX, float targetY) {
    }

    void OnCollision(GameObject* other, GameApplication* app) {
    }
}

class PlantingScript : ToolScript {
    this(GameObject owner, GameApplication* gameApp, int gridSize = 64) {
        super(owner, gameApp, gridSize);
    }

    override void UseTool(float targetX, float targetY){
        // // Changes the tile
        // //====================================
        //         int[2] tile = mGameApp.mTileMap.WorldToTile(targetX, targetY);
        //         mGameApp.mTileMap.SetTile(1, 3, tile[0], tile[1]);

        // Adds a game object to the map
        //====================================
        writeln("1breakHere?");
        GameObject plant = new GameObject("plant");
        TransformComponent plantTransform = new TransformComponent(plant, cast(int) targetX, cast(int) targetY, mGridSize, mGridSize);
        plant.AddComponent!(ComponentType.TRANSFORM)(plantTransform);
        writeln("2breakHere?");

        TextureComponent tex = new TextureComponent(plant, mGameApp.mRenderer, "playerSprite");
        plant.AddComponent!(ComponentType.TEXTURE)(tex);
        writeln("3breakHere?");

        AnimationComponent anim = new AnimationComponent(plant, mGameApp.mRenderer, mGameApp.mScene.mCamera, "playerAnimData");
        plant.AddComponent!(ComponentType.ANIMATION)(anim);
        writeln("4breakHere?");

        mGameApp.mScene.AddGameObject(plant);
        writeln("5breakHere?");

    }

    override void OnCollision(GameObject* other, GameApplication* app){
        if (other.GetType() == "player"){

        }
    }
}