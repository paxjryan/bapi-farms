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
    float[] screenDim;
    float[] worldDim;

    this(GameObject owner, Camera* camera, float[] sDim, float[] wDim) {
        super(owner);
        mCamera = camera;
        mOwner = owner;
        screenDim = sDim;
        worldDim = wDim;
    }

    override void Update(float deltaTime) {
        if (mOwner is null || mCamera is null) return;

        auto targetTransform = cast(TransformComponent) mOwner.GetComponent(ComponentType.TRANSFORM);
        if (targetTransform is null) return;

        float playerX = targetTransform.mRectangle.x;
        float playerY = targetTransform.mRectangle.y;

        float cameraX = mCamera.x;
        float cameraY = mCamera.y;
        float cameraW = mCamera.w;
        float cameraH = mCamera.h;

        if (playerX + cameraW/2 > worldDim[0]) return;
        

        mCamera.SetCameraX(playerX);
        mCamera.SetCameraY(playerY);
    }
}
