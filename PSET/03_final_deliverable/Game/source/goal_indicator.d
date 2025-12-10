/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module goal_indicator;

import ui_element;
import scene;
import resourcemanager;

import bindbc.sdl;

import std.stdio, std.conv;

class GoalIndicator {
    string mCropName;

    UIElement mCropIcon;
    UIElement mYieldLabel;

    int mCurrentYield;
    int mRequiredYield;

    this(SDL_Renderer* renderer, Scene s, SDL_FRect screenRect, string cropName, SDL_FRect cropRectInBmp, int requiredYield) {
        mCropName = cropName;
        mRequiredYield = requiredYield;
        mCurrentYield = 0;

        string yieldText = mCurrentYield.to!string~"/"~mRequiredYield.to!string;

        // screen space rect to display crop icon
        SDL_FRect cropIconRect = screenRect;
        // screen space rect to display yield label
        SDL_FRect yieldLabelRect = screenRect;
        yieldLabelRect.x += 56;
        yieldLabelRect.w = 24*yieldText.length;

        // create crop icon
        mCropIcon = new UIElement(renderer, SDL_Color(0, 0, 0, 0), cropIconRect);
        mCropIcon.SetUIElementTexture(cropName~"Sprite", cropRectInBmp);
        s.mUIElements ~= mCropIcon;

        // create yield label
        mYieldLabel = new UIElement(renderer, SDL_Color(0, 0, 0, 0), yieldLabelRect);
        mYieldLabel.SetUIElementText(yieldText, SDL_Color(255, 255, 255, 255), ResourceManager.LoadFontResource("scoreFont", 36), yieldLabelRect );
        s.mUIElements ~= mYieldLabel;
    }

    void SetCurrentYield(int currentYield) {
        mCurrentYield = currentYield;
        string yieldText = mCurrentYield.to!string~"/"~mRequiredYield.to!string;

        // if current yield >= required yield, make text green
        SDL_Color cyColor = SDL_Color(255, 255, 255, 255);
        if (mCurrentYield >= mRequiredYield)
            cyColor = SDL_Color(100, 200, 100, 255);

        mYieldLabel.SetUIElementText(yieldText, cyColor, ResourceManager.LoadFontResource("scoreFont", 36), mYieldLabel.mScreenRect );
    }

    void IncrementCurrentYield() {
        if (mCurrentYield < mRequiredYield)
            SetCurrentYield(mCurrentYield+1);
    }

    bool MetRequiredYield() {
        return mCurrentYield == mRequiredYield;
    }
}