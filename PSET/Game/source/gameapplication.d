<<<<<<< HEAD:PSET/Engine/source/gameapplication.d
/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module gameapplication;

// Import D standard libraries
import std.conv;
import std.range;
import std.stdio;
import std.string;
import std.random;

// Third-party libraries
import bindbc.sdl;

// Import our SDL Abstraction
import sdl_abstraction;

// Import our other modules
import gamestate, scene, scenetree;
import gameobject, tileentity;
import component, components;
import resourcemanager, inputmanager, sound, camera;
import centeredRect;
import tilemap;

// Global constants
/// Width of the window in which to display the game
static int SCREEN_WIDTH = 1280;
/// Height of the window in which to display the game
static int SCREEN_HEIGHT = 960;

/// Width of the game world
const float WORLD_WIDTH = 1920;
/// Height of the game world
const float WORLD_HEIGHT = 1920; 

/// FPS to frame cap our game to.
const FPS = 60;
const MS_PER_FRAME = cast(int)( 1000.0 / FPS );

/// Print debug messages
const DEBUG = true;
/// Render visible rectangles for hitboxes, object transform components and x and y axes in world space
const HITBOXES_VISIBLE = DEBUG && true;

/// Pseudorandom number generator seeded by the GameApplication. Using a PRG allows us some consistency in debugging.
Random rand;

struct GameApplication {
    SDL_Window* mWindow = null;
    SDL_Renderer* mRenderer = null;

    /// The title of the game application
    string mTitle;

    /// Whether the game is running. If ever set to false, the program will quit on the next frame.
    bool mGameIsRunning = true;

    /// A mapping of key names to booleans specifying if a given key is being pressed this frame.
    // const(bool)* keyInputs;

    /// The active scene being played
    Scene mScene;

    /// True number of FPS, calculated based on how long the previous frame took to run
    int mFps = 0;

    TileMap mTileMap;

    /// Constructor, taking the game title as a parameter.
    this(string title) {
        mTitle = title;

        // Seed the PRG
        rand = Random(42);

        // Load asset filepaths from asset json file
        ResourceManager.LoadAssetsFromJson("./game.json");

        // Create an SDL window
        mWindow = SDL_CreateWindow(title.toStringz, SCREEN_WIDTH, SCREEN_HEIGHT, SDL_WINDOW_ALWAYS_ON_TOP);

        // Create a hardware accelerated mRenderer
        mRenderer = SDL_CreateRenderer(mWindow,null);

        // Intialize first Scene. LoadAssetsFromJson() must be called before this so that correct screen dimensions for mCamera are available
        LoadSceneA();
    }

    /// Destructor
    ~this() {
        // Destroy our renderer
        SDL_DestroyRenderer(mRenderer);
        // Destroy our window
        SDL_DestroyWindow(mWindow);
    }

    void LoadSceneA() {
        mScene = new Scene("sceneA"); 
        
        // load fonts, music and other resources
        TileSet tileSet = TileSet(mRenderer, mScene.mCamera, "./assets/sprites/tiles.bmp", 4, 4, 16, 16, 4);
        mTileMap = TileMap(tileSet);


        GameObject player = CreatePlayer("player", mRenderer, mScene, 0, 0, 64, 64, 270);

        GameObject cameraObj = new GameObject("camera");
        auto cameraScript = new CameraFollowScript(cameraObj, mScene.mCamera, player);
        cameraObj.AddComponent!(ComponentType.SCRIPT)(cameraScript);
        mScene.AddGameObject(cameraObj);

        GameObject obstacle = CreateBlock("obstacle", 288, 288, 64, 64, mRenderer, mScene);
        GameObject plantingTool = CreatePlantingTool("tool", -100, -100, 32, 32, mRenderer, mScene);
        GameObject plantingTool2 = CreatePlantingTool("tool", 100, 100, 64, 64, mRenderer, mScene);

    }

    void LoadSceneB() {
        mScene = new Scene("sceneB");
        
        // load fonts, music and other resources

        // create game objects

    }

