/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scripts.player_script;

import std.stdio, std.math;
import std.process;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
import scene;
import component;
import components;
import engine_config;
import scripts.planting_script;

interface ICommand {
    void Execute();
}

class TileEditCommand : ICommand {
    // Static variable to track if tile editor is already running
    static Pid sTileEditorPid;
    static bool sIsEditorRunning = false;

    override void Execute() {
        // Check if tile editor is already running
        if (sIsEditorRunning) {
            // Check if the process is still alive
            version(Windows) {
                // On Windows, check if process is still running
                import core.sys.windows.windows;
                import core.sys.windows.process;
                DWORD exitCode;
                HANDLE hProcess = OpenProcess(PROCESS_QUERY_INFORMATION, false, cast(DWORD)sTileEditorPid.processID);
                if (hProcess != null) {
                    if (GetExitCodeProcess(hProcess, &exitCode) != 0) {
                        if (exitCode == STILL_ACTIVE) {
                            CloseHandle(hProcess);
                            writeln("Tile editor is already running");
                            return;
                        }
                    }
                    CloseHandle(hProcess);
                }
                // Process has ended or doesn't exist, allow new one to spawn
                sIsEditorRunning = false;
            } else {
                // On Unix, send signal 0 to check if process exists
                import core.sys.posix.signal;
                import core.sys.posix.sys.types;
                // Access the underlying process ID from the Pid struct
                pid_t pid = cast(pid_t)sTileEditorPid.processID;
                if (kill(pid, 0) == 0) {
                    writeln("Tile editor is already running");
                    return;
                }
                // Process has ended (errno == ESRCH) or doesn't exist, allow new one to spawn
                sIsEditorRunning = false;
            }
        }
        
        writeln("TileEditCommand executing");
        
        // Use venv Python interpreter to run tile_editor.py
        // This ensures PyQt6 and other dependencies from the venv are used
        import std.file : exists, getcwd;
        import std.path : buildPath;
        import std.process : spawnProcess;
        
        // Build paths relative to current working directory (Game/)
        string cwd = getcwd();
        string engineDir = buildPath(cwd, "..", "Engine");
        
        // Build venv Python path (platform-specific)
        string venvPython;
        version(Windows) {
            venvPython = buildPath(engineDir, "venv", "Scripts", "python.exe");
        } else {
            venvPython = buildPath(engineDir, "venv", "bin", "python");
        }
        
        // tile_editor.py is in Game/ directory, assets are in Game/assets/
        string tileEditorPath = buildPath(cwd, "tile_editor.py");
        string mapFilePath = buildPath(cwd, "assets", "maps", "default_map.json");
        
        // Use venv Python if available, otherwise fall back to system python3
        // No need to change working directory - game already runs from Game/
        if (exists(venvPython)) {
            sTileEditorPid = spawnProcess([venvPython, tileEditorPath, mapFilePath]);
        } else {
            writeln("Warning: venv Python not found at ", venvPython, ", using system python3");
            sTileEditorPid = spawnProcess(["python3", tileEditorPath, mapFilePath]);
        }
        
        sIsEditorRunning = true;
    }
}

class MoveCommand : ICommand {
    float mDx, mDy;

    this(GameObject player, float dx, float dy) {
        mDx = dx;
        mDy = dy;
    }

    override void Execute() {
    }
}

class ToolGrabberCommand : ICommand {
    GameObject mPlayer;
    PlayerScript mPlayerScript;
    ToolUseCommand mUseToolCommand;
    GameApplication* mGameApplication;

    this(GameObject player, PlayerScript playerScript) {
        mPlayer = player;
        mPlayerScript = playerScript;
        mUseToolCommand = cast(ToolUseCommand) playerScript.mToolCommand;
    }

