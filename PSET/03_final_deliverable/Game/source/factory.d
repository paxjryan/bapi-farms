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
import ui_element;
import goal_indicator;

import scripts.player_script;
import scripts.camera_follow_script;
import scripts.healthbar_script;
import scripts.block_script;
import scripts.tool_script;
import scripts.enemy_script;
import scripts.objective_script;
import scripts.goals_ui;

import crops.crop;
import crops.croptype;

import enemies.enemy;
import enemies.enemytype;

import tools.tool;
import tools.tooltype;

struct Factory
{
    static SDL_Renderer* mRenderer;
    static Scene mScene;

    static CropType[] mCropTypes;
    static EnemyType[] mEnemyTypes;
    static ToolType[] mToolTypes;
    
    /// Crop Factory Methods
    static Crop CreateCrop(CropType type, float x, float y)
    {   
        auto wTT = mScene.mTileMap.WorldToTile(x, y);
        
        int row = wTT[0];
        int col = wTT[1];

        // can't double plant
        if (!mScene.mTileMap.IsInBounds(row, col) || mScene.mTileMap.IsOccupied(row, col)) return null;
        
        TileType tileType = mScene.mTileMap.GetTile(row, col).tileType;

        if (!(tileType == TileType.grass || tileType == TileType.dirt)) return null;

        auto crop = new Crop(mScene, type, mScene.mTileMap, row, col);
        mScene.mTileMap.SetEntityAt(row, col, crop);

        // Texture component
        auto tex = new TextureComponent(crop, mRenderer, type.GetName() ~ "Sprite");
        crop.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation component
        auto anim = new AnimationComponent(crop, mRenderer, mScene.mCamera, type.GetName() ~ "AnimData");
        crop.AddComponent!(ComponentType.ANIMATION)(anim);
        anim.mCurrentAnimationName = (type.GetName() ~ "_seed");

        // Optionally, can add a collision component if needed for rendering/etc.

        mScene.AddGameObject(crop);
        return crop;
    }

    static Crop CreateRandomCrop()
    {
        int row = uniform(-MAP_WIDTH/2, MAP_WIDTH/2-1);
        int col = uniform(-MAP_HEIGHT/2, MAP_HEIGHT/2-1);
        CropType type = mCropTypes[uniform(0, mCropTypes.length)];

        return CreateCrop(type, row, col);
    }
    
