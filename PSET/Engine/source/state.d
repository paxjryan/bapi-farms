/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module state;

import gameapplication, gameobject, component, components;
import camera;
import std.stdio;
import bindbc.sdl;

enum State { IDLE, NECK_EXTEND, NECK_CONTRACT }

abstract class IState {
	GameObject mOwner;
	string mAnimationName;
    State mStateName;

	void Input() { }
	void Update() { }
}

class StateIdle : IState {
	this(GameObject owner, ExampleScript ownerScript) {
		mOwner = owner;
        mOwnerScript = ownerScript;
        mAnimationName = "idle";
        mStateName = State.IDLE;
	}

	override void Input() { }
	override void Update() {
		if (mOwner is null) {
			return;
		}

        // e.g. update position and rotation
        // TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
        // transform.MovePosition(mOwnerScript.mXSpeed, mOwnerScript.mYSpeed);
        // transform.RotateBy(2 * mOwnerScript.mRotateDirection);

        auto anim = cast(AnimationComponent)mOwner.GetComponent(ComponentType.ANIMATION);
        anim.PlayAnimSequence(mAnimationName);
    }

    private:
    ExampleScript mOwnerScript;
}