    override void Execute() {
        writeln("1. works so far");
        if (mUseToolCommand.mTool is null) {
            if (mPlayerScript.mCollidingTool !is null) {
                writeln("2. works so far");
                auto tool = mPlayerScript.mCollidingTool;

                mUseToolCommand.mTool = tool;
                writeln("3. works so far");
                // mGameApplication.mScene.RemoveGameObject(tool.GetID());
                writeln("4. works so far");
                // mGameApplication.mScene.AddGameObject(tool, mPlayer.GetID());
            }

            return;
        }
        writeln("not");
        auto tool = mUseToolCommand.mTool;

        auto toolT = cast(TransformComponent) tool.GetComponent(ComponentType.TRANSFORM);

        toolT.RotateTo(0);

        // mGameApplication.mScene.RemoveGameObject(tool.GetID());
        // mGameApplication.mScene.AddGameObject(tool);

        mUseToolCommand.mTool = null;
        mPlayerScript.mCollidingTool = null;

    }
}

class RotateCommand : ICommand {
    float mDr;

    this(GameObject player, float dr) {
        mDr = dr;
    }

    override void Execute() {
    }
}

class ToolUseCommand : ICommand {
    GameObject mPlayer;
    int mGridSize;
    GameObject mTool;
    float targetX = 0;
    float targetY = 0;
    float targetXFloored = 0;
    float targetYFloored = 0;

    this(GameObject player, int gridSize) {
        mPlayer = player;
        mGridSize = gridSize;
    }
    void UpdateToolPosition(){
        if (mTool is null) return;

        TransformComponent transform = cast(TransformComponent) mPlayer.GetComponent(ComponentType.TRANSFORM);
        if (transform is null) return;

        float rad = (-transform.mRotation) * (PI / 180.0);

        double dx = cos(rad) * mGridSize;
        double dy = sin(rad) * mGridSize;

        targetX = transform.mRectangle.x + dx;
        targetY = transform.mRectangle.y + dy;

        targetX = (targetX / mGridSize * mGridSize);
        targetY = (targetY / mGridSize * mGridSize);

        targetXFloored = (floor(targetX / mGridSize) * mGridSize) + mGridSize/2;
        targetYFloored = (floor(targetY / mGridSize) * mGridSize) + mGridSize/2;

        TransformComponent tTransform = cast(TransformComponent) mTool.GetComponent(ComponentType.TRANSFORM);
        TransformComponent sTransform = cast(TransformComponent) mPlayer.GetComponent(ComponentType.TRANSFORM);

        tTransform.SetPosition(targetX, targetY);
        tTransform.RotateTo(sTransform.mRotation);
    }

    override void Execute() {
        foreach (tool; mTool.GetScripts())
        {
            auto toolScript = cast(ToolScript) tool;
            if (toolScript !is null)
            {
                writeln("does it break here?");
                toolScript.UseTool(targetXFloored, targetYFloored);
                writeln("does it break here?");
                break;
            }
        }
    }
}


class MovementHelper {
    private GameObject mOwner;

    float mVelX = 0;
    float mVelY = 0;
    float mAccel;
    float mMaxSpeed;
    float mDrag;

    this(GameObject owner, float accel, float maxSpeed, float drag) {
        mOwner = owner;
        mAccel = accel;
        mMaxSpeed = maxSpeed;
        mDrag = drag;
    }

    void Move(float inputX, float inputY, float deltaTime) {
        float magnitude = sqrt(inputX * inputX + inputY * inputY);
        if (magnitude > 0) {
            inputX = inputX / magnitude * mAccel;
            inputY = inputY / magnitude * mAccel;
        }

        mVelX = (mVelX + inputX) * mDrag;
        mVelY = (mVelY + inputY) * mDrag;

        float speed = sqrt(mVelX * mVelX + mVelY * mVelY);
        if (speed > mMaxSpeed) {
            mVelX = (mVelX / speed) * mMaxSpeed;
            mVelY = (mVelY / speed) * mMaxSpeed;
        }

        TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        transform.SetPosition(
            transform.mRectangle.x + mVelX * deltaTime * 60,
            transform.mRectangle.y + mVelY * deltaTime * 60
        );
    }

    void ClampPosition(float worldWidth, float worldHeight, float screenWidth, float screenHeight) {
        TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);

