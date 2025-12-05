module components.scripts.planting_script;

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

    this(GameObject owner, int gridSize = 64) {
        super(owner);
        mGridSize = gridSize;
    }

    override void Update(GameApplication* gameApp) {
        if (mGameApp is null) {
            mGameApp = gameApp;
        }
    }

    void UseTool(float targetX, float targetY) {
    }

    void OnCollision(GameObject* other, GameApplication* app) {
    }
}

class PlantingScript : ToolScript {
    this(GameObject owner, int gridSize = 64) {
        super(owner, gridSize);
    }

    override void UseTool(float targetX, float targetY){
        // // Changes the tile
        // //====================================
        //         int[2] tile = mGameApp.mTileMap.WorldToTile(targetX, targetY);
        //         mGameApp.mTileMap.SetTile(1, 3, tile[0], tile[1]);

        // Adds a game object to the map
        //====================================
        GameObject plant = new GameObject("plant");
        TransformComponent plantTransform = new TransformComponent(plant, cast(int) targetX, cast(int) targetY, mGridSize, mGridSize);
        plant.AddComponent!(ComponentType.TRANSFORM)(plantTransform);

        TextureComponent tex = new TextureComponent(plant, mGameApp.mRenderer, "playerSprite");
        plant.AddComponent!(ComponentType.TEXTURE)(tex);

        AnimationComponent anim = new AnimationComponent(plant, mGameApp.mRenderer, mGameApp.mScene.mCamera, "playerAnimData");
        plant.AddComponent!(ComponentType.ANIMATION)(anim);

        mGameApp.mScene.AddGameObject(plant);
    }

    override void OnCollision(GameObject* other, GameApplication* app){
        if (other.GetType() == "player"){

        }
    }
}