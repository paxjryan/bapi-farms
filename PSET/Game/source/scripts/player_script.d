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
import scripts.tool_script;
import tools.tool;
import tools.tooltype;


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

class PickUpCommand : ICommand {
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
        if (mUseToolCommand.mTool is null) {
            if (mPlayerScript.mCollidingTool !is null) {
                auto tool = mPlayerScript.mCollidingTool;
                mUseToolCommand.mTool = tool;
            }
            return;
        }
        auto tool = mUseToolCommand.mTool;
        auto toolTrans = cast(TransformComponent) tool.GetComponent(ComponentType.TRANSFORM);

        toolTrans.RotateTo(0);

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
    Tool mTool;
    RotationHelper mRotationHelper;
    AnimationHelper mAnimHelper;

    this(GameObject player, int gridSize, RotationHelper rotationHelper, AnimationHelper animHelper) {
        mPlayer = player;
        mGridSize = gridSize;
        mRotationHelper = rotationHelper;
        mAnimHelper = animHelper;
    }

    void UpdateToolPosition() {
        if (mTool is null) return;

        TransformComponent sTransform = cast(TransformComponent)mPlayer.GetComponent(ComponentType.TRANSFORM);
        TransformComponent tTransform = cast(TransformComponent)mTool.GetComponent(ComponentType.TRANSFORM);

        auto offset = mRotationHelper.ForwardOffset(mGridSize);
        tTransform.SetPosition(sTransform.mRectangle.x + offset[0], sTransform.mRectangle.y + offset[1]);
        tTransform.RotateTo(sTransform.mRotation);
    }