    /// Enemy Factory Methods
    static Enemy CreateEnemy(EnemyType type)
    {
        auto enemy = new Enemy(type, 0, 0, mScene);

        // Texture component
        auto tex = new TextureComponent(enemy, mRenderer, type.GetName() ~ "Sprite");
        enemy.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation component
        auto anim = new AnimationComponent(enemy, mRenderer, mScene.mCamera, type.GetName() ~ "AnimData");
        enemy.AddComponent!(ComponentType.ANIMATION)(anim);

        float zoom = enemy.GetEnemyType().GetCollZoom();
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

    static Enemy CreateEnemyAt(int x, int y, EnemyType type)
    {
        auto enemy = CreateEnemy(type);
        auto transform = cast(TransformComponent) enemy.GetComponent(ComponentType.TRANSFORM);
        float zoom = enemy.GetEnemyType().GetTransZoom();
        transform.SetTransform(cast(float)x - (WORLD_WIDTH / 2), cast(float)y - (WORLD_HEIGHT / 2), cast (int) 64 * zoom, cast (int) 64 * zoom); // TODO: adjust size based on enemy type
        return enemy;
    }

    static Enemy CreateRandomEnemy(GameObject player)
    {
        EnemyType type = mEnemyTypes[uniform(0, mEnemyTypes.length)];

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
        return CreateEnemyAt(x, y, type);
    }

    /// Player factory methods
    static GameObject CreatePlayer(UIElement healthbar, int maxWidth, UIElement[] goalLines = null)
    {
        GameObject player = new GameObject("player");

        // If player spawns in non-standeable tiles, find another place to put them
        int spawnX = 32;
        int spawnY = 32;

        auto tileMap = mScene.mTileMap;
        int tileSize = tileMap.mTileSize;
        int mapW = tileMap.mMapWidth;
        int mapH = tileMap.mMapHeight;

        int tileX = cast(int) floor(cast(double)spawnX / tileSize);
        int tileY = cast(int) floor(cast(double)spawnY / tileSize);
        if (tileMap.IsInBounds(tileX, tileY) && tileMap.GetTile(tileX, tileY).tileType == TileType.water) {
            bool found = false;
            foreach(dx; -10 .. 11) {
                foreach(dy; -10 .. 11) {
                    int nx = tileX + dx;
                    int ny = tileY + dy;
                    int cX = mapW / 2 + nx;
                    int cY = mapH / 2 - ny;
                    if (tileMap.IsInBounds(nx, ny)) {
                        auto t = tileMap.GetTile(cX, cY).tileType;
                        if (t != TileType.water) {
                            spawnX = nx * tileSize;
                            spawnY = ny * tileSize;
                            found = true;
                            break;
                        }
                    }
                }
                if (found) break;
            }

            if (!found) {
                spawnX = 32;
                spawnY = 32;
            }
        }
        
        // Transform
        auto transform = new TransformComponent(player, spawnX, spawnY, 160, 160);
        player.AddComponent!(ComponentType.TRANSFORM)(transform);

        // Player script
        auto playerScr = new PlayerScript(player, mScene);
        player.AddComponent!(ComponentType.SCRIPT)(playerScr);

        // Texture
        auto tex = new TextureComponent(player, mRenderer, "playerSprite");
        player.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation
        auto anim = new AnimationComponent(player, mRenderer, mScene.mCamera, "playerAnimData");
        player.AddComponent!(ComponentType.ANIMATION)(anim);

        // Collision
        auto collision = new CollisionComponent(player, 0, 0, 64, 64);
        player.AddComponent!(ComponentType.COLLISION)(collision);
        collision.SetCollideHandler((other, _) { playerScr.OnCollision(other); });

        // Camera follow script
        auto cameraFollowScript = new CameraFollowScript(player, mScene.mCamera, [SCREEN_WIDTH, SCREEN_HEIGHT], [WORLD_WIDTH, WORLD_HEIGHT]);
        player.AddComponent!(ComponentType.SCRIPT)(cameraFollowScript);

        // Healthbar script
        auto healthbarScript = new HealthbarScript(player, healthbar, maxWidth);
        player.AddComponent!(ComponentType.SCRIPT)(healthbarScript);

        // Objective script
        auto objScript = new ObjectiveScript(player);
        objScript.SetGoals(mScene);
        player.AddComponent!(ComponentType.SCRIPT)(objScript);

        // Goals UI
        if (mScene.mName != "freeRoam") {
            int xOffset = 0;
            foreach (crop, goal; objScript.mGoals) {
                SDL_FRect bmpRect;
                if (crop == "wheat")  bmpRect = SDL_FRect(96, 0, 16, 16);
                if (crop == "tomato") bmpRect = SDL_FRect(96, 32, 16, 16);
                if (crop == "carrot") bmpRect = SDL_FRect(96, 64, 16, 16);

                GoalIndicator gi = new GoalIndicator(mRenderer, mScene, SDL_FRect(25+xOffset, 75, 48, 48), crop, bmpRect, goal);
                playerScr.mGoalIndicators ~= gi;

                xOffset += 150;
            }
        }

        // Death popup UI
        UIPopup deathPopup = new UIPopup(mRenderer, SDL_FRect(SCREEN_WIDTH/4, SCREEN_HEIGHT/4, SCREEN_WIDTH/2, SCREEN_HEIGHT/4), "You died!");
        playerScr.mDeathPopup = deathPopup;
        mScene.mUIElements ~= deathPopup;

        // Level completed UI
        UIPopup levelCompletePopup = new UIPopup(mRenderer, SDL_FRect(SCREEN_WIDTH/4, SCREEN_HEIGHT/4, SCREEN_WIDTH/2, SCREEN_HEIGHT/4), "Level complete!");
        playerScr.mLevelCompletePopup = levelCompletePopup;
        mScene.mUIElements ~= levelCompletePopup;


        mScene.AddGameObject(player);
        return player;
    }
    /// Block Factory Methods
    static GameObject CreateBlock(string data, int x, int y, int w, int h){
        GameObject block = new GameObject(data);
        // Transform
        auto transform = new TransformComponent(block, x, y, w, h);
        block.AddComponent!(ComponentType.TRANSFORM)(transform);
        
        // Collision
        auto collision = new CollisionComponent(block, 0, 0, w, h);
        block.AddComponent!(ComponentType.COLLISION)(collision);
        
        // Texture
        auto texture = new TextureComponent(block, mRenderer, data ~ "Sprite");
        block.AddComponent!(ComponentType.TEXTURE)(texture);
        
        // Animation
        auto animation = new AnimationComponent(block, mRenderer, mScene.mCamera, data ~ "AnimData");
        block.AddComponent!(ComponentType.ANIMATION)(animation);
    
        auto script = new BlockScript(block);
        block.AddComponent!(ComponentType.SCRIPT)(script);

        collision.SetCollideHandler((other, _) { script.OnCollision(other); });
        
        mScene.AddGameObject(block);

        return block;
    }
    /// Invisible Block Factory Methods
    static GameObject CreateInvisBlock(string data, int x, int y, int w, int h){
        GameObject block = new GameObject(data);

        // Transform
        auto transform = new TransformComponent(block, x, y, w, h);
        block.AddComponent!(ComponentType.TRANSFORM)(transform);

        // Collision
        auto collision = new CollisionComponent(block, 0, 0, w, h);
        block.AddComponent!(ComponentType.COLLISION)(collision);
        collision.SetHitboxSize(w, h);
       
        // Texture
        auto texture = new TextureComponent(block, mRenderer, "shroom" ~ "Sprite");
        block.AddComponent!(ComponentType.TEXTURE)(texture);

        // Animation
        auto animation = new AnimationComponent(block, mRenderer, mScene.mCamera, "shroom" ~ "AnimData");
        block.AddComponent!(ComponentType.ANIMATION)(animation);
        animation.willRender = false;

        auto script = new BlockScript(block);
        block.AddComponent!(ComponentType.SCRIPT)(script);

        collision.SetCollideHandler((other, _) { script.OnCollision(other); });
        
        mScene.AddGameObject(block);

        return block;
    }

    /// Tool Factory Methods
    static Tool CreateTool(ToolType type, int x, int y){
        auto tool = new Tool(type);
        
        // Transformation
        auto transform = new TransformComponent(tool, x, y, 128, 128);
        tool.AddComponent!(ComponentType.TRANSFORM)(transform);
        
        // Collision
        auto collision = new CollisionComponent(tool, type.GetOffset[0], type.GetOffset[1], 32, 32);
        tool.AddComponent!(ComponentType.COLLISION)(collision);

        // Texture
        auto texture = new TextureComponent(tool, mRenderer, type.GetName() ~ "Sprite");
        tool.AddComponent!(ComponentType.TEXTURE)(texture);

        // Animation
        auto animation = new AnimationComponent(tool, mRenderer, mScene.mCamera, type.GetName() ~ "AnimData");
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
            
            case "axe":
                script = new AxeScript(tool, mScene.mTileMap);
                break;

            default:
                writeln("WARNING: No script found for tool: ", type.GetName());
                break;
        }

        auto toolScript = cast(ToolScript) script;

        if (toolScript !is null) {
            tool.AddComponent!(ComponentType.SCRIPT)(toolScript);
            collision.SetCollideHandler((other, _) { toolScript.OnCollision(other); });
        }

        mScene.AddGameObject(tool);
        return tool;
    }

