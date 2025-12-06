/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module ui_element;

import bindbc.sdl;
import resourcemanager;

/// Struct for storing and rendering a UI element (textbox, button, hotbar).
struct UIElement {
    /// Reference to gameapplication's renderer, for later adding textures or text to the UI element
    SDL_Renderer* mRenderer;
    /// Background color to draw behind text/texture/etc
    SDL_Color mBackgroundColor;
    /// Position (in screen space) and dimensions of UI element
    SDL_FRect mScreenRect;

    /// Texture containing the ui element sprite to be rendered (if any)
    SDL_Texture* mTexture;
    /// Positions and dimensions of UI element within mTexture sprite asset
    SDL_FRect mSrcRect;

    /// Constructor (no bmp image, background is solid color)
    this(SDL_Renderer* renderer, SDL_Color backgroundColor, SDL_FRect screenRect) {
        mRenderer = renderer;
        mBackgroundColor = backgroundColor;
        mScreenRect = screenRect;
    }

    void SetUIElementTexture(string resourceName, SDL_FRect srcRect) {
        mTexture = ResourceManager.LoadTextureResource(resourceName, mRenderer);
        mSrcRect = srcRect;
    }

    void SetUIElementText() { 
        
    }

    /// Render the UI element using its position and dimensions
    void Render(SDL_Renderer* renderer) {
        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(renderer, mBackgroundColor.r, mBackgroundColor.g, mBackgroundColor.b, mBackgroundColor.a);

        // mRect is already in screen space; render solid background rectangle
        SDL_RenderFillRect(renderer, &mScreenRect);

        if (mTexture) {
            SDL_RenderTexture(renderer, mTexture, &mSrcRect, &mScreenRect);
        }
    }
}