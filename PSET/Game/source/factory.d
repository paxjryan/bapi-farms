/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module factory;

import bindbc.sdl;
import std.random;
import std.math;
import std.stdio;
import std.random;

import scene;
import tilemap;
import tileentity;
import gameobject;
import gameapplication;
import component;
import components;
import resourcemanager;
import camera;
import engine_config;

import scripts.player_script;
import scripts.camera_follow_script;
import scripts.block_script;
import scripts.tool_script;
import scripts.enemy_script;

import crops.crop;
import crops.croptype;

import enemies.enemy;
import enemies.enemytype;

import tools.tool;
import tools.tooltype;

struct Factory
{
    static Scene mScene;

    /// Crop Factory Methods
    static Crop CreateCrop(SDL_Renderer* renderer, CropType type)
    {
        auto crop = new Crop(type, mScene.mTileMap, mScene, 0, 0);

        // Texture component
        auto tex = new TextureComponent(crop, renderer, type.GetName() ~ "Sprite");
        crop.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation component
        auto anim = new AnimationComponent(crop, renderer, mScene.mCamera, type.GetName() ~ "AnimData");
        crop.AddComponent!(ComponentType.ANIMATION)(anim);
        anim.mCurrentAnimationName = (type.GetName() ~ "_seed");

        // Optionally, can add a collision component if needed for rendering/etc.

        mScene.AddGameObject(crop);
        return crop;
    }

    static Crop CreateCropAt(SDL_Renderer* renderer, int row, int col, CropType type)
    {
        auto crop = CreateCrop(renderer, type);

        // Set transform component
        auto transform = cast(TransformComponent) crop.GetComponent(ComponentType.TRANSFORM);

        // Convert tile coords → world coords
        float worldX = (col * mScene.mTileMap.mTileSize) - (WORLD_WIDTH / 2);
        float worldY = (row * mScene.mTileMap.mTileSize) - (WORLD_HEIGHT / 2);
        transform.SetTransform(worldX, worldY, mScene.mTileMap.mTileSize, mScene.mTileMap.mTileSize, 0, 0);

        return crop;
    }

    static Crop CreateRandomCrop(SDL_Renderer* renderer, CropType type)
    {
        int row = uniform(0, mScene.mTileMap.mMapHeight);
        int col = uniform(0, mScene.mTileMap.mMapWidth);

        return CreateCropAt(renderer, row, col, type);
    }
    
    /// Enemy Factory Methods
    static Enemy CreateEnemy(SDL_Renderer* renderer, EnemyType type)
    {
        auto enemy = new Enemy(type, 0, 0, mScene);

        // Texture component
        auto tex = new TextureComponent(enemy, renderer, type.GetName() ~ "Sprite");
        enemy.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation component
        auto anim = new AnimationComponent(enemy, renderer, mScene.mCamera, type.GetName() ~ "AnimData");
        enemy.AddComponent!(ComponentType.ANIMATION)(anim);

        float zoom = enemy.GetType().GetCollZoom();
        // Collision component
        auto collision = new CollisionComponent(enemy, 0, 0, cast (int) (64 * zoom), cast (int) (64 * zoom)); // TODO: adjust size based on enemy type
        enemy.AddComponent!(ComponentType.COLLISION)(collision);

        // TODO: Figure out why collisions cause a seg fault.
        foreach (script; enemy.GetScripts()) {
            auto enemyScript = cast(EnemyScript) script;
            if (enemyScript !is null) {
                collision.SetCollideHandler((other, _) { enemyScript.OnCollision(other); });
                break;
            }
        }
        collision.SetCollideHandler((other, _) {
            foreach (script; enemy.GetScripts()) {
                auto enemyScript = cast(EnemyScript) script;
                if (enemyScript !is null) {
                    enemyScript.OnCollision(other);
                    break;
                }
            }
        });        
        mScene.AddGameObject(enemy);
        return enemy;
    }

    static Enemy CreateEnemyAt(SDL_Renderer* renderer, int x, int y, EnemyType type)
    {
        auto enemy = CreateEnemy(renderer, type);
        auto transform = cast(TransformComponent) enemy.GetComponent(ComponentType.TRANSFORM);
        float zoom = enemy.GetType().GetTransZoom();
        transform.SetTransform(cast(float)x - (WORLD_WIDTH / 2), cast(float)y - (WORLD_HEIGHT / 2), cast (int) 64 * zoom, cast (int) 64 * zoom); // TODO: adjust size based on enemy type
        return enemy;
    }

