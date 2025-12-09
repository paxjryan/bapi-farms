module scripts.tool_script;

import std.stdio, std.math, std.algorithm;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
import scene;
import component;
import components;
import camera;
import centeredRect;
import tilemap;

import factory;

import crops.croptype;
import crops.crop;

import enemies.enemytype;
import enemies.enemy;

abstract class ToolScript : ScriptComponent {
    /// Tilemap which this tool can be used on
    TileMap* mTileMap;

    this(GameObject owner, TileMap* t) {
        super(owner);
        mTileMap = t;
    }

    override void Update(float deltaTime) { }
    
    void UseTool() { }

    void OnCollision(GameObject* other) {}
}

class HoeScript : ToolScript {
    this(GameObject owner, TileMap* t) {
        super(owner, t);
    }

    override void UseTool(){
        // // Changes the tile
        // //====================================
        //         int[2] tile = mGameApp.mTileMap.WorldToTile(targetX, targetY);
        //         mGameApp.mTileMap.SetTile(1, 3, tile[0], tile[1]);

        // Adds a game object to the map
        //====================================

        TransformComponent trans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        int[] snapCoords = mTileMap.WorldToTile(trans.mRectangle.x, trans.mRectangle.y);
        
        GameObject obj =  mTileMap.GetEntityAt(snapCoords[0], snapCoords[1]);
        if (obj is null) return;
        auto crop = cast(Crop) obj;
        if (crop is null) return;
        crop.Harvest();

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


        // Note: Commented out because factory method changed. Must also pass the renderer and the crop type.
        // Factory.CreateCropAt(snapCoords[0], snapCoords[1]);
    }


    override void OnCollision(GameObject* other){
        if (other.GetType() == "player"){

        }
    }
}
class WateringCanScript : ToolScript {
    this(GameObject owner, TileMap* t) {
        super(owner, t);
    }

    override void UseTool(){
        // // Changes the tile
        // //====================================
        //         int[2] tile = mGameApp.mTileMap.WorldToTile(targetX, targetY);
        //         mGameApp.mTileMap.SetTile(1, 3, tile[0], tile[1]);

        // Adds a game object to the map
        //====================================

        TransformComponent trans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        int[] snapCoords = mTileMap.WorldToTile(trans.mRectangle.x, trans.mRectangle.y);
        
        // create a random crop in the square being watered
        GameObject obj =  mTileMap.GetEntityAt(snapCoords[0], snapCoords[1]);
        if (obj is null) return;
        auto crop = cast(Crop) obj;
        if (crop is null) return;
        crop.SetTemporaryGrowthMultiplier(5);

    }


    override void OnCollision(GameObject* other){
        if (other.GetType() == "player"){

        }
    }
}
class AxeScript : ToolScript {
    Enemy mEnemy;

    this(GameObject owner, TileMap* t) {
        super(owner, t);
    }

    override void UseTool() {
        if (mEnemy is null) return;
        CheckToolContinuedCollision();
        if (mEnemy is null) return;
        mEnemy.TakeDamage(100);
    }
    override void Update(){
        CheckToolContinuedCollision();
    }

    override void OnCollision(GameObject* other) {
        if (other is null) return;

        auto enemyPtr = cast(Enemy*) other;
        if (enemyPtr !is null &&
            enemyPtr.GetType() == "enemy" &&
            (enemyPtr.GetEnemyType().GetMobType() == MobType.Hostile ||
             enemyPtr.GetEnemyType().GetMobType() == MobType.Bothersome)) {

            mEnemy = *enemyPtr;
            return;
        }
    }

    void CheckToolContinuedCollision() {
        auto axeComp = cast(CollisionComponent) mOwner.GetComponent(ComponentType.COLLISION);
        if (mEnemy is null) return;
        auto enemyComp = cast(CollisionComponent) mEnemy.GetComponent(ComponentType.COLLISION);

        if (axeComp !is null && enemyComp !is null) {
            SDL_FRect axeBox = axeComp.GetHitbox();
            SDL_FRect enemyBox = enemyComp.GetHitbox();

            if (!SDL_HasRectIntersectionFloat(&axeBox, &enemyBox)) {
                mEnemy = null;
            }
        } else {
            mEnemy = null;
        }
    }
}

class PlantingScript : ToolScript {
    this(GameObject owner, TileMap* t) {
        super(owner, t);
    }

    override void UseTool(){
        // // Changes the tile
        // //====================================
        //         int[2] tile = mGameApp.mTileMap.WorldToTile(targetX, targetY);
        //         mGameApp.mTileMap.SetTile(1, 3, tile[0], tile[1]);

        // Adds a game object to the map
        //====================================

        TransformComponent trans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        int[] snapCoords = mTileMap.WorldToTile(trans.mRectangle.x, trans.mRectangle.y);
        
        foreach (cropType; Factory.mCropTypes) {
            if (cropType.GetName() == mOwner.GetType()) {
                Factory.CreateCrop(cropType, snapCoords[0], snapCoords[1]);
                break;
            }
        }
    }


    override void OnCollision(GameObject* other){
        if (other.GetType() == "player"){

        }
    
    }
}