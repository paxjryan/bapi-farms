/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module ui_element;

import bindbc.sdl;
import centeredRect;


/// Struct for storing and rendering a UI element (textbox, button, hotbar).
struct UIElement {
    /// Texture containing the ui element sprite to be rendered (if any)
    SDL_Texture* mTexture;
    /// Reference to camera
    SDL_Color mBackgroundColor;
    /// Position (in screen space) and dimensions of UI element
    SDL_FRect mRect;

    /// Constructor (UI element with bmp image)
    this(SDL_Renderer* renderer, string filepath, SDL_Color backgroundColor, CenteredRect screenRect) {
        SDL_Surface* image = SDL_LoadBMP(filepath.ptr);
        mTexture = SDL_CreateTextureFromSurface(renderer, image);
        SDL_DestroySurface(image);

        mBackgroundColor = backgroundColor;
        mRect = screenRect;
    }

    /// Constructor (no bmp image, background is solid color)
    this(SDL_Renderer* renderer, SDL_Color backgroundColor, CenteredRect screenRect) {
        mTexture = null;
        mBackgroundColor = backgroundColor;
        mRect = screenRect;
    }

    /// Render the UI element using its position and dimensions
    void Render(SDL_Renderer* renderer) {
        SDL_SetRenderDrawColor(renderer, mBackgroundColor.r, mBackgroundColor.g, mBackgroundColor.b, mBackgroundColor.a);

        // mRect is already in screen space; render solid background rectangle
        SDL_RenderRect(renderer, &mRect);

        // if (mTexture) {
        //     SDL_FRect src = 
        //     SDL_RenderTexture(renderer, mTexture, &srcRect, &mRect);
        // }
    }
}