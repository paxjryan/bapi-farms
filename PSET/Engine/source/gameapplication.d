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
import engine_config;
import centeredRect;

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

    /// The active scene being played
    Scene mScene;

    /// True number of FPS, calculated based on how long the previous frame took to run
    int mFps = 0;

    /// Global deltaTime value for frame-independent movement (approx)
    float mDeltaTime = 0.0;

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
    }

    /// Destructor
    ~this() {
        // Destroy our renderer
        SDL_DestroyRenderer(mRenderer);
        // Destroy our window
        SDL_DestroyWindow(mWindow);
    }

    void SetActiveScene(Scene scene) {
        mScene = scene;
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


    /// Collect keyboard and mouse input by calling the InputManager's update function.
    void Input() {
        SDL_Event event;
        // Start our event loop
        while (SDL_PollEvent(&event)) {
            // Exit the game on the next frame if SDL_EVENT_QUIT event received
            if (event.type == SDL_EVENT_QUIT) {
                mGameIsRunning = false;
            }
            
            // Handle keyboard events
            InputManager.UpdateInputState();

            // Handle UI click events
            if (InputManager.MouseIsClicked) {
                foreach(elt; mScene.mUIElements) {
                    SDL_FPoint mouseCoords = InputManager.GetMouseCoords;
                    if (SDL_PointInRectFloat(&mouseCoords, &elt.mScreenRect)) {
                        elt.OnClick(&this);
                    }
                }
            }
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

        // Various debugging helper function calls
        // mScene.mSceneTree.GetSceneTreeSize.writeln;
        // mScene.mSceneTree.TreeToString.writeln;
        // mScene.Serialize.writeln;
    }

    /// Render all visual elements of the scene in order, using the painter's algorithm.
    void Render() {
        // Set the render draw color (dark brown dirt background)
        SDL_SetRenderDrawColor(mRenderer,110,73,41,SDL_ALPHA_OPAQUE);

        // Clear the renderer each time we render
        SDL_RenderClear(mRenderer);

        // Example of rendering a background texture. Background should probably be moved to its own game object.
        // SDL_FRect srcRect = SDL_FRect( (mScene.mCamera.x+WORLD_WIDTH/2-SCREEN_WIDTH/2), (-mScene.mCamera.y+WORLD_HEIGHT/2-SCREEN_HEIGHT/2), SCREEN_WIDTH, SCREEN_HEIGHT );
        // SDL_FRect dstRect = SDL_FRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
        // SDL_RenderTexture(mRenderer, mBackgroundTexture, &srcRect, &dstRect);

        if (mScene.mTileMap !is null)
            mScene.mTileMap.Render(mRenderer);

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
        foreach(elt; mScene.mUIElements) {
            elt.Render();
        }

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

    /// Main application loop
    void RunLoop() {
        while(mGameIsRunning){
            AdvanceFrame();	
        }
    }
}