/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module tilemap;

import bindbc.sdl;

import gameapplication;
import gameobject;
import camera;

const uint MAP_WIDTH = 12;
const uint MAP_HEIGHT = 12;

/// Struct representing a tile within a tilesheet, e.g. Tile(0, 3) is the tile in row 0, 
/// column 3 in the associated tilesheet.
struct Tile {
    uint xIndex, yIndex;
}

/// Struct for storing and rendering a set of tiles which can be placed in a TileMap.
struct TileSet {
    /// Texture containing the full tilesheet
    SDL_Texture* mTexture;
    /// Reference to camera
    Camera* mCamera;
    /// Dimensions of tilesheet, in tiles (e.g. 8 tiles wide, 4 tiles tall)
    uint mTileRowLength, mTileColLength;
    /// Dimensions of an individual tile, in pixels
    uint mTileWidth, mTileHeight;
    /// Zoom factor when rendering. For example, a factor of 2 will cause a tile to render with width 2*mTileWidth and height 2*mTileHeight
    uint mZoomFactor;

    /// Constructor
    this(SDL_Renderer* renderer, Camera* cam, string filepath, int tileRowLength, int tileColLength, int tileWidth, int tileHeight, int zoomFactor = 1) {
        SDL_Surface* image = SDL_LoadBMP(filepath.ptr);
        mTexture = SDL_CreateTextureFromSurface(renderer, image);
        SDL_DestroySurface(image);

        mCamera = cam;

        mTileRowLength = tileRowLength;
        mTileColLength = tileColLength;
        mTileWidth = tileWidth;
        mTileHeight = tileHeight;
        mZoomFactor = zoomFactor;
    }

    /// Helper function to get the rectangle of the given tile in the tilesheet (likely for rendering)
    SDL_FRect GetTileRect(Tile tile) {
        if (tile.xIndex >= mTileRowLength || tile.yIndex >= mTileColLength) { 
            import core.exception;
            throw new RangeError("Tile index out of bounds in tileset");
        }
        return SDL_FRect(tile.xIndex*mTileWidth, tile.yIndex*mTileHeight, mTileWidth, mTileHeight);
    }

    /// Render the given tile at (xPos, yPos) in world space
    void RenderTile(SDL_Renderer* renderer, Tile tile, int xPos, int yPos) {
        SDL_FRect srcRect = GetTileRect(tile);
        SDL_FPoint screenPt = mCamera.WorldPointToScreen(SDL_FPoint(xPos, yPos));
        SDL_FRect destRect = SDL_FRect(screenPt.x, screenPt.y, mTileWidth*mZoomFactor, mTileHeight*mZoomFactor);

        SDL_RenderTexture(renderer, mTexture, &srcRect, &destRect);
    }
}

/// Struct for managing an instance of a tile map
// TODO: should this extend GameObject? It has a render method
struct TileMap {
    /// The tile set associated with this tile map
    TileSet mTileSet;

    /// Width of the tile map, in tiles
    uint mMapWidth = MAP_WIDTH;
    /// Height of the tile map, in tiles
    uint mMapHeight = MAP_HEIGHT;

    /// 2d array to hold which tile is in each tile map slot
    Tile[MAP_WIDTH][MAP_HEIGHT] mMap;

    this(TileSet tileSet) {
        mTileSet = tileSet;

        // Initialize mMap
        for (int x = 0; x < mMapWidth; x++) {
            for (int y = 0; y < mMapHeight; y++) {
                // SetTile(Tile(x%4, y%4), x, y);
                SetTile(Tile(1,3), x, y);
            }
        }
    }

    /// Sets the tile map slot at (xIndex, yIndex) to tile
    void SetTile(Tile tile, uint xIndex, uint yIndex) {
        mMap[xIndex][yIndex] = tile;
    }

    // TODO: add a constructor to reconstruct a tile map from a json file

    /// Render all tiles in the tile map to the screen
    void Render(SDL_Renderer* renderer) {
        for (int x = 0; x < mMapWidth; x++) {
            for (int y = 0; y < mMapHeight; y++) {
                mTileSet.RenderTile(renderer, mMap[x][y], x*mTileSet.mTileWidth*mTileSet.mZoomFactor, -y*mTileSet.mTileHeight*mTileSet.mZoomFactor);
            }
        }
    }

}