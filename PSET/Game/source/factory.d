module factory;

import bindbc.sdl;
import gameapplication;
import std.random;
import scene;
import tilemap;
import tileentity;
import gameobject;
import enemies.enemy;
import enemies.enemytype;
import component;
import components;
import resourcemanager;
import camera;
import scripts.player_script;
import scripts.camera_script;
import tilemap;

struct Factory
{
    /// Crop Factory Methods
    static TileEntity SpawnRandomCrop(Scene scene, TileMap tileMap, ref Random rand)
    {
        int row = uniform(0, tileMap.mMapHeight, rand);
        int col = uniform(0, tileMap.mMapWidth, rand);

        auto crop = new TileEntity(
            "plant",
            EntityType.PLANT,
            tileMap,
            scene,
            row,
            col
        );

        scene.AddGameObject(crop);
        return crop;
    }

    static TileEntity SpawnCrop(Scene scene, TileMap tileMap, int row, int col)
    {
        auto crop = new TileEntity(
            "plant",
            EntityType.PLANT,
            tileMap,
            scene,
            row,
            col
        );

        scene.AddGameObject(crop);
        return crop;
    }
    
    /// Enemy Factory Methods
    static Enemy SpawnRandomEnemy(Scene scene, EnemyType type, ref Random rand)
    {
        int x = uniform(0, 1200, rand);
        int y = uniform(0, 900, rand);

        auto enemy = new Enemy(type, x, y);
        scene.AddGameObject(enemy);

        return enemy;
    }

    static Enemy SpawnEnemyAt(Scene scene, EnemyType type, int x, int y)
    {
        auto enemy = new Enemy(type, x, y);
        scene.AddGameObject(enemy);

        return enemy;
    }

    /// Player factory methods
    static GameObject CreatePlayer(Scene scene, SDL_Renderer* renderer, GameApplication* app)
    {
        GameObject player = new GameObject("player");

        // Transform
        auto transform = cast(TransformComponent) player.GetComponent(ComponentType.TRANSFORM);
        transform.SetTransform(0, 0, 64, 64, 0, 0);
        transform.RotateTo(270);

        // Texture
        auto tex = new TextureComponent(player, renderer, "playerSprite");
        player.AddComponent!(ComponentType.TEXTURE)(tex);

        // Animation
        auto anim = new AnimationComponent(player, renderer, scene.mCamera, "playerAnimData");
        player.AddComponent!(ComponentType.ANIMATION)(anim);

        // Script
        auto script = new PlayerScript(player, app);
        player.AddComponent!(ComponentType.SCRIPT)(script);

        scene.AddGameObject(player);
        return player;
    }


    /// Camera factory methods
    static GameObject CreateCamera(Scene scene, GameObject player)
    {
        GameObject camObj = new GameObject("camera");
        auto script = new CameraFollowScript(camObj, scene.mCamera, player);
        camObj.AddComponent!(ComponentType.SCRIPT)(script);

        scene.AddGameObject(camObj);
        return camObj;
    }
}