    /// Example of how to create a game object and add components.
    /// TODO: replace this with a game object factory
    GameObject CreateGameObject() {
        GameObject go = new GameObject("goName");
        auto transform = cast(TransformComponent)(go.GetComponent(ComponentType.TRANSFORM));
        transform.SetTransform(0, 0, 60, 256, 0, -96);

        auto col = new CollisionComponent(go, 0, 0, 0, 0);
        go.AddComponent!(ComponentType.COLLISION)(col);
        
        auto tex = new TextureComponent(go, mRenderer, "goNameSprite");
        go.AddComponent!(ComponentType.TEXTURE)(tex);
        
        auto anim = new AnimationComponent(go, mRenderer, mScene.mCamera, "goNameAnimData");
        go.AddComponent!(ComponentType.ANIMATION)(anim);

        auto scr = new ExampleScript(go);
        go.AddComponent!(ComponentType.SCRIPT)(scr);
        
        mScene.AddGameObject(go);

        return go;
    }

    GameObject CreateBlock(string name, int x, int y, int width, int height, SDL_Renderer* mRenderer, Scene mScene){
        GameObject block = new GameObject(name);

        auto transform = new TransformComponent(block, x, y, width, height);
        block.AddComponent!(ComponentType.TRANSFORM)(transform);

        auto collision = new CollisionComponent(block, 0, 0, width, height);
        block.AddComponent!(ComponentType.COLLISION)(collision);

        auto texture = new TextureComponent(block, mRenderer, "playerSprite");
        block.AddComponent!(ComponentType.TEXTURE)(texture);

        auto animation = new AnimationComponent(block, mRenderer, mScene.mCamera, "playerAnimData");
        block.AddComponent!(ComponentType.ANIMATION)(animation);

        auto script = new BlockScript(block);
        block.AddComponent!(ComponentType.SCRIPT)(script);

        collision.SetCollideHandler((other, app) { script.OnCollision(other, app); });
        
        mScene.AddGameObject(block);

        return block;
    }

    GameObject CreatePlayer(string name, SDL_Renderer* mRenderer, Scene mScene, int x = 0, int y = 0, int width = 64, int height = 64, float rotation = 270){
        GameObject player = new GameObject(name);

        auto script = new PlayerScript(player);
        player.AddComponent!(ComponentType.SCRIPT)(script);

        auto transform = new TransformComponent(player, x, y, width, height);
        player.AddComponent!(ComponentType.TRANSFORM)(transform);
        transform.RotateTo(rotation);

        auto collision = new CollisionComponent(player, 0, 0, width, height);
        player.AddComponent!(ComponentType.COLLISION)(collision);

        auto texture = new TextureComponent(player, mRenderer, "playerSprite");
        player.AddComponent!(ComponentType.TEXTURE)(texture);

        auto animation = new AnimationComponent(player, mRenderer, mScene.mCamera, "playerAnimData");
        player.AddComponent!(ComponentType.ANIMATION)(animation);

        collision.SetCollideHandler((other, app) { script.OnCollision(other, app); });

        mScene.AddGameObject(player);

        return player;
    }


    GameObject CreatePlantingTool(string name, int x, int y, int width, int height, SDL_Renderer* mRenderer, Scene mScene){
        GameObject tool = new GameObject(name);

        auto transform = new TransformComponent(tool, x, y, width, height);
        tool.AddComponent!(ComponentType.TRANSFORM)(transform);

        auto collision = new CollisionComponent(tool, 0, 0, width, height);
        tool.AddComponent!(ComponentType.COLLISION)(collision);

        auto texture = new TextureComponent(tool, mRenderer, "playerSprite");
        tool.AddComponent!(ComponentType.TEXTURE)(texture);

        auto animation = new AnimationComponent(tool, mRenderer, mScene.mCamera, "playerAnimData");
        tool.AddComponent!(ComponentType.ANIMATION)(animation);

        auto script = new PlantingScript(tool);
        tool.AddComponent!(ComponentType.SCRIPT)(script);

        // collision.SetCollideHandler((other, app) { script.OnCollision(other, app); });

        mScene.AddGameObject(tool);

        return tool;
    }

