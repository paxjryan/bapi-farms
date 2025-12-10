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
        auto otherTransform = cast(TransformComponent)other.GetComponent(ComponentType.TRANSFORM);
        if (otherTransform is null) return;

        auto ownerColl = cast(CollisionComponent)mOwner.GetComponent(ComponentType.COLLISION);
        auto otherColl = cast(CollisionComponent)other.GetComponent(ComponentType.COLLISION);
        if (ownerColl is null || otherColl is null) return;

        auto ownerHit = ownerColl.GetHitbox();
        auto otherHit = otherColl.GetHitbox();

        "owner hitbox:".writeln;
        ownerHit.writeln;
        "player hitbox:".writeln;
        otherHit.writeln;

        float overlapX = (ownerHit.w / 2 + otherHit.w / 2) - abs(ownerHit.x - otherHit.x);
        float overlapY = (ownerHit.h / 2 + otherHit.h / 2) - abs(ownerHit.y - otherHit.y);

        import std;
        (overlapX.to!string~"x, "~overlapY.to!string~"y").writeln;

        if (overlapX <= overlapY) {
            if (otherHit.x > ownerHit.x) {
                otherTransform.SetXPosition(ownerHit.x + ownerHit.w / 2 + otherHit.w / 2);
            } else {
                otherTransform.SetXPosition(ownerHit.x - ownerHit.w / 2 - otherHit.w / 2);
            }
        } else {
            if (otherHit.y > ownerHit.y) {
                otherTransform.SetYPosition(ownerHit.y + ownerHit.h / 2 + otherHit.h / 2);
            } else {
                otherTransform.SetYPosition(ownerHit.y - ownerHit.h / 2 - otherHit.h / 2);
            }
        }
    }
}
