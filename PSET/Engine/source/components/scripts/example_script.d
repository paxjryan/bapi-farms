/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.scripts.example_script;

import std.stdio, std.math;

import bindbc.sdl;

import gameapplication, gameobject;
import scene;
import state;
import component;
import components;

class ExampleScript : ScriptComponent {
    this(GameObject owner) {
        super(owner);
        mState = new StateIdle(owner, this);
    }
    
    override void Update(GameApplication* gameApp) {
        // Example implementation
        // TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);

        // if (gameApp.keyInputs[SDL_SCANCODE_D]) { 
        //     transform.RotateBy(5);
        // }
        
        // if (gameApp.keyInputs[SDL_SCANCODE_A]) { 
        //     transform.RotateBy(-5);
        // }
        
        // if(mState !is null){
        //     mState.Update();
        // }
    }

    void SetState(IState s) {
        mState = s;
    }

    void CollideHandler(GameObject* other, GameApplication* gameApp) {
        // Example implementation
        // if (other.GetType == "fruit") {
        //     // increment score
        //     gameApp.RemoveFruit(other.GetID);
        //     gameApp.PlaySound("chomp");
        //     gameApp.IncrementScore(10);
        // }
    }

    private:
    IState mState;
}