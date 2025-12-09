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

        if (!(playerY + screenDim[1]/2 > worldDim[1]/2) && !(playerY - screenDim[1]/2 < -worldDim[1]/2 + 160)){
            mCamera.SetCameraY(playerY);
        }

        if (!(playerX + screenDim[0]/2 > worldDim[0]/2) && !(playerX - screenDim[0]/2 < -worldDim[0]/2)){
            mCamera.SetCameraX(playerX);
        }
    }
}
