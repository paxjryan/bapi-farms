module scripts.planting_script;

import std.stdio, std.math, std.algorithm;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
import scene;
import component;
import components;
import camera;
import centeredRect;

import factory;

abstract class ToolScript : ScriptComponent {
    this(GameObject owner) {
        super(owner);
    }

    override void Update(float deltaTime) {}
    
    void UseTool() {
    }

    void OnCollision(GameObject* other, GameApplication* app) {}
}

class PlantingScript : ToolScript {
    this(GameObject owner) {
        super(owner);
    }

    override void UseTool(){
        // // Changes the tile
        // //====================================
        //         int[2] tile = mGameApp.mTileMap.WorldToTile(targetX, targetY);
        //         mGameApp.mTileMap.SetTile(1, 3, tile[0], tile[1]);

        // Adds a game object to the map
        //====================================

        // TransformComponent mTrans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        // float snapX = (floor(mTrans.mRectangle.x / mGridSize) * mGridSize) + mGridSize/2;
        // float snapY = (floor(mTrans.mRectangle.y / mGridSize) * mGridSize) + mGridSize/2;

        
        // GameObject plant = new GameObject("plant");
        // TransformComponent plantTransform = new TransformComponent(plant, cast(int) snapX, cast(int) snapY, mGridSize, mGridSize);
        // plant.AddComponent!(ComponentType.TRANSFORM)(plantTransform);

        // TextureComponent tex = new TextureComponent(plant, mGameApp.mRenderer, "playerSprite");
        // plant.AddComponent!(ComponentType.TEXTURE)(tex);

        // AnimationComponent anim = new AnimationComponent(plant, mGameApp.mRenderer, mGameApp.mScene.mCamera, "playerAnimData");
        // plant.AddComponent!(ComponentType.ANIMATION)(anim);

        // mGameApp.mScene.AddGameObject(plant);

        Factory.CreateCrop(2, 2);
    }


    override void OnCollision(GameObject* other, GameApplication* app){
        if (other.GetType() == "player"){

        }
    }
}