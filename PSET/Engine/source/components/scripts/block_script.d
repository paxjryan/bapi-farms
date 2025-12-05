module components.scripts.block_script;


import std.stdio, std.math, std.algorithm;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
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
    override void Update(GameApplication* gameApp) {
    }

    void OnCollision(GameObject* other, GameApplication* app) {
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
