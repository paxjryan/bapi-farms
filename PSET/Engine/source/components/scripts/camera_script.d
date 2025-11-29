module components.scripts.camera_script;

import std.stdio, std.math;

import bindbc.sdl;

import gameapplication, gameobject, inputmanager;
import scene;
import component;
import components;
import camera;

class CameraFollowScript : ScriptComponent {
    private Camera* mCamera;
    private GameObject mTarget;

    this(GameObject owner, Camera* camera, GameObject target) {
        super(owner);
        mCamera = camera;
        mTarget = target;
    }

    override void Update(GameApplication* app) {
        if (mTarget is null || mCamera is null) return;

        auto targetTransform = cast(TransformComponent) mTarget.GetComponent(ComponentType.TRANSFORM);
        if (targetTransform is null) return;
        
        writeln("HERE");
        mCamera.SetCameraX(targetTransform.mRectangle.x);
        mCamera.SetCameraY(targetTransform.mRectangle.y);
    }
}
