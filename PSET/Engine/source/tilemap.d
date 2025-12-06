/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module tilemap;

import bindbc.sdl;
import std.stdio, std.json, std.math;

import gameobject;
import camera;

const int MAP_WIDTH = 20;
const int MAP_HEIGHT = 20;

/// Struct representing a tile within a tilesheet, e.g. Tile(0, 3) is the tile in row 0, 
/// column 3 in the associated tilesheet.
struct Tile {
    int xIndex, yIndex;
}

/// Struct for storing and rendering a set of tiles which can be placed in a TileMap.
struct TileSet {
    /// Texture containing the full tilesheet
    SDL_Texture* mTexture;
    /// Reference to camera
    Camera* mCamera;
    /// Dimensions of tilesheet, in tiles (e.g. 8 tiles wide, 4 tiles tall)
    int mTileRowLength, mTileColLength;
    /// Dimensions of an individualw tile, in pixels
    int mTileWidth, mTileHeight;
    /// Zoom factor when rendering. For example, a factor of 2 will cause a tile to render with width 2*mTileWidth and height 2*mTileHeight
    int mZoomFactor;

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
        // writeln("AAAAAAAAAAAAAAAAAAA");
        SDL_FPoint screenPt = mCamera.WorldPointToScreen(SDL_FPoint(xPos, yPos));
        // writeln("BBBBBBBBBBBBBBBBBBB");
        SDL_FRect destRect = SDL_FRect(screenPt.x, screenPt.y, mTileWidth*mZoomFactor, mTileHeight*mZoomFactor);
        // writeln("CCCCCCCCCCCCCCCCCCC");
        SDL_RenderTexture(renderer, mTexture, &srcRect, &destRect);
        // writeln("DDDDDDDDDDDDDDDDDDD");
    }
}

/// Struct for managing an instance of a tile map
struct TileMap {
    /// The tile set associated with this tile map
    TileSet mTileSet;

    /// Width of the tile map, in tiles
    int mMapWidth = MAP_WIDTH;
    /// Height of the tile map, in tiles
    int mMapHeight = MAP_HEIGHT;

    /// 2d array to hold which tile is in each tile map slot
    Tile[MAP_WIDTH][MAP_HEIGHT] mMap;
    
    int mTileSize;

    this(TileSet tileSet) {
        mTileSet = tileSet;
        mTileSize = mTileSet.mTileWidth*mTileSet.mZoomFactor;

        // Initialize mMap
        for (int x = -MAP_WIDTH/2; x < MAP_WIDTH/2; x++) {
            for (int y = -MAP_HEIGHT/2; y < MAP_HEIGHT/2; y++) {
                // SetTile(Tile(x%4, y%4), x, y);
                SetTile(Tile(abs(x)%2, abs(y)%2), x, y);
            }
        }
    }

    /// Sets the tile map slot at (xIndex, yIndex) to tile
    void SetTile(Tile tile, int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH/2 + xIndex;
        int correctedY = MAP_HEIGHT/2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT){
            mMap[correctedX][correctedY] = tile;
        }
    }

    void SetTile(int tileXIndex, int tileYIndex, int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH/2 + xIndex;
        int correctedY = MAP_HEIGHT/2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT){
            mMap[correctedX][correctedY] = Tile(tileXIndex, tileYIndex);
        }
    }

    int[] WorldToTile(float x, float y){
        int tileX = cast(int) floor((x-mTileSize/2) / mTileSize);
        int tileY = cast(int) floor((y+mTileSize/2) / mTileSize);
        return [tileX, tileY];
    }

    // TODO: add a constructor to reconstruct a tile map from a json file

    /// Render all tiles in the tile map to the screen
    void Render(SDL_Renderer* renderer) {
        for (int x = 0; x < mMapWidth; x++) {
            for (int y = 0; y < mMapHeight; y++) {
                int worldX = (x - MAP_WIDTH/2) * mTileSize;
                int worldY = -(y - MAP_HEIGHT/2) * mTileSize;
                mTileSet.RenderTile(renderer, mMap[x][y], worldX, worldY);
            }
        }
    }

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        // j["cameraRect"] = JSONValue(["x": x, "y": y, "w": w, "h": h]);
        return j;
    }

}