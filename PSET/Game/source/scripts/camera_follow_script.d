module scripts.camera_follow_script;

import std.stdio, std.math;

import bindbc.sdl;

import gameobject, inputmanager;
import scene;
import component;
import components;
import camera;

class CameraFollowScript : ScriptComponent {
    private Camera* mCamera;
    private GameObject mOwner;

    this(GameObject owner, Camera* camera) {
        super(owner);
        mCamera = camera;
        mOwner = owner;
    }

    override void Update(float deltaTime) {
        if (mOwner is null || mCamera is null) return;

        auto targetTransform = cast(TransformComponent) mOwner.GetComponent(ComponentType.TRANSFORM);
        if (targetTransform is null) return;
        
        mCamera.SetCameraX(targetTransform.mRectangle.x);
        mCamera.SetCameraY(targetTransform.mRectangle.y);
    }
}
