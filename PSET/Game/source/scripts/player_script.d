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
import scenes.menu;
import component;
import components;
import engine_config;
import scripts.tool_script;
import tools.tool;
import tools.tooltype;
import enemies.enemy;
import enemies.enemytype;
import crops.crop;
import crops.croptype;
import ui_element;

import goal_indicator;

interface ICommand {
    void Execute();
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
    GameObject mPicked;
    RotationHelper mRotationHelper;

    private float mStoreCooldown = 20;
    private float mStoreTimer = -1;

    Scene mScene;

    this(GameObject player, PlayerScript playerScript, RotationHelper rotationHelper, Scene scene) {
        mPlayer = player;
        mPlayerScript = playerScript;
        mUseToolCommand = cast(ToolUseCommand) playerScript.mToolCommand;
        mRotationHelper = rotationHelper;
        mScene = scene;
    }

    void ResetHolding() {
        mPicked = null;
        mPlayerScript.mPickupable = null;
        mStoreTimer = -1;
    }

    void UpdateStoreTimer() {
        if (mStoreTimer > 0) {
            mStoreTimer--;
            return;
        }
        if (mStoreTimer == 0) {
            if (mPicked !is null) {
                string typeName = mPicked.GetType();
                // mPlayerScript.mInventory[typeName] += 1;
                mPlayerScript.CollectCrop(typeName);
                writeln(mPlayerScript.mInventory);
                mScene.RemoveGameObject(mPicked.GetID());
            }
            ResetHolding();
        }
    }

    override void Execute() {
        if (mStoreTimer != -1) return;
        if (mPicked is null) {
            auto picked = mPlayerScript.mPickupable;
            if (picked !is null) {
                mPicked = picked;
                auto fullGrownCrop = cast(FullGrownCrop) mPicked;
                if (fullGrownCrop !is null) {
                    mStoreTimer = mStoreCooldown;
                    mPlayerScript.mPickupable = null;
                }
            }
            return;
        }
        auto picked = mPicked;
        auto pickedTrans = cast(TransformComponent) picked.GetComponent(ComponentType.TRANSFORM);
        auto pickedAnim = cast(AnimationComponent) picked.GetComponent(ComponentType.ANIMATION);
        pickedAnim.willRender = true;
        pickedAnim.mFrameInSequence = 0;
        pickedTrans.RotateTo(0);
        ResetHolding();
    }

    void UpdateToolPosition() {
        if (mPicked is null) return;
        TransformComponent sTransform = cast(TransformComponent) mPlayer.GetComponent(ComponentType.TRANSFORM);
        TransformComponent tTransform = cast(TransformComponent) mPicked.GetComponent(ComponentType.TRANSFORM);
        auto offset = mRotationHelper.ForwardOffset();
        tTransform.SetPosition(sTransform.mRectangle.x + offset[0], sTransform.mRectangle.y + offset[1]);
        tTransform.RotateTo((mRotationHelper.mRotation > 90 && mRotationHelper.mRotation < 270) ? mRotationHelper.mRotation + 180 : -mRotationHelper.mRotation);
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
    AnimationHelper mAnimHelper;
    PickUpCommand mPickupCommand;

    this(GameObject player, AnimationHelper animHelper, PickUpCommand pickUpCommand) {
        mPlayer = player;
        mAnimHelper = animHelper;
        mPickupCommand = pickUpCommand;
    }

    override void Execute() {
        auto useable = mPickupCommand.mPicked;
        if (useable is null) return;

        foreach (toolS; useable.GetScripts()) {
            auto toolScript = cast(ToolScript)toolS;
            if (toolScript !is null) {
                toolScript.UseTool();
                auto tool = cast(Tool) useable;
                if (tool is null) return;
                auto type = tool.GetToolType(); 
                auto name = type.GetName();
                mAnimHelper.PlayToolAnimation(name);
                break;
            }
        }
    }
}

class OpenMenuCommand : ICommand {
    GameObject mPlayer;
    Scene mScene;

    this(GameObject player, Scene scene) {
        mPlayer = player;
        mScene = scene;
    }

