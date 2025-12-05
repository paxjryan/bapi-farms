<<<<<<< HEAD
module scripts.block_script;
=======
module components.scripts.block_script;
>>>>>>> 7285bf7f867d828cb9f8b01b70bdc1297091b72c


import std.stdio, std.math, std.algorithm;

import bindbc.sdl;

<<<<<<< HEAD
import gameobject, inputmanager;
=======
import gameapplication, gameobject, inputmanager;
>>>>>>> 7285bf7f867d828cb9f8b01b70bdc1297091b72c
import scene;
import component;
import components;
import camera;
import centeredRect;

class BlockScript : ScriptComponent {
    TransformComponent mTransform;
    
    this(GameObject owner) {
        super(owner);
        mTransform = cast(TransformComponent)owner.GetComponent(ComponentType.TRANSFORM);
    }
    override void Update(float deltaTime) {
    }

    void OnCollision(GameObject* other) {
        TransformComponent oTransform = cast(TransformComponent)other.GetComponent(ComponentType.TRANSFORM);
        
        if (oTransform is null) return;

        auto oRect = oTransform.mRectangle;
        auto mRect = mTransform.mRectangle;
        float overlapX = (mRect.w / 2 + oRect.w / 2) - abs(mRect.x - oRect.x);
        float overlapY = (mRect.h / 2 + oRect.h / 2) - abs(mRect.y - oRect.y);

        if (overlapX < overlapY)
        {
            if (oRect.x > mRect.x){
                oTransform.SetXPosition(mRect.x + mRect.w/2 + oRect.w/2);
            }
            else{
                oTransform.SetXPosition(mRect.x - mRect.w/2 - oRect.w/2);
            }
        }
        else
        {
            if (oRect.y > mRect.y){
                oTransform.SetYPosition(mRect.y + mRect.h/2 + oRect.h/2);
            }
            else{
                oTransform.SetYPosition(mRect.y - mRect.h/2 - oRect.h/2);
            }
        }
        
    }
}