    /// Wrapper function for loading and playing a sound with the given name.
    void PlaySound(string soundName) {
        Sound* snd = ResourceManager.LoadSoundResource(soundName~"Sound");
        snd.PlaySound();
    }

    /// Called each frame to check which game objects have overlapping collision boxes and to call the corresponding CollideWith method.
    void CheckCollisions() {
        auto gameObjects = mScene.mSceneTree.GetGameObjects();

        foreach (collidingObj; gameObjects) {
            auto collidingComp = cast(CollisionComponent) collidingObj.GetComponent(ComponentType.COLLISION);
            if (collidingComp is null) continue;

            foreach (collidedObj; gameObjects) {
                if (collidedObj.GetID() == collidingObj.GetID()) continue;

                auto collidedComp = cast(CollisionComponent) collidedObj.GetComponent(ComponentType.COLLISION);
                if (collidedComp is null) continue;

                SDL_FRect box1 = collidingComp.GetHitbox();
                SDL_FRect box2 = collidedComp.GetHitbox();

                if (SDL_HasRectIntersectionFloat(&box1, &box2)) {
                    collidedComp.CollideWith(&collidingObj, &this);
                }
            }
        }
    }


    /// Collect keyboard input into the keyInputs member variable based on which keys are currently being pressed this frame.
    void Input() {
        SDL_Event event;
        // Start our event loop
        while (SDL_PollEvent(&event)) {
            // Exit the game on the next frame if SDL_EVENT_QUIT event received
            if (event.type == SDL_EVENT_QUIT) {
                mGameIsRunning = false;
            }
            
            // Handle keyboard events
            // keyInputs = SDL_GetKeyboardState(null);
            InputManager.UpdateInputState();

            // Example of switching scenes based on a key press
            // if (keyInputs[SDL_SCANCODE_C]) { 
            //     if (mScene.mName == "sceneA") {
            //         LoadSceneB();
            //     } else if (mScene.mName == "sceneB") {
            //         LoadSceneA();
            //     }
            // }
        }
    }

    /// Call update methods on all game object components and game object scripts and check for collisions.
    void Update() {
        // Call update methods on object components
        // Modified from BuildingGameEngines/dlang/06_gameobject/full_component_with_factory/gameapplication.d
        import std.traits;
        foreach(compType; EnumMembers!ComponentType) {
            foreach(ref go; mScene.mSceneTree.GetGameObjects()) { 
                if (go !is null) {
                    auto comp = go.GetComponent(compType);
                    if(comp !is null){
                        comp.Update(&this);
                    }
                }
            }
        }

        // Call update methods on object scripts
        foreach(ref go; mScene.mSceneTree.GetGameObjects()) { 
            if (go !is null) {   
                auto scripts = go.GetScripts();
                foreach(ref scr; scripts) {
                    scr.Update(&this);
                }
            }
        }

        CheckCollisions();

        // example of how to get inputs
        if (InputManager.IsPressed(SDL_SCANCODE_C)) "pressed c".writeln;

        // Various debugging helper function calls
        // mScene.mSceneTree.GetSceneTreeSize.writeln;
        // mScene.mSceneTree.TreeToString.writeln;
        // mScene.Serialize.writeln;
    }

    /// Render all visual elements of the scene in order, using the painter's algorithm.
    void Render() {
        // Set the render draw color (sky blue background)
        SDL_SetRenderDrawColor(mRenderer,100,190,255,SDL_ALPHA_OPAQUE);

        // Clear the renderer each time we render
        SDL_RenderClear(mRenderer);

        // Example of rendering a background texture. Background should probably be moved to its own game object.
        // SDL_FRect srcRect = SDL_FRect( (mScene.mCamera.x+WORLD_WIDTH/2-SCREEN_WIDTH/2), (-mScene.mCamera.y+WORLD_HEIGHT/2-SCREEN_HEIGHT/2), SCREEN_WIDTH, SCREEN_HEIGHT );
        // SDL_FRect dstRect = SDL_FRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
        // SDL_RenderTexture(mRenderer, mBackgroundTexture, &srcRect, &dstRect);

        mTileMap.Render(mRenderer);

        // Call render methods on object components
        // Modified from BuildingGameEngines/dlang/06_gameobject/full_component_with_factory/gameapplication.d
        import std.traits;
        foreach(compType; EnumMembers!ComponentType) {
            foreach(ref obj; mScene.mSceneTree.GetGameObjects()){
                if (obj !is null) {
                    auto comp = obj.GetComponent(compType);
                    if(comp !is null) {
                        comp.Render();
                    }
                }
            }
        }
        
        // Render GUI elements like text or HUD last so they appear on top

        // Final step is to present what we have copied into video memory
        SDL_RenderPresent(mRenderer);
    }

