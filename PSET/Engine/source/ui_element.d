/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module ui_element;

import bindbc.sdl;
import resourcemanager;

/// Struct for storing and rendering a UI element (textbox, button, hotbar).
class UIElement {
    /// Reference to gameapplication's renderer, for later adding textures or text to the UI element
    SDL_Renderer* mRenderer;
    /// Background color to draw behind text/texture/etc
    SDL_Color mBackgroundColor;
    /// Position (in screen space) and dimensions of UI element
    SDL_FRect mScreenRect;

    /// Texture containing the ui element sprite to be rendered (if any)
    SDL_Texture* mSpriteTexture;
    /// Positions and dimensions of UI element within mSpriteTexture sprite asset
    SDL_FRect mSpriteRectInSrc;

    /// Texture containing the text to be rendered (if any)
    SDL_Texture* mTextTexture;
    /// Position (in screen space) and dimensions of UI text
    SDL_FRect mTextRect;
    /// Text string
    string mText;
    /// UI text color
    SDL_Color mTextColor;
    /// UI text font
    TTF_Font* mFont;

    /// Delegate to be called when this UI element is mouse clicked by the user
    void function(void* gameApp) mOnClickHandler;

    /// Construct a UI element that is a rectangle with a solid background color. For transparent background rectangle, use backgroundColor with alpha of 0.
    this(SDL_Renderer* renderer, SDL_Color backgroundColor, SDL_FRect screenRect) {
        mRenderer = renderer;
        mBackgroundColor = backgroundColor;
        mScreenRect = screenRect;
    }

    /// Destructor (free textures)
    ~this() {
        SDL_DestroyTexture(mSpriteTexture);
        SDL_DestroyTexture(mTextTexture);
    }

    void SetUIElementTexture(string resourceName, SDL_FRect srcRect) {
        mSpriteTexture = ResourceManager.LoadTextureResource(resourceName, mRenderer);
        /// Ensure texture uses nearest neighbor scaling for pixel-perfect rendering
        if (mSpriteTexture !is null) {
            SDL_SetTextureScaleMode(mSpriteTexture, SDL_SCALEMODE_NEAREST);
        }
        mSpriteRectInSrc = srcRect;
    }

    void SetUIElementText(string text, SDL_Color textColor, TTF_Font* font, SDL_FRect screenTextRect) { 
        mText = text;
        mTextColor = textColor;
        mFont = font;
        mTextRect = screenTextRect;

        // free old surface
        SDL_DestroyTexture(mTextTexture);
        mTextTexture = null;

        // Check if font is valid before attempting to render text
        if (font is null) {
            import std.stdio;
            writeln("warning: Cannot render text, font is null");
            return;
        }

        // create new surface using current score
        import std.algorithm;
        SDL_Surface* surfaceText = TTF_RenderText_Solid(mFont, 
                                                        cast(const char*)mText, 
                                                        mText.length, 
                                                        mTextColor);
        if (surfaceText !is null) {
            mTextTexture = SDL_CreateTextureFromSurface(mRenderer, surfaceText);
            /// Set texture scale mode to nearest neighbor for pixel-perfect rendering
            SDL_SetTextureScaleMode(mTextTexture, SDL_SCALEMODE_NEAREST);
            SDL_DestroySurface(surfaceText);
        }
    }

    /// Render the UI element using its position and dimensions
    void Render() {
        SDL_SetRenderDrawBlendMode(mRenderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(mRenderer, mBackgroundColor.r, mBackgroundColor.g, mBackgroundColor.b, mBackgroundColor.a);

        // mRect is already in screen space; render solid background rectangle
        SDL_RenderFillRect(mRenderer, &mScreenRect);

        if (mSpriteTexture) {
            SDL_RenderTexture(mRenderer, mSpriteTexture, &mSpriteRectInSrc, &mScreenRect);
        }

        if (mTextTexture) {
            import std.stdio;
            SDL_RenderTexture(mRenderer, mTextTexture, null, &mTextRect);
        }
    }

    /// Set the handler to be called when this element is clicked
    void SetOnClickHandler(void function(void*) f) {
        mOnClickHandler = f;
    }

    /// Call the click handler function
    void OnClick(void* gameApp) {
        if (mOnClickHandler !is null) mOnClickHandler(gameApp);
    }
}

class UIButton : UIElement {
    this(SDL_Renderer* renderer, SDL_FRect screenRect, string text, int fontSize, ubyte backgroundOpacity = 0) {
        super(renderer, SDL_Color(0, 0, 0, backgroundOpacity), screenRect);

        SetUIElementText(
            text, 
            SDL_Color(255, 255, 255, 255), 
            ResourceManager.LoadFontResource("scoreFont", fontSize), 
            SDL_FRect(screenRect.x+5, screenRect.y+(fontSize/4), screenRect.w-10, screenRect.h-(fontSize/4))
        );
    }
}

class UIPopup : UIElement {
    string mText;

    this(SDL_Renderer* renderer, SDL_FRect screenRect, string text) {
        super(renderer, SDL_Color(0, 0, 0, 0), screenRect);
        mText = text;
    }

    void Display() {
        mBackgroundColor = SDL_Color(0, 0, 0, 200);
        SetUIElementText(
            mText, 
            SDL_Color(255, 255, 255, 255), 
            ResourceManager.LoadFontResource("scoreFont", 144), 
            SDL_FRect(mScreenRect.x, mScreenRect.y, mScreenRect.w, mScreenRect.h)
        );
    }

    void Hide() {
        mBackgroundColor = SDL_Color(0, 0, 0, 0);
        mTextTexture = null;
    }
}