/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.collision_component;

import std.stdio, std.conv, std.json;
import bindbc.sdl;

import gameapplication;
import gameobject;
import component;
import components;
import centeredRect;

/// Represents the collision hitbox of each game object.
class CollisionComponent : IComponent {
    this(GameObject owner, int xOffset = 0, int yOffset = 0, int w = 0, int h = 0) { 
        mOwner = owner; 
        mHitbox = SDL_FRect(xOffset, yOffset, w, h);
        mTransformRef = cast(TransformComponent)owner.GetComponent(ComponentType.TRANSFORM);
    }

    /// Returns game object hitbox in world coordinates
    CenteredRect GetHitbox() {
        return CenteredRect(SDL_FRect(mTransformRef.x + x, mTransformRef.y + y, w, h), 0, 0);
    }

    /// Set offset of hitbox from transform component
    void SetHitboxOffset(float xOffset, float yOffset) {
        x = xOffset;
        y = yOffset;
    }

    /// Set hitbox dimensions
    void SetHitboxSize(float w, float h) {
        this.w = w;
        this.h = h;
    }

    /// Set the handler to be called when this object collides with another game object's hitbox
    void SetCollideHandler(void delegate(GameObject*, GameApplication*) f) {
        mCollideHandler = f;
    }

    /// Call the collide handler function
    void CollideWith(GameObject* other, GameApplication* gameApp) {
        if (mCollideHandler !is null) mCollideHandler(other, gameApp);
    }

    override void Update(GameApplication* gameApp) { }
    override void Render() { }
    
    override JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["type"] = "collision";
        return j;
    }

    /// An SDL_FRect representing this game object's hitbox. <strong>N.B.</strong> x and y are offsets <em>relative</em>
    /// to the game object's transform, not world coordinates.
    SDL_FRect mHitbox; 
    alias mHitbox this;

    private:
    TransformComponent mTransformRef;
    void delegate(GameObject* other, GameApplication* gameApp) mCollideHandler;

}