        float camXBound = worldWidth/2 - screenWidth/2;
        float camYBound = worldHeight/2 - screenHeight/2;

        float x = transform.mRectangle.x;
        float y = transform.mRectangle.y;

        if (x < -camXBound){
            x = -camXBound;
        }
        
        else if(x > camXBound){
            x = camXBound;
        }

        if (y < -camYBound){
            y = -camYBound;
        }
        else if (y > camYBound){
            y = camYBound;
        }

        transform.SetPosition(x, y);
    }
}

class RotationHelper {
    private GameObject mOwner;
    float mVelRotation = 0;
    float mAccelRotation;
    float mMaxRotationSpeed;
    float mDragRotation;

    this(GameObject owner, float accel, float maxSpeed, float drag) {
        mOwner = owner;
        mAccelRotation = accel;
        mMaxRotationSpeed = maxSpeed;
        mDragRotation = drag;
    }

    void Rotate(float input, float deltaTime) {
        mVelRotation += input * mAccelRotation;

        mVelRotation *= mDragRotation;

        if (mVelRotation > mMaxRotationSpeed){
            mVelRotation = mMaxRotationSpeed;
        }
        else if (mVelRotation < -mMaxRotationSpeed){
            mVelRotation = -mMaxRotationSpeed;
        }

        TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        if (transform !is null){
            transform.RotateBy(mVelRotation * deltaTime * 60);
        }
    }
}

class PlayerInputHandler {
    private PlayerScript mPlayer;

    private float mToolUseCoolDown = 20; 
    private float mToolUseTimer = 0;

    private float mToolGrabCooldown = 20; 
    private float mToolGrabTimer = 0;

    private float mTileEditCooldown = 0.5; 
    private float mTileEditTimer = 0;
    private bool mEscapeWasPressed = false;


    this(PlayerScript player) {
        mPlayer = player;
    }

    ICommand[] HandleInput() {
        InputManager.UpdateInputState();

        ICommand[] commands;

        if (mToolUseTimer > 0)
            mToolUseTimer -= 1;
        if (mToolGrabTimer > 0)
            mToolGrabTimer -= 1;

        if (mTileEditTimer > 0)
            mTileEditTimer -= 1;

        if (InputManager.IsPressed(SDL_SCANCODE_W)) commands ~= mPlayer.mMoveUp;
        if (InputManager.IsPressed(SDL_SCANCODE_S)) commands ~= mPlayer.mMoveDown;
        if (InputManager.IsPressed(SDL_SCANCODE_A)) commands ~= mPlayer.mMoveLeft;
        if (InputManager.IsPressed(SDL_SCANCODE_D)) commands ~= mPlayer.mMoveRight;
        if (InputManager.IsPressed(SDL_SCANCODE_LEFT)) commands ~= mPlayer.mRotateLeft;
        if (InputManager.IsPressed(SDL_SCANCODE_RIGHT)) commands ~= mPlayer.mRotateRight;
        if (InputManager.IsPressed(SDL_SCANCODE_E) && mToolGrabTimer <= 0) {
            commands ~= mPlayer.mToolGrabberCommand;
            mToolGrabTimer = mToolGrabCooldown;
        }
        
        // Only trigger tile editor on key press (edge-triggered), not while held
        bool escapeIsPressed = InputManager.IsPressed(SDL_SCANCODE_ESCAPE);
        if (escapeIsPressed && !mEscapeWasPressed && mTileEditTimer <= 0) {
            commands ~= mPlayer.mTileEditCommand;
            mTileEditTimer = mTileEditCooldown;
        }
        mEscapeWasPressed = escapeIsPressed;
        
        if (InputManager.IsPressed(SDL_SCANCODE_SPACE) && mToolUseTimer <= 0) {
            commands ~= mPlayer.mToolCommand;
            mToolUseTimer = mToolUseCoolDown;
        }
        return commands;
    }
}

class PlayerScript : ScriptComponent {  
    ICommand mMoveUp;
    ICommand mMoveDown;
    ICommand mMoveLeft;
    ICommand mMoveRight;