    override void Execute() {
        GotoMenu(mScene.mGameApp);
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

    void ClampPosition(float mapWidth, float mapHeight) {
        TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        auto collisionBox = (cast(CollisionComponent)mOwner.GetComponent(ComponentType.COLLISION)).GetHitbox;

        float camXBound = mapWidth/2;
        float camYBound = mapHeight/2;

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


    float[] ForwardOffset(float distance = 64) {
        float rad = mRotation * (PI / 180.0);
        float dx = cos(rad) * distance;
        float dy = sin(rad) * distance;
        return [dx*.6, dy*.6];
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
    GameObject mOwner;
    MovementHelper mMovementHelper;
    RotationHelper mRotationHelper;
    PickUpCommand mPickupComm;

    int mToolCooldown = 0;
    string mPendingToolAnim;

    this(GameObject owner, MovementHelper movementHelper, RotationHelper rotationHelper, PickUpCommand pickupCommand) {
        mOwner = owner;
        mMovementHelper = movementHelper;
        mRotationHelper = rotationHelper;
        mPickupComm = pickupCommand;
    }

    void PlayToolAnimation(string toolName) {
        auto tool = cast (Tool )mPickupComm.mPicked;
        if (tool is null) return;

        AnimationComponent anim = cast(AnimationComponent)mOwner.GetComponent(ComponentType.ANIMATION);
        if (anim is null) return;

        float rot = mRotationHelper.mRotation;
        string direction;
        SDL_FlipMode flip = SDL_FLIP_NONE;

        if (rot >= 315 || rot < 45) direction = "side";
        else if (rot >= 45 && rot < 135) direction = "up";
        else if (rot >= 135 && rot < 225) {
            direction = "side";
            flip = SDL_FLIP_HORIZONTAL;
        } else direction = "down";

        anim.SetFlipMode(flip);

        mPendingToolAnim = toolName ~ "_" ~ direction;
        mToolCooldown = 10;

        anim.PlayAnimSequence(mPendingToolAnim);

        if(mPickupComm.mPicked !is null){
            AnimationComponent an = cast(AnimationComponent)mPickupComm.mPicked.GetComponent(ComponentType.ANIMATION);
            an.willRender = false;
        }
    }

    void Update() {
        AnimationComponent anim = cast(AnimationComponent)mOwner.GetComponent(ComponentType.ANIMATION);
        if (anim is null) return;

        if (mToolCooldown > 0) {
            mToolCooldown--;
            return;
        }

        float velX = mMovementHelper.mVelX;
        float velY = mMovementHelper.mVelY;
        float speed = sqrt(velX * velX + velY * velY);

        float rot = mRotationHelper.mRotation;
        string newAnim;
        SDL_FlipMode flip = SDL_FLIP_NONE;

        bool isMoving = speed > 1;

        if (rot >= 315 || rot < 45) {
            newAnim = isMoving ? "walk_side" : "idle_side";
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
        
        if(mPickupComm.mPicked !is null){
            AnimationComponent an = cast(AnimationComponent)mPickupComm.mPicked.GetComponent(ComponentType.ANIMATION);
            an.willRender = true;
            an.SetFlipMode(flip);
        }
    }
}

class PlayerInputHandler {
    private PlayerScript mPlayer;

    private float mToolUseCoolDown = 20; 
    private float mToolUseTimer = 0;

    private float mToolGrabCooldown = 20; 
    private float mToolGrabTimer = 0;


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
        
        if (InputManager.MouseIsClicked() && mToolUseTimer <= 0) {
            commands ~= mPlayer.mToolCommand;
            mToolUseTimer = mToolUseCoolDown;
        }
        if (InputManager.IsPressed(SDL_SCANCODE_ESCAPE)) {
            commands ~= mPlayer.mOpenMenuCommand;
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

    ICommand mToolCommand;

    ICommand mPickUpCommand;

    ICommand mOpenMenuCommand;

    PlayerInputHandler mInputHandler;
    MovementHelper mMovementHelper;
    RotationHelper mRotationHelper;
    AnimationHelper mAnimationHelper;

    GameObject mPickupable = null;

    private int mHealth = 1000;
    private int mMaxHealth = 1000;
    private int mDamageCooldown = 0;
    private int mDamageCooldownLength = 60;

    int[string] mInventory;
    GoalIndicator[] mGoalIndicators;

    UIPopup mDeathPopup;
    UIPopup mLevelCompletePopup;

    bool mIsDead;
    int mDeathTimer = 120;

    Scene mScene;

    this(GameObject owner, Scene scene) {
        super(owner);

        mInputHandler = new PlayerInputHandler(this);

        mMoveUp = new MoveCommand(owner, 0, 1);
        mMoveDown = new MoveCommand(owner, 0, -1);
        mMoveLeft = new MoveCommand(owner, -1, 0);
        mMoveRight = new MoveCommand(owner, 1, 0);
        mMovementHelper = new MovementHelper(owner, 2, 8, .8);

        mRotateLeft = new RotateCommand(owner, -1);
        mRotateRight = new RotateCommand(owner, 1);
        mRotationHelper = new RotationHelper(owner, 2, 8, .6);

        mPickUpCommand = new PickUpCommand(mOwner, this, mRotationHelper, scene);

        mAnimationHelper = new AnimationHelper(owner, mMovementHelper, mRotationHelper, cast(PickUpCommand)mPickUpCommand);
        mToolCommand = new ToolUseCommand(mOwner, mAnimationHelper, cast(PickUpCommand)mPickUpCommand);
        mOpenMenuCommand = new OpenMenuCommand(mOwner, scene);

        mScene = scene;
    }
    override void Update(float deltaTime) {
        if (mIsDead) {
            mDeathTimer--;
            if (mDeathTimer <= 0) {
                GotoMenu(mScene.mGameApp);
            }
            return;
        }
        if ((cast(PickUpCommand) mPickUpCommand).mPicked !is null){
            (cast(PickUpCommand) mPickUpCommand).UpdateToolPosition();
            (cast(PickUpCommand) mPickUpCommand).UpdateStoreTimer();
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

            PickUpCommand grab = cast(PickUpCommand) command;
            if (grab !is null) {
                grab.Execute();
            }
            ToolUseCommand tool = cast(ToolUseCommand) command;
            if (tool !is null){
                tool.Execute();
            }
            OpenMenuCommand menuCmd = cast(OpenMenuCommand) command;
            if (menuCmd !is null){
                menuCmd.Execute();
            }

        }

        mMovementHelper.Move(inputX, inputY, deltaTime);
        mMovementHelper.ClampPosition(MAP_WIDTH*TILE_WIDTH, MAP_HEIGHT*TILE_HEIGHT);

        mRotationHelper.SnapToDirection(inputX, inputY);
        mAnimationHelper.Update();
        mRotationHelper.ApplyToTransform();

        if (mPickupable !is null) {
            CheckToolContinuedCollision();
        }

        if (mDamageCooldown > 0) mDamageCooldown--;
    }


    void OnCollision(GameObject* other) {
        if (other is null) return;

        auto enemyPtr = cast(Enemy*) other;
        if (enemyPtr !is null && enemyPtr.GetType() == "enemy" && mDamageCooldown <= 0 &&
                (enemyPtr.GetEnemyType.GetMobType == MobType.Hostile || enemyPtr.GetEnemyType.GetMobType == MobType.Bothersome) ) {
            TakeDamage(100);
            return;
        }
        if (enemyPtr !is null && enemyPtr.GetType() == "enemy") return;
        if (other.GetType() == "block" ||other.GetType() == "invis") return;
        mPickupable = *other;
    }

    void CheckToolContinuedCollision(){
        auto playerComp = cast(CollisionComponent) mOwner.GetComponent(ComponentType.COLLISION);
        auto toolComp = cast(CollisionComponent) mPickupable.GetComponent(ComponentType.COLLISION);

        if (playerComp !is null && toolComp !is null) {
            SDL_FRect playerBox = playerComp.GetHitbox();
            SDL_FRect toolBox = toolComp.GetHitbox();

            if (!SDL_HasRectIntersectionFloat(&playerBox, &toolBox)) {
                mPickupable = null;
            }
        } else {
            mPickupable = null;
        }
    }

    void CollectCrop(string cropName) {
        mInventory[cropName] += 1;
        
        bool metLevelRequirements = true;

        foreach(goalInd; mGoalIndicators) {
            if (goalInd.mCropName == cropName)
                goalInd.IncrementCurrentYield();
        }
    }

    /// Reduces player health
    void TakeDamage(int dmg) {
        mHealth -= dmg;
        mDamageCooldown = mDamageCooldownLength;
        if (mHealth <= 0) {
            mHealth = 0;
            OnDeath();
        }
    }

    /// Called when player dies
    private void OnDeath() {
        writeln("Player died!");
        // TODO: respawn, end game, or trigger UI
        mDeathPopup.Display();
        mIsDead = true;
    }

    /// Get current health
    int GetHealth() { return mHealth; }

    /// Get max health
    int GetMaxHealth() { return mMaxHealth; }

}