/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module centeredRect;

import bindbc.sdl;

/** 
 *  A wrapper class for an SDL_FRect that represents a rectangle centered on a point. 
 *  <strong>N.B.</strong> x and y represent the <em>center</em> of the rectangle, not the top left. w and h are the width and height.
 */
struct CenteredRect {
    /// SDL_FRect struct for which CenteredRect is an alias. 
    SDL_FRect mRect;
    alias mRect this;

    /// Relative x offset of the rect's center from w/2. For example, if centerXOffset = -10, the point the rectangle is centered
    /// around is 10 units left of the rectangle's geometric center at (w/2, h/2).
    float centerXOffset;
    
    /// Relative y offset of the rect's center from h/2. For example, if centerYOffset = -10, the point the rectangle is centered
    /// around is 10 units below the rectangle's geometric center at (w/2, h/2).
    /// centerYOffset is in world coordinates, so positive y is up and negative y is down.
    float centerYOffset;

    /// Construct a CenteredRect from an FRect and optionally an xOffset and yOffset.
    this(SDL_FRect frect, float xOffset = 0, float yOffset = 0) {
        mRect = frect;
        centerXOffset = xOffset;
        centerYOffset = yOffset;
    }

    SDL_FPoint GetCenter() {
        return SDL_FPoint(x, y);
    }

    SDL_FPoint GetTopLeft() {
        // Subtract centerXOffset to get the point at (w/2, h/2) relative to the rectangle.
        // Then subtract w/2 to get the left bound. Analogously for the top bound.
        return SDL_FPoint( (x - centerXOffset) - w/2, (y - centerYOffset) - h/2);
    }

    void SetCenter(SDL_FPoint newCenter) {
        x = newCenter.x;
        y = newCenter.y;
    }
}