    /// Advance the game one frame at a time, frame capping to FPS. Each frame is one input-udpate-render iteration.
    void AdvanceFrame() {
        int startFrameMs = cast(int)SDL_GetTicks();

        // TODO: implement deltaTime for movement
        // TODO: for debug only, take this out when done
        SDL_SetWindowTitle(mWindow, ("Frames per second: " ~ mFps.to!string).toStringz);

        Input();
        Update();
        Render();

        int endRenderMs = cast(int)SDL_GetTicks();
        int msElapsed = endRenderMs - startFrameMs;

        int msToSleep = (MS_PER_FRAME - msElapsed);
        msToSleep = msToSleep < 0 ? 0 : msToSleep; // should never be negative
        SDL_Delay(msToSleep);

        int endDelayMs = cast(int)SDL_GetTicks();
        msElapsed = endDelayMs - startFrameMs;
        mFps = cast(int)( 1000.0 / msElapsed);
    }

    /// Main application loop
    void RunLoop() {
        while(mGameIsRunning){
            AdvanceFrame();	
        }
    }
}
=======
/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module gameapplication;

import engine_config;

// Import D standard libraries
import std.conv;
import std.range;
import std.stdio;
import std.string;
import std.random;

// Third-party libraries
import bindbc.sdl;

// Import our SDL Abstraction
import sdl_abstraction;

// Import our other modules
import gamestate, scene, scenetree;
import gameobject, tileentity;
import component, components;
import resourcemanager, inputmanager, sound, camera;
import centeredRect;
import tilemap;
import scripts.player_script;
import scripts.camera_script;
import scripts.enemy_script;
import factory;
import crops.crop;
import crops.croptype;
import enemies.enemy;
import enemies.enemytype;
import components.scripts.example_script;

/// FPS to frame cap our game to.
const FPS = 60;
const MS_PER_FRAME = cast(int)( 1000.0 / FPS );

/// Pseudorandom number generator seeded by the GameApplication. Using a PRG allows us some consistency in debugging.
Random rand;

struct GameApplication {
    SDL_Window* mWindow = null;
    SDL_Renderer* mRenderer = null;

    /// The title of the game application
    string mTitle;

    /// Whether the game is running. If ever set to false, the program will quit on the next frame.
    bool mGameIsRunning = true;

    /// A mapping of key names to booleans specifying if a given key is being pressed this frame.
    // const(bool)* keyInputs;

    /// The active scene being played
    Scene mScene;

    /// True number of FPS, calculated based on how long the previous frame took to run
    int mFps = 0;

    /// Global deltaTime value for frame-independent movement (approx)
    float mDeltaTime = 0.0;

    TileMap mTileMap;

    /// Constructor, taking the game title as a parameter.
    this(string title) {
        mTitle = title;

        // Seed the PRG
        rand = Random(42);

        // Load asset filepaths from asset json file
        ResourceManager.LoadAssetsFromJson("./game.json");

        // Create an SDL window
        mWindow = SDL_CreateWindow(title.toStringz, SCREEN_WIDTH, SCREEN_HEIGHT, SDL_WINDOW_ALWAYS_ON_TOP);

        // Create a hardware accelerated mRenderer
        mRenderer = SDL_CreateRenderer(mWindow,null);

        // Intialize first Scene. LoadAssetsFromJson() must be called before this so that correct screen dimensions for mCamera are available
        LoadSceneA();
    }

