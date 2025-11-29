/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module camera;

import bindbc.sdl;
import gameapplication;
import centeredRect;

import std.stdio, std.json;

static struct Camera {
    /// Represents the camera's view into world space. 
    /// It is w units wide, h units high and starts centered at (0,0) in world space.
    /// For now, we assume world scale and camera scale are the same (no zoom).
    SDL_FRect mCameraRect;
    alias mCameraRect this;

    /// Initialize camera rectangle. Typically w = SCREEN_WIDTH and h = SCREEN_HEIGHT.
    /// Params:
    ///     w_ = The width of the camera rectangle
    ///     h_ = The height of the camera rectangle
    this(int w_, int h_) {
        x = 0;
        y = 0;
        w = w_;
        h = h_;
    }

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["cameraRect"] = JSONValue(["x": x, "y": y, "w": w, "h": h]);
        return j;
    }

    /// Move the center of the camera to (x+deltaX, y+deltaY) while keeping it in bounds of the world space.
    void MoveCamera(float deltaX, float deltaY) {
        x += deltaX;
        // float camXBound = WORLD_WIDTH/2-SCREEN_WIDTH/2;
        // if (x < -camXBound) x = -camXBound;
        // else if (x > camXBound) x = camXBound;

        y += deltaY;
        // float camYBound = WORLD_HEIGHT/2-SCREEN_HEIGHT/2;
        // if (y < -camYBound) y = -camYBound;
        // else if (y > camYBound) y = camYBound;
    }
    void SetCameraX(float newX) {
        x = newX;
    }

    void SetCameraY(float newY) {
        y = newY;
    }

    /// Translate a point from world space to camera space.
    SDL_FPoint WorldPointToCamera(SDL_FPoint worldPoint) {
        SDL_FPoint camPoint;
        camPoint.x = worldPoint.x - x;
        camPoint.y = worldPoint.y - y;
        return camPoint;
    }

    /// Translate a point from camera space to screen space.
    SDL_FPoint CameraPointToScreen(SDL_FPoint camPoint) {
        SDL_FPoint screenPoint;
        screenPoint.x = camPoint.x + 0.5*SCREEN_WIDTH;
        screenPoint.y = -camPoint.y + 0.5*SCREEN_HEIGHT;
        return screenPoint;
    }

    /// Translate a point from world space to screen space.
    SDL_FPoint WorldPointToScreen(SDL_FPoint p) {
        return CameraPointToScreen(WorldPointToCamera(p));
    }

    /// Translate a CenteredRect from world space to camera space.
    CenteredRect WorldRectToCamera(CenteredRect worldRect) {
        SDL_FPoint newCenterPoint = WorldPointToCamera(SDL_FPoint(worldRect.x, worldRect.y));

        CenteredRect camRect = worldRect;
        camRect.x = newCenterPoint.x;
        camRect.y = newCenterPoint.y;
        return camRect;
    }

    /// Translate a CenteredRect from camera space to an SDL_FRect in screen space which can easily be rendered.
    SDL_FRect CameraRectToScreen(CenteredRect camRect) {        
        // Transform center point to screen coords
        SDL_FPoint screenCenterPoint = CameraPointToScreen(SDL_FPoint(camRect.x, camRect.y));
        camRect.SetCenter(screenCenterPoint);

        // Re-center rectangle at top left as SDL_FRect
        SDL_FPoint topLeft = camRect.GetTopLeft();
        SDL_FRect screenRect = SDL_FRect(topLeft.x, topLeft.y, camRect.w, camRect.h);

        return screenRect;
    }

    /// Translate a CenteredRect from world space to an SDL_FRect in screen space which can be easily rendered.
    SDL_FRect WorldRectToScreen(CenteredRect worldRect) {
        return CameraRectToScreen(WorldRectToCamera(worldRect));
    }
}