    static Enemy CreateRandomEnemy(SDL_Renderer* renderer, EnemyType type, GameObject player)
    {
        float px = (cast(TransformComponent)player.GetComponent(ComponentType.TRANSFORM)).GetX();
        float py = (cast(TransformComponent)player.GetComponent(ComponentType.TRANSFORM)).GetY();
        int x, y;
        while(true) {
            x = cast(int)uniform(0, WORLD_WIDTH);
            y = cast(int)uniform(0, WORLD_HEIGHT);
            // ensure enemy does not spawn too close to player
            if (sqrt((px - x)*(px - x) + (py - y)*(py - y)) > 200) {
                break;
            }
        }
        return CreateEnemyAt(renderer, x, y, type);
    }

    /// Player factory methods
    static GameObject CreatePlayer(SDL_Renderer* renderer)
    {
        GameObject player = new GameObject("player");

        // Transform
        auto transform = new TransformComponent(player, 0, 0, 160, 160);
        player.AddComponent!(ComponentType.TRANSFORM)(transform);

        // Player script
        auto script = new PlayerScript(player);
        player.AddComponent!(ComponentType.SCRIPT)(script);

        // Texture
        auto tex = new TextureComponent(player, renderer, "playerSprite");
        player.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation
        auto anim = new AnimationComponent(player, renderer, mScene.mCamera, "playerAnimData");
        player.AddComponent!(ComponentType.ANIMATION)(anim);

        // Collision
        auto collision = new CollisionComponent(player, 0, 0, 64, 64);
        player.AddComponent!(ComponentType.COLLISION)(collision);
        collision.SetCollideHandler((other, _) { script.OnCollision(other); });

        // Camera follow script
        auto cameraFollowScript = new CameraFollowScript(player, mScene.mCamera, [SCREEN_WIDTH, SCREEN_HEIGHT], [WORLD_WIDTH, WORLD_HEIGHT]);
        player.AddComponent!(ComponentType.SCRIPT)(cameraFollowScript);

        mScene.AddGameObject(player);
        return player;
    }

    static GameObject CreateBlock(SDL_Renderer* renderer, int x, int y, int w, int h){
        GameObject block = new GameObject("block");

        auto transform = new TransformComponent(block, x, y, w, h);
        block.AddComponent!(ComponentType.TRANSFORM)(transform);

        auto collision = new CollisionComponent(block, 0, 0, w, h);
        block.AddComponent!(ComponentType.COLLISION)(collision);

        auto texture = new TextureComponent(block, renderer, "playerSprite");
        block.AddComponent!(ComponentType.TEXTURE)(texture);

        auto animation = new AnimationComponent(block, renderer, mScene.mCamera, "playerAnimData");
        block.AddComponent!(ComponentType.ANIMATION)(animation);

        auto script = new BlockScript(block);
        block.AddComponent!(ComponentType.SCRIPT)(script);

        collision.SetCollideHandler((other, _) { script.OnCollision(other); });
        
        mScene.AddGameObject(block);

        return block;
    }

    static GameObject CreateTool(SDL_Renderer* renderer, ToolType type){
        auto tool = new GameObject(type.GetName());

        // Transform
        int x = uniform(-32, 33);
        int y = uniform(-32, 33);

        auto transform = new TransformComponent(tool, x, y, 128, 128);
        tool.AddComponent!(ComponentType.TRANSFORM)(transform);
        // Collision
        auto collision = new CollisionComponent(tool, type.GetOffset[0], type.GetOffset[1], 32, 32);
        tool.AddComponent!(ComponentType.COLLISION)(collision);

        // Texture
        auto texture = new TextureComponent(tool, renderer, type.GetName() ~ "Sprite");
        tool.AddComponent!(ComponentType.TEXTURE)(texture);

        // Animation
        auto animation = new AnimationComponent(tool, renderer, mScene.mCamera, type.GetName() ~ "AnimData");
        animation.mCurrentAnimationName = type.GetName();
        tool.AddComponent!(ComponentType.ANIMATION)(animation);

        ScriptComponent script;

        switch (type.GetName())
        {
            case "hoe":
                script = new HoeScript(tool, mScene.mTileMap);
                break;

            case "wateringCan":
                script = new WateringCanScript(tool, mScene.mTileMap);
                break;

            default:
                writeln("WARNING: No script found for tool: ", type.GetName());
                break;
        }

        if (script !is null)
            tool.AddComponent!(ComponentType.SCRIPT)(script);

        // Add to scene
        mScene.AddGameObject(tool);
        return tool;
    }


}