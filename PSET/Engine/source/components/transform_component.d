/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.transform_component;

import bindbc.sdl;

import component;
import gameobject;
import engine_config;
import camera;
import centeredRect;
import std.math;

import std.json;

// Modified from pset 05, part1
/// Represents the size and position of a game object in world space.
class TransformComponent : IComponent {
    /// A CenteredRect representing the dimensions, position and center offset of the object.
    CenteredRect mRectangle;
	alias mRectangle this;
    /// The rotation of the game object in degrees (0 <= mRotation < 360)
    float mRotation = 0.0;

	this(GameObject owner, int _x = 0, int _y = 0, int _w = 0, int _h = 0, int centerXOffset = 0, int centerYOffset = 0) {
		mOwner = owner;
        SetTransform(_x, _y, _w, _h, centerXOffset, centerYOffset);
	}

    /// Sets the dimensions, position and center offset of the object.
    void SetTransform(float x, float y, float w, float h, float centerXOffset = 0, float centerYOffset = 0) {
        SetDimensions(w, h);
        SetPosition(x, y);
        SetCenterOffset(centerXOffset, centerYOffset);
    }

    /// Sets the width and height of the object.
    void SetDimensions(float w, float h) {
        this.w = w;
        this.h = h;
    }

    /// Sets object position to (x, y) in world space.
    void SetPosition(float x, float y) {
        this.x = x; 
        this.y = y;
    }
    
    void SetXPosition(float x) {
        this.x = x; 
    }

    void SetYPosition(float y) {
        this.y = y;
    }

    /// Sets object center to (xOffset, yOffset) (relative to (w/2, h/2) in local coordinates) 
    void SetCenterOffset(float xOffset, float yOffset) {
        this.centerXOffset = xOffset;
        this.centerYOffset = yOffset;
    }

    /// Sets object position to (x+deltaX, y+deltaY)
    void MovePosition(float deltaX, float deltaY) {
        // prevent object from moving out of world bounds
        if (x+deltaX > -WORLD_WIDTH/2+w && x+deltaX < WORLD_WIDTH/2-w) {
            x += deltaX;
        }
        if (y+deltaY > -WORLD_HEIGHT/2+w && y+deltaY < WORLD_HEIGHT/2-w) {
            y += deltaY;
        }
    }

    /// Sets object rotation to current rotation + angle.
    void RotateBy(float angle) {
        mRotation += angle;
        mRotation %= 360;
    }

    /// Sets object rotation to angle.
    void RotateTo(float angle) {
        mRotation = angle;
        mRotation %= 360;
    }

    float GetX() { return x; }
    float GetY() { return y; }

    /// Optional convenience function
    float DistanceTo(float otherX, float otherY) {
        float dx = otherX - x;
        float dy = otherY - y;
        return sqrt(dx*dx + dy*dy);
    }
    
    override void Update() { }
    override void Render() { }

    override JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["type"] = "transform";
        return j;
    }
}