    /// Destructor
    ~this() {
        // Destroy our renderer
        SDL_DestroyRenderer(mRenderer);
        // Destroy our window
        SDL_DestroyWindow(mWindow);
    }

    void LoadSceneA() {
        mScene = new Scene("sceneA"); 
        
        // load fonts, music and other resources
        TileSet tileSet = TileSet(mRenderer, mScene.mCamera, "./assets/sprites/tiles.bmp", 4, 4, 16, 16, 4);
        mTileMap = TileMap(tileSet);
        TileEntity plant = new TileEntity("plant", EntityType.PLANT, mTileMap, mScene, 3, 3);
        mScene.AddGameObject(plant);
        // plant.RemoveTile();

        GameObject player = new GameObject("player");
        auto scr = new PlayerScript(player, &this);
        
        auto transform = cast(TransformComponent)(player.GetComponent(ComponentType.TRANSFORM));
        transform.SetTransform(0, 0, 64, 64, 0, 0);
        transform.RotateTo(270);

        player.AddComponent!(ComponentType.SCRIPT)(scr);
        mScene.AddGameObject(player);

        auto tex = new TextureComponent(player, mRenderer, "playerSprite");
        player.AddComponent!(ComponentType.TEXTURE)(tex);
        
        auto anim = new AnimationComponent(player, mRenderer, mScene.mCamera, "playerAnimData");
        player.AddComponent!(ComponentType.ANIMATION)(anim);
        
        GameObject cameraObj = new GameObject("camera");
        auto cameraScript = new CameraFollowScript(cameraObj, mScene.mCamera, player);
        cameraObj.AddComponent!(ComponentType.SCRIPT)(cameraScript);
        mScene.AddGameObject(cameraObj);

        // GameObject go = new GameObject("draco");
        // auto transform = cast(TransformComponent)(go.GetComponent(ComponentType.TRANSFORM));
        // transform.SetTransform(0, 0, 60, 256, 0, -96);

        // auto col = new CollisionComponent(go, 0, 0, 60, 256);
        // go.AddComponent!(ComponentType.COLLISION)(col);
        
        // auto tex = new TextureComponent(go, mRenderer, "dracoSprite");
        // go.AddComponent!(ComponentType.TEXTURE)(tex);
        
        // auto anim = new AnimationComponent(go, mRenderer, mScene.mCamera, "dracoAnimData");
        // go.AddComponent!(ComponentType.ANIMATION)(anim);

        // auto scr = new DracoScript(go);
        // go.AddComponent!(ComponentType.SCRIPT)(scr);
        
        // mScene.AddGameObjectToScene(go);


        // create game objects
        
        // --- Load CropType data ---
        CropType[] cropTypes = CropType.LoadCropsFromJSON("./assets/crop_data.json");

        // --- Load EnemyType data ---
        EnemyType[] enemyTypes = EnemyType.LoadEnemiesFromJSON("./assets/enemy_data.json");

        // Spawn 10 random crops
        foreach(i; 0 .. 10) {
            int row = uniform(0, mTileMap.mMapHeight);
            int col = uniform(0, mTileMap.mMapWidth);

            auto cropType = cropTypes[uniform(0, cropTypes.length)];
            auto crop = new Crop(cropType, row, col);
            // Optionally, add an animation component to the crop
            mScene.AddGameObject(crop);
            
        }

        // Spawn 5 random enemies
        foreach(i; 0 .. 5) {
            int x = uniform(0, SCREEN_WIDTH);
            int y = uniform(0, SCREEN_HEIGHT);
            writeln("Spawning enemy at (", x, ", ", y, ")");

            auto enemyType = enemyTypes[uniform(0, enemyTypes.length)];
            auto enemy = new Enemy(enemyType, x, y); // uses Enemy constructor

            // TODO: Investigate why creating an enemy script causes the SDL window to crash

            // auto scr_enemy = new EnemyScript(enemy, enemy.GetType().GetMobType(), this);  
            // enemy.AddComponent!(ComponentType.SCRIPT)(scr_enemy);
            // Optionally, add an animation component to the enemy

            mScene.AddGameObject(enemy);

            
        }
    }

