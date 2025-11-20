/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.scripts.player_script;

import std.stdio, std.math;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager, tileentity;
import scene;
import state;
import component;
import components;

class PlayerScript : ScriptComponent {
    this(GameObject owner) {
        super(owner);
        // mState = new StateIdle(owner, this);
    }
    
    override void Update(GameApplication* gameApp)
    {
        InputManager.UpdateInputState();

        auto transform = cast(TransformComponent) mOwner.GetComponent(ComponentType.TRANSFORM);

        float deltaX = 0;
        float deltaY = 0;

        if (InputManager.IsPressed(SDL_SCANCODE_W)){
            deltaY += 4;
        }

        if (InputManager.IsPressed(SDL_SCANCODE_S)){
            deltaY -= 4;
        }

        if (InputManager.IsPressed(SDL_SCANCODE_A)){
            deltaX -= 4;
        }

        if (InputManager.IsPressed(SDL_SCANCODE_D)){
            deltaX += 4;
        }

        float x = transform.mRectangle.x + deltaX;
        float y = transform.mRectangle.y + deltaY;

        float camXBound = WORLD_WIDTH / 2 - SCREEN_WIDTH / 2;
        float camYBound = WORLD_HEIGHT / 2 - SCREEN_HEIGHT / 2;

        if (x < -camXBound) x = -camXBound;
        else if (x > camXBound) x = camXBound;

        if (y < -camYBound) y = -camYBound;
        else if (y > camYBound) y = camYBound;

        transform.SetPosition(x, y);
        
        if (InputManager.IsPressed(SDL_SCANCODE_SPACE)){
    
            float tileX = snapToGrid(x + transform.mRectangle.w / 2);
            float tileY = snapToGrid(-(y + 64 + transform.mRectangle.h / 2));

            int gridX = cast(int)(tileX / 64);
            int gridY = cast(int)(tileY / 64);

            auto grass = new TileEntity("grass", EntityType.PLANT, gameApp, gridX, gridY);
            gameApp.mScene.AddGameObject(grass);
        }
    }

    float snapToGrid(float value)
    {
        return floor(value / 64) * 64;
    }

    void SetState(IState s) {
        mState = s;

    }

    // void CollideHandler(GameObject* other, GameApplication* gameApp) {
    //     // Example implementation
    //     // if (other.GetType == "fruit") {
    //     //     // increment score
    //     //     gameApp.RemoveFruit(other.GetID);
    //     //     gameApp.PlaySound("chomp");
    //     //     gameApp.IncrementScore(10);
    //     // }
    // }

    private:
        IState mState;
}