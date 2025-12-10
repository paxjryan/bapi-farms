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

import scripts.enemy_script;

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
        TransformComponent trans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        int[] snapCoords = mTileMap.WorldToTile(trans.mRectangle.x, trans.mRectangle.y);
        
        GameObject obj =  mTileMap.GetEntityAt(snapCoords[0], snapCoords[1]);
        if (obj is null) return;
        auto crop = cast(Crop) obj;
        if (crop is null) return;
        crop.Harvest();
    }

    override void OnCollision(GameObject* other){
    }
}
class WateringCanScript : ToolScript {
    this(GameObject owner, TileMap* t) {
        super(owner, t);
    }

    override void UseTool(){
        TransformComponent trans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        int[] snapCoords = mTileMap.WorldToTile(trans.mRectangle.x, trans.mRectangle.y);
        
        GameObject obj =  mTileMap.GetEntityAt(snapCoords[0], snapCoords[1]);
        if (obj is null) return;
        auto crop = cast(Crop) obj;
        if (crop is null) return;
        crop.SetTemporaryGrowthMultiplier(5);

    }


    override void OnCollision(GameObject* other){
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
        mEnemy.TakeDamage(2);
        auto scripts = mEnemy.GetScripts();
        foreach (script ; scripts){
            auto casted = cast (EnemyScript) script;
            if (casted !is null){
                casted.StartHurtTimer();
            }
        }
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
        TransformComponent trans = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        
        foreach (cropType; Factory.mCropTypes) {
            if (cropType.GetName() == mOwner.GetType()) {
                Factory.CreateCrop(cropType, trans.mRectangle.x, trans.mRectangle.y);
                break;
            }
        }
    }


    override void OnCollision(GameObject* other){
    }
}