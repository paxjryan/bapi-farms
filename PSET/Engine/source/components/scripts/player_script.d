/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module components.scripts.player_script;

import std.stdio, std.math;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
import scene;
import component;
import components;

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

class RotateCommand : ICommand {
    float mDr;

    this(GameObject player, float dr) {
        mDr = dr;
    }

    override void Execute() {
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

    void Move(float inputX, float inputY) {
        float magnitude = sqrt(inputX*inputX + inputY*inputY);
        if (magnitude > 0) {
            inputX = inputX / magnitude * mAccel;
            inputY = inputY / magnitude * mAccel;
        }

        mVelX = (mVelX + inputX) * mDrag;
        mVelY = (mVelY + inputY) * mDrag;

        float speed = sqrt(mVelX*mVelX + mVelY*mVelY);
        if (speed > mMaxSpeed) {
            mVelX = mVelX / speed * mMaxSpeed;
            mVelY = mVelY / speed * mMaxSpeed;
        }

        auto transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        transform.SetPosition(transform.mRectangle.x + mVelX, transform.mRectangle.y + mVelY);
    }

    void ClampPosition(float worldWidth, float worldHeight, float screenWidth, float screenHeight) {
        auto transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);

        float camXBound = worldWidth/2 - screenWidth/2;
        float camYBound = worldHeight/2 - screenHeight/2;

        float x = transform.mRectangle.x;
        float y = transform.mRectangle.y;

        if (x < -camXBound) x = -camXBound;
        else if (x > camXBound) x = camXBound;

        if (y < -camYBound) y = -camYBound;
        else if (y > camYBound) y = camYBound;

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

    void Rotate(float input) {
        mVelRotation += input * mAccelRotation;

        mVelRotation *= mDragRotation;

        if (mVelRotation > mMaxRotationSpeed){
            mVelRotation = mMaxRotationSpeed;
        }
        else if (mVelRotation < -mMaxRotationSpeed){
            mVelRotation = -mMaxRotationSpeed;
        }

        auto transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        if (transform !is null)
            transform.RotateBy(mVelRotation);
    }
}

class PlayerInputHandler {
    private PlayerScript mPlayer;

    this(PlayerScript player) {
        mPlayer = player;
    }

    ICommand[] HandleInput() {
        InputManager.UpdateInputState();

        ICommand[] commands;

        if (InputManager.IsPressed(SDL_SCANCODE_W)) commands ~= mPlayer.mMoveUp;
        if (InputManager.IsPressed(SDL_SCANCODE_S)) commands ~= mPlayer.mMoveDown;
        if (InputManager.IsPressed(SDL_SCANCODE_A)) commands ~= mPlayer.mMoveLeft;
        if (InputManager.IsPressed(SDL_SCANCODE_D)) commands ~= mPlayer.mMoveRight;
        if (InputManager.IsPressed(SDL_SCANCODE_LEFT)) commands ~= mPlayer.mRotateLeft;
        if (InputManager.IsPressed(SDL_SCANCODE_RIGHT)) commands ~= mPlayer.mRotateRight;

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

    PlayerInputHandler mInputHandler;
    MovementHelper mMovementHelper;
    RotationHelper mRotationHelper;

    this(GameObject owner) {
        super(owner);

        mMoveUp = new MoveCommand(owner, 0, 1);
        mMoveDown = new MoveCommand(owner, 0, -1);
        mMoveLeft = new MoveCommand(owner, -1, 0);
        mMoveRight = new MoveCommand(owner, 1, 0);

        mRotateLeft = new RotateCommand(owner, -1);
        mRotateRight = new RotateCommand(owner, 1);

        mInputHandler = new PlayerInputHandler(this);
        mMovementHelper = new MovementHelper(owner, 2, 12, .8);
        mRotationHelper = new RotationHelper(owner, 2, 8, .6);
    }

    override void Update(GameApplication* app) {
        float inputX = 0;
        float inputY = 0;
        float rotationInput = 0;

        ICommand[] commands = mInputHandler.HandleInput();
        foreach(command; commands) {
            auto move = cast(MoveCommand) command;
            if (move !is null) {
                inputX += move.mDx;
                inputY += move.mDy;
            }

            auto rotate = cast(RotateCommand) command;
            if (rotate !is null) {
                rotationInput += rotate.mDr;
            }
        }

        mMovementHelper.Move(inputX, inputY);
        mMovementHelper.ClampPosition(WORLD_WIDTH, WORLD_HEIGHT, SCREEN_WIDTH, SCREEN_HEIGHT);
        mRotationHelper.Rotate(rotationInput);
    }
}