    void LoadSceneB() {
        mScene = new Scene("sceneB");
        
        // load fonts, music and other resources

        // create game objects

    }

    /// Example of how to create a game object and add components.
    /// TODO: replace this with a game object factory
    GameObject CreateGameObject() {
        GameObject go = new GameObject("goName");
        auto transform = cast(TransformComponent)(go.GetComponent(ComponentType.TRANSFORM));
        transform.SetTransform(0, 0, 60, 256, 0, -96);

        auto col = new CollisionComponent(go, 0, 0, 0, 0);
        go.AddComponent!(ComponentType.COLLISION)(col);
        
        auto tex = new TextureComponent(go, mRenderer, "goNameSprite");
        go.AddComponent!(ComponentType.TEXTURE)(tex);
        
        auto anim = new AnimationComponent(go, mRenderer, mScene.mCamera, "goNameAnimData");
        go.AddComponent!(ComponentType.ANIMATION)(anim);

        auto scr = new ExampleScript(go);
        go.AddComponent!(ComponentType.SCRIPT)(scr);
        
        mScene.AddGameObject(go);

        return go;
    }

    /// Wrapper function for loading and playing a sound with the given name.
    void PlaySound(string soundName) {
        Sound* snd = ResourceManager.LoadSoundResource(soundName~"Sound");
        snd.PlaySound();
    }

    /// Called each frame to check which game objects have overlapping collision boxes and to call the corresponding CollideWith method.
    void CheckCollisions() {
        auto gameObjects = mScene.mSceneTree.GetGameObjects();

        foreach (collidingObj; gameObjects) {
            auto collidingComp = cast(CollisionComponent) collidingObj.GetComponent(ComponentType.COLLISION);
            if (collidingComp is null) continue;

            foreach (collidedObj; gameObjects) {
                if (collidedObj.GetID() == collidingObj.GetID()) continue;

                auto collidedComp = cast(CollisionComponent) collidedObj.GetComponent(ComponentType.COLLISION);
                if (collidedComp is null) continue;

                SDL_FRect box1 = collidingComp.GetHitbox();
                SDL_FRect box2 = collidedComp.GetHitbox();

                // if (SDL_HasRectIntersectionFloat(&box1, &box2)) {
                //     collidingComp.CollideWith(&collidedObj, this);
                // }
            }
        }
    }


    /// Collect keyboard input into the keyInputs member variable based on which keys are currently being pressed this frame.
    void Input() {
        SDL_Event event;
        // Start our event loop
        while (SDL_PollEvent(&event)) {
            // Exit the game on the next frame if SDL_EVENT_QUIT event received
            if (event.type == SDL_EVENT_QUIT) {
                mGameIsRunning = false;
            }
            
            // Handle keyboard events
            // keyInputs = SDL_GetKeyboardState(null);
            InputManager.UpdateInputState();

            // Example of switching scenes based on a key press
            // if (keyInputs[SDL_SCANCODE_C]) { 
            //     if (mScene.mName == "sceneA") {
            //         LoadSceneB();
            //     } else if (mScene.mName == "sceneB") {
            //         LoadSceneA();
            //     }
            // }
        }
    }

    /// Call update methods on all game object components and game object scripts and check for collisions.
    void Update() {
        // Call update methods on object components
        // Modified from BuildingGameEngines/dlang/06_gameobject/full_component_with_factory/gameapplication.d
        import std.traits;
        foreach(compType; EnumMembers!ComponentType) {
            foreach(ref go; mScene.mSceneTree.GetGameObjects()) { 
                if (go !is null) {
                    auto comp = go.GetComponent(compType);
                    if(comp !is null){
                        comp.Update();
                    }
                }
            }
        }

        // Call update methods on object scripts
        foreach(ref go; mScene.mSceneTree.GetGameObjects()) { 
            if (go !is null) {   
                auto scripts = go.GetScripts();
                foreach(ref scr; scripts) {
                    scr.Update(mDeltaTime);
                }
            }
        }

        CheckCollisions();

        // example of how to get inputs
        if (InputManager.IsPressed(SDL_SCANCODE_C)) "pressed c".writeln;

        // Various debugging helper function calls
        // mScene.mSceneTree.GetSceneTreeSize.writeln;
        // mScene.mSceneTree.TreeToString.writeln;
        // mScene.Serialize.writeln;

    }

