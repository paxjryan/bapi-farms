/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module factory;

import bindbc.sdl;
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
import scripts.planting_script;

import enemies.enemy;
import enemies.enemytype;

struct Factory
{
    static Scene mScene;

    /// Crop Factory Methods
    static TileEntity CreateCrop()
    {
        int row = uniform(0, mScene.mTileMap.mMapHeight, rand); // rand should be imported from gameapplication, where it is a global variable? if not, may need some debugging
        int col = uniform(0, mScene.mTileMap.mMapWidth, rand);

        auto crop = new TileEntity(
            "plant",
            EntityType.PLANT,
            mScene.mTileMap,
            mScene,
            row,
            col
        );

        mScene.AddGameObject(crop);
        return crop;
    }

    static TileEntity CreateCrop(int row, int col)
    {
        auto crop = new TileEntity(
            "plant",
            EntityType.PLANT,
            mScene.mTileMap,
            mScene,
            row,
            col
        );

        mScene.AddGameObject(crop);
        return crop;
    }
    
    /// Enemy Factory Methods
    static Enemy CreateRandomEnemy(EnemyType type)
    {
        int x = uniform(0, 1200, rand); // rand should be imported from gameapplication, where it is a global variable? if not, may need some debugging
        int y = uniform(0, 900, rand);

        auto enemy = new Enemy(type, x, y);
        mScene.AddGameObject(enemy);

        return enemy;
    }

    static Enemy CreateEnemyAt(EnemyType type, int x, int y)
    {
        auto enemy = new Enemy(type, x, y);
        mScene.AddGameObject(enemy);

        return enemy;
    }

    /// Player factory methods
    static GameObject CreatePlayer(SDL_Renderer* renderer)
    {
        GameObject player = new GameObject("player");

        // Transform
        auto transform = cast(TransformComponent) player.GetComponent(ComponentType.TRANSFORM);
        transform.SetTransform(0, 0, 64, 64, 0, 0);
        transform.RotateTo(270);
        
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
        import std.stdio;
        writeln(WORLD_WIDTH, WORLD_HEIGHT);
        writeln(SCREEN_WIDTH, SCREEN_HEIGHT);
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

    static GameObject CreatePlantingTool(SDL_Renderer* renderer, string name, int x, int y, int w, int h){
        GameObject tool = new GameObject(name);

        auto transform = new TransformComponent(tool, x, y, w, h);
        tool.AddComponent!(ComponentType.TRANSFORM)(transform);

        auto collision = new CollisionComponent(tool, 0, 0, w, h);
        tool.AddComponent!(ComponentType.COLLISION)(collision);

        auto texture = new TextureComponent(tool, renderer, "playerSprite");
        tool.AddComponent!(ComponentType.TEXTURE)(texture);

        auto animation = new AnimationComponent(tool, renderer, mScene.mCamera, "playerAnimData");
        tool.AddComponent!(ComponentType.ANIMATION)(animation);

        auto script = new PlantingScript(tool, &mScene.mTileMap);
        tool.AddComponent!(ComponentType.SCRIPT)(script);

        // collision.SetCollideHandler((other, app) { script.OnCollision(other, app); });

        mScene.AddGameObject(tool);

        return tool;
    }
}