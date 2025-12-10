module scripts.camera_follow_script;

import std.stdio, std.math, std.algorithm;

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
        Update(0);
    }

    override void Update(float deltaTime) {
        if (mOwner is null || mCamera is null) return;

        auto targetTransform = cast(TransformComponent) mOwner.GetComponent(ComponentType.TRANSFORM);
        if (targetTransform is null) return;

        float playerX = targetTransform.mRectangle.x;
        float playerY = targetTransform.mRectangle.y;

        float halfScreenW = screenDim[0] / 2;
        float halfScreenH = screenDim[1] / 2;
        float worldHalfW = worldDim[0] / 2;
        float worldHalfH = worldDim[1] / 2;

        float cameraX = min(max(playerX, -worldHalfW + halfScreenW), worldHalfW - halfScreenW);
        float cameraY = min(max(playerY, -worldHalfH + halfScreenH + 160), worldHalfH - halfScreenH - 160);

        mCamera.SetCameraX(cameraX);
        mCamera.SetCameraY(cameraY);
    }

}
