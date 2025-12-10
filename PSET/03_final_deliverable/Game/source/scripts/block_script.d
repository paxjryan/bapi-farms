module scripts.block_script;

import std.stdio, std.math, std.algorithm;

import bindbc.sdl;

import gameobject, inputmanager;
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
        if (other.GetType() == "invis" || other.GetType() == "block") return;

        auto ownerColl = cast(CollisionComponent)mOwner.GetComponent(ComponentType.COLLISION);
        auto otherColl = cast(CollisionComponent)other.GetComponent(ComponentType.COLLISION);
        
        if (ownerColl is null || otherColl is null) return;

        auto otherHit = otherColl.GetHitbox();
        auto ownerHit = ownerColl.GetHitbox();

        auto otherTransform = cast(TransformComponent)other.GetComponent(ComponentType.TRANSFORM);
        if (otherTransform is null) return;

        float overlapX = (ownerHit.w / 2 + otherHit.w / 2) - abs(ownerHit.x - otherHit.x);
        float overlapY = (ownerHit.h / 2 + otherHit.h / 2) - abs(ownerHit.y - otherHit.y);

        if (overlapX <= 0 || overlapY <= 0) return;
        if (overlapX < overlapY) {
            if (otherHit.x > ownerHit.x) {
                otherTransform.SetXPosition(otherHit.x + overlapX);
            } else {
                otherTransform.SetXPosition(otherHit.x - overlapX);
            }
        } else {
            if (otherHit.y > ownerHit.y) {
                otherTransform.SetYPosition(otherHit.y + overlapY);
            } else {
                otherTransform.SetYPosition(otherHit.y - overlapY);
            }
        }
    }
}