    ICommand mRotateLeft;
    ICommand mRotateRight;

    ICommand mTileEditCommand;

    ICommand mToolCommand;

    ICommand mToolGrabberCommand;

    PlayerInputHandler mInputHandler;
    MovementHelper mMovementHelper;
    RotationHelper mRotationHelper;

    GameObject mCollidingTool = null;

    private int mHealth = 10;

    this(GameObject owner) {
        super(owner);

        mMoveUp = new MoveCommand(owner, 0, 1);
        mMoveDown = new MoveCommand(owner, 0, -1);
        mMoveLeft = new MoveCommand(owner, -1, 0);
        mMoveRight = new MoveCommand(owner, 1, 0);

        mRotateLeft = new RotateCommand(owner, -1);
        mRotateRight = new RotateCommand(owner, 1);
        mTileEditCommand = new TileEditCommand();
        mToolCommand = new ToolUseCommand(mOwner, 64);


        mInputHandler = new PlayerInputHandler(this);
        mMovementHelper = new MovementHelper(owner, 2, 8, .9);
        mRotationHelper = new RotationHelper(owner, 2, 8, .6);
    }

    override void Update(float deltaTime) {
        if ((cast(ToolUseCommand) mToolCommand).mTool !is null){
            (cast(ToolUseCommand) mToolCommand).UpdateToolPosition();
        }
        if (mToolGrabberCommand is null){
            mToolGrabberCommand = new ToolGrabberCommand(mOwner, this);
        }
        float inputX = 0;
        float inputY = 0;
        float rotationInput = 0;

        ICommand[] commands = mInputHandler.HandleInput();
        foreach(command; commands) {
            MoveCommand move = cast(MoveCommand) command;
            if (move !is null) {
                inputX += move.mDx;
                inputY += move.mDy;
            }

            RotateCommand rotate = cast(RotateCommand) command;
            if (rotate !is null) {
                rotationInput += rotate.mDr;
            }

            ToolUseCommand plant = cast(ToolUseCommand) command;
            if (plant !is null && plant.mTool !is null){
                plant.Execute();
            }
            ToolGrabberCommand grab = cast(ToolGrabberCommand) command;
            if (grab !is null) {
                grab.Execute();
            }

            TileEditCommand tileEdit = cast(TileEditCommand) command;
            if (tileEdit !is null){
                tileEdit.Execute();
            }

        }
        mMovementHelper.Move(inputX, inputY, deltaTime);
        mMovementHelper.ClampPosition(WORLD_WIDTH, WORLD_HEIGHT, SCREEN_WIDTH, SCREEN_HEIGHT);
        mRotationHelper.Rotate(rotationInput, deltaTime);
        if (mCollidingTool !is null) {
            CheckToolContinuedCollision();
        }
    }

    void OnCollision(GameObject* other) {
        if (other.GetType == "tool") {
            mCollidingTool = *other;
        }
    }
    void CheckToolContinuedCollision(){
        auto playerComp = cast(CollisionComponent) mOwner.GetComponent(ComponentType.COLLISION);
        auto toolComp = cast(CollisionComponent) mCollidingTool.GetComponent(ComponentType.COLLISION);

        if (playerComp !is null && toolComp !is null) {
            SDL_FRect playerBox = playerComp.GetHitbox();
            SDL_FRect toolBox = toolComp.GetHitbox();

            if (!SDL_HasRectIntersectionFloat(&playerBox, &toolBox)) {
                mCollidingTool = null;
            }
        } else {
            mCollidingTool = null;
        }
    }

    /// Reduces player health
    void TakeDamage(int dmg) {
        mHealth -= dmg;
        if (mHealth <= 0) {
            mHealth = 0;
            OnDeath();
        }
    }

    /// Called when player dies
    private void OnDeath() {
        writeln("Player died!");
        // TODO: respawn, end game, or trigger UI
    }

    /// Get current health
    int GetHealth() { return mHealth; }

}