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
    /// Texture containing the ui element sprite to be rendered (if any)
    SDL_Texture* mTexture;
    /// Reference to camera
    SDL_Color mBackgroundColor;
    /// Position (in screen space) and dimensions of UI element
    SDL_FRect mRect;

    /// Constructor (UI element with bmp image)
    this(SDL_Renderer* renderer, string resourceName, SDL_Color backgroundColor, SDL_FRect screenRect) {
        mTexture = ResourceManager.LoadTextureResource(resourceName, renderer);
        mBackgroundColor = backgroundColor;
        mRect = screenRect;
    }

    /// Constructor (no bmp image, background is solid color)
    this(SDL_Renderer* renderer, SDL_Color backgroundColor, SDL_FRect screenRect) {
        mTexture = null;
        mBackgroundColor = backgroundColor;
        mRect = screenRect;
    }

    /// Render the UI element using its position and dimensions
    void Render(SDL_Renderer* renderer) {
        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(renderer, mBackgroundColor.r, mBackgroundColor.g, mBackgroundColor.b, mBackgroundColor.a);

        // mRect is already in screen space; render solid background rectangle
        SDL_RenderFillRect(renderer, &mRect);

        if (mTexture) {
            SDL_FRect srcRect = SDL_FRect(0, 0, 240, 240);
            SDL_RenderTexture(renderer, mTexture, &srcRect, &mRect);
        }
    }
}