    override void Execute() {
        foreach (tool; mTool.GetScripts()) {
            auto toolScript = cast(ToolScript)tool;
            if (toolScript !is null) {
                toolScript.UseTool();
                // string name = mTool.GetType().GetName();
                // mAnimHelper.PlayToolAnimation(name);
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

    void ClampPosition(float worldWidth, float worldHeight) {
        TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        auto collisionBox = (cast(CollisionComponent)mOwner.GetComponent(ComponentType.COLLISION)).GetHitbox;

        float camXBound = worldWidth/2;
        float camYBound = worldHeight/2;

        float x = collisionBox.x;
        float y = collisionBox.y;

        float w = collisionBox.w;
        float h = collisionBox.h;

        if (x - w/2 < -camXBound){
            x = -camXBound + w/2;
        }
        
        else if(x + w/2 > camXBound){
            x = camXBound - w/2;
        }

        if (y - h/2 < -camYBound){
            y = -camYBound + h/2;
        }
        else if (y + h/2 > camYBound){
            y = camYBound - h/2;
        }

        transform.SetPosition(x, y);
    }
}
class RotationHelper {
    private GameObject mOwner;
    float mRotation = 0;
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

    void SnapToDirection(float dx, float dy) {
        if (abs(dx) < 0.01 && abs(dy) < 0.01) return;

        float angle = atan2(dy, dx) * 180.0 / PI;
        if (angle < 0) angle += 360;

        mRotation = angle;
    }


    float[] ForwardOffset(float distance) {
        float rad = mRotation * (PI / 180.0);
        float dx = cos(rad) * distance;
        float dy = sin(rad) * distance;
        return [dx/2, dy/2];
    }


    void ApplyToTransform() {
        auto transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        if (transform is null) return;

        float cardinalDir = round(mRotation / 90.0) * 90.0;
        if (cardinalDir == 360) cardinalDir = 0;

        float offset = mRotation - cardinalDir;

        if (offset > 180) offset -= 360;
        else if (offset < -180) offset += 360;

        transform.RotateTo(-offset);
    }
}

class AnimationHelper {
    private GameObject mOwner;
    private MovementHelper mMovementHelper;
    private RotationHelper mRotationHelper;

    this(GameObject owner, MovementHelper movementHelper, RotationHelper rotationHelper) {
        mOwner = owner;
        mMovementHelper = movementHelper;
        mRotationHelper = rotationHelper;
    }

    void Update() {
        AnimationComponent anim = cast(AnimationComponent)mOwner.GetComponent(ComponentType.ANIMATION);
        if (anim is null) return;

        float velX = mMovementHelper.mVelX;
        float velY = mMovementHelper.mVelY;
        float speed = sqrt(velX * velX + velY * velY);

        float rot = mRotationHelper.mRotation;

        string newAnim;
        SDL_FlipMode flip = SDL_FLIP_NONE;

        bool isMoving = speed > 1;
        if (rot >= 315 || rot < 45) { 
            newAnim = isMoving ? "walk_side" : "idle_side";
            flip = SDL_FLIP_NONE;
        } else if (rot >= 45 && rot < 135) {
            newAnim = isMoving ? "walk_up" : "idle_up";
        } else if (rot >= 135 && rot < 225) {
            newAnim = isMoving ? "walk_side" : "idle_side";
            flip = SDL_FLIP_HORIZONTAL;
        } else {
            newAnim = isMoving ? "walk_down" : "idle_down";
        }
        anim.SetFlipMode(flip);
        anim.PlayAnimSequence(newAnim);
    }
    void PlayToolAnimation(string toolName) {
        AnimationComponent anim = cast(AnimationComponent)mOwner.GetComponent(ComponentType.ANIMATION);
        if (anim is null) return;

        float rot = mRotationHelper.mRotation;
        string direction;

        if (rot >= 315 || rot < 45) direction = "side";
        else if (rot >= 45 && rot < 135) direction = "up";
        else if (rot >= 135 && rot < 225) direction = "side";
        else direction = "down";

        SDL_FlipMode flip = SDL_FLIP_NONE;
        if ((rot >= 135 && rot < 225)) flip = SDL_FLIP_HORIZONTAL;

        anim.SetFlipMode(flip);
        anim.PlayAnimSequence(toolName ~ "_" ~ direction);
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
            commands ~= mPlayer.mPickUpCommand;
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

    ICommand mPickUpCommand;

    PlayerInputHandler mInputHandler;
    MovementHelper mMovementHelper;
    RotationHelper mRotationHelper;
    AnimationHelper mAnimationHelper;

    Tool mCollidingTool = null;

    private int mHealth = 10;

    GameObject[] inventory;

    this(GameObject owner) {
        super(owner);

        mMoveUp = new MoveCommand(owner, 0, 1);
        mMoveDown = new MoveCommand(owner, 0, -1);
        mMoveLeft = new MoveCommand(owner, -1, 0);
        mMoveRight = new MoveCommand(owner, 1, 0);

        mRotateLeft = new RotateCommand(owner, -1);
        mRotateRight = new RotateCommand(owner, 1);
        mRotationHelper = new RotationHelper(owner, 2, 8, .6);
        mTileEditCommand = new TileEditCommand();
        mToolCommand = new ToolUseCommand(owner, 64, mRotationHelper, mAnimationHelper);

        mInputHandler = new PlayerInputHandler(this);
        mMovementHelper = new MovementHelper(owner, 2, 8, .9);
        mAnimationHelper = new AnimationHelper(owner, mMovementHelper, mRotationHelper);

    }

    override void Update(float deltaTime) {
        if ((cast(ToolUseCommand) mToolCommand).mTool !is null){
            (cast(ToolUseCommand) mToolCommand).UpdateToolPosition();
        }
        if (mPickUpCommand is null){
            mPickUpCommand = new PickUpCommand(mOwner, this);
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
            PickUpCommand grab = cast(PickUpCommand) command;
            if (grab !is null) {
                grab.Execute();
            }

            TileEditCommand tileEdit = cast(TileEditCommand) command;
            if (tileEdit !is null){
                tileEdit.Execute();
            }

        }

        mMovementHelper.Move(inputX, inputY, deltaTime);
        mMovementHelper.ClampPosition(WORLD_WIDTH, WORLD_HEIGHT);

        mRotationHelper.SnapToDirection(inputX, inputY);
        mAnimationHelper.Update();
        mRotationHelper.ApplyToTransform();

        if (mCollidingTool !is null) {
            CheckToolContinuedCollision();
        }
    }


void OnCollision(GameObject* other) {
    if (other is null) return;

    auto toolPtr = cast(Tool*) other;
    if (toolPtr !is null && toolPtr.GetThing() == "tool") {
        mCollidingTool = *toolPtr;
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