    static GameObject CreateBackgroundTree(int worldX, int worldY) {
        GameObject tree = new GameObject("backgroundTree");

        // Transform
        auto transform = new TransformComponent(tree, worldX, worldY, 128, 320);
        tree.AddComponent!(ComponentType.TRANSFORM)(transform);

        // Texture
        auto tex = new TextureComponent(tree, mRenderer, "backgroundTreeSprite");
        tree.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation
        auto anim = new AnimationComponent(tree, mRenderer, mScene.mCamera, "backgroundTreeAnimData");
        tree.AddComponent!(ComponentType.ANIMATION)(anim);

        mScene.AddGameObject(tree);
        
        return tree;
    }
    /// Planteable Factory Methods
    static GameObject CreatePlanteable(CropType type, int x, int y){

        GameObject seedBag = new GameObject(type.GetName());
        
        // Transform
        auto transform = new TransformComponent(seedBag, x, y, 32, 32);
        seedBag.AddComponent!(ComponentType.TRANSFORM)(transform);

        // Collision
        auto collision = new CollisionComponent(seedBag, 0, 0, 32, 32);
        seedBag.AddComponent!(ComponentType.COLLISION)(collision);

        // Texture
        auto texture = new TextureComponent(seedBag, mRenderer, type.GetName() ~ "Sprite");
        seedBag.AddComponent!(ComponentType.TEXTURE)(texture);

        // Animation
        auto animation = new AnimationComponent(seedBag, mRenderer, mScene.mCamera, type.GetName() ~ "AnimData");
        seedBag.AddComponent!(ComponentType.ANIMATION)(animation);
        animation.mCurrentAnimationName = (type.GetName() ~ "_bag");
        
        auto script = new PlantingScript(seedBag, mScene.mTileMap);
        seedBag.AddComponent!(ComponentType.SCRIPT)(script);

        mScene.AddGameObject(seedBag);

        return seedBag;
    }

    static FullGrownCrop CreateFullyGrown(CropType type, int x, int y, int range){
        x = x + uniform(-range, range + 1);
        y = y + uniform(-range, range + 1);

        FullGrownCrop fullyGrown = new FullGrownCrop(type.GetName());

        // Transform
        auto transform = new TransformComponent(fullyGrown, x, y, 32, 32);
        fullyGrown.AddComponent!(ComponentType.TRANSFORM)(transform);

        // Collision
        auto collision = new CollisionComponent(fullyGrown, 0, 0, 32, 32);
        fullyGrown.AddComponent!(ComponentType.COLLISION)(collision);

        // Texture  
        auto texture = new TextureComponent(fullyGrown, mRenderer, type.GetName() ~ "Sprite");
        fullyGrown.AddComponent!(ComponentType.TEXTURE)(texture);

        // Animation
        auto animation = new AnimationComponent(fullyGrown, mRenderer, mScene.mCamera, type.GetName() ~ "AnimData");
        fullyGrown.AddComponent!(ComponentType.ANIMATION)(animation);
        animation.mCurrentAnimationName = (type.GetName() ~ "_whole");
        
        mScene.AddGameObject(fullyGrown);

        return fullyGrown;
    }
}