    /// Render all visual elements of the scene in order, using the painter's algorithm.
    void Render() {
        // Set the render draw color (sky blue background)
        SDL_SetRenderDrawColor(mRenderer,100,190,255,SDL_ALPHA_OPAQUE);

        // Clear the renderer each time we render
        SDL_RenderClear(mRenderer);

        // Example of rendering a background texture. Background should probably be moved to its own game object.
        // SDL_FRect srcRect = SDL_FRect( (mScene.mCamera.x+WORLD_WIDTH/2-SCREEN_WIDTH/2), (-mScene.mCamera.y+WORLD_HEIGHT/2-SCREEN_HEIGHT/2), SCREEN_WIDTH, SCREEN_HEIGHT );
        // SDL_FRect dstRect = SDL_FRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
        // SDL_RenderTexture(mRenderer, mBackgroundTexture, &srcRect, &dstRect);

        mTileMap.Render(mRenderer);

        // Call render methods on object components
        // Modified from BuildingGameEngines/dlang/06_gameobject/full_component_with_factory/gameapplication.d
        import std.traits;
        foreach(compType; EnumMembers!ComponentType) {
            foreach(ref obj; mScene.mSceneTree.GetGameObjects()){
                if (obj !is null) {
                    auto comp = obj.GetComponent(compType);
                    if(comp !is null) {
                        comp.Render();
                    }
                }
            }
        }
        
        // Render GUI elements like text or HUD last so they appear on top

        // Final step is to present what we have copied into video memory
        SDL_RenderPresent(mRenderer);
    }

    /// Advance the game one frame at a time, frame capping to FPS. Each frame is one input-udpate-render iteration.
    void AdvanceFrame() {
        ulong pre_frame_ticks = SDL_GetTicks();
        SDL_SetWindowTitle(mWindow, ("Frames per second: " ~ mFps.to!string).toStringz);

        Input();
        Update();
        Render();

        ulong post_frame_ticks = SDL_GetTicks();

        int frameMs = cast(int)(post_frame_ticks - pre_frame_ticks);
        int msToSleep = MS_PER_FRAME - frameMs;
        if (msToSleep > 0) SDL_Delay(msToSleep);

        ulong post_frame_ticks_with_sleep = SDL_GetTicks();
        int totalFrameMs = cast(int)(post_frame_ticks_with_sleep - pre_frame_ticks);
        float frameTime = cast(float)(totalFrameMs) / 1000.0f;

        mDeltaTime = cast(float)(post_frame_ticks_with_sleep - pre_frame_ticks) / 1000.0f;

        

        mFps = cast(int)( 1.0 / frameTime);
    }
    // DEBUG
    // void PrintEnemyDebug()
    // {
    //     writeln("\n--- Enemy Debug ---");

    //     auto entities = mScene.mSceneTree.GetGameObjects();
    //     size_t enemyCount = 0;

    //     foreach (e; entities)
    //     {
    //         // however you check if something is an enemy
    //         if (auto enemy = cast(Enemy)e)
    //         {
    //             enemyCount++;
    //             writeln("Enemy: ", enemy.GetType().GetName(),
    //                     " | HP=", enemy.GetHealth(),
    //                     " | Pos=(", enemy.GetX(), ", ",
    //                                 enemy.GetY(), ")");
    //         }
    //     }

    //     if (enemyCount == 0)
    //         writeln("No enemies currently spawned!");

    //     writeln("-------------------\n");
    // }

    /// Main application loop
    void RunLoop() {
        while(mGameIsRunning){
            AdvanceFrame();	
        }
    }
}
>>>>>>> 75b2a925e19ed0f0160fbbbc0808b67de58e5499:PSET/Game/source/gameapplication.d
