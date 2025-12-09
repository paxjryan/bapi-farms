/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module tilemap;

import bindbc.sdl;
import std.stdio, std.json, std.math;
import std.json;
import std.file;
import std.string;

import gameobject;
import camera;

import engine_config;

/// Struct representing a tile within a tilesheet, e.g. Tile(0, 3) is the tile in row 0, 
/// column 3 in the associated tilesheet.
struct Tile {
    int xIndex, yIndex;
}

/// Struct for storing and rendering a set of tiles from a tilesheet which can be placed in a TileMap.
struct TileSet {
    /// Texture containing the full tilesheet
    SDL_Texture* mTexture;
    /// Reference to camera
    Camera* mCamera;
    /// Dimensions of tilesheet, in tiles (e.g. 8 tiles wide, 4 tiles tall)
    int mTileRowLength, mTileColLength;
    /// Dimensions of an individual tile in tilesheet, in pixels
    int mTileWidth, mTileHeight;

    /// Constructor
    this(SDL_Renderer* renderer, Camera* cam, string filepath, int tileRowLength, int tileColLength, int tileWidth, int tileHeight) {
        SDL_Surface* image = SDL_LoadBMP(filepath.ptr);
        mTexture = SDL_CreateTextureFromSurface(renderer, image);
        SDL_DestroySurface(image);

        mCamera = cam;

        mTileRowLength = tileRowLength;
        mTileColLength = tileColLength;
        mTileWidth = tileWidth;
        mTileHeight = tileHeight;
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
        SDL_FRect destRect = SDL_FRect(screenPt.x, screenPt.y, TILE_WIDTH, TILE_HEIGHT);
        SDL_RenderTexture(renderer, mTexture, &srcRect, &destRect);
        if (HITBOXES_VISIBLE) {
            SDL_RenderRect(renderer, &destRect);
        }
    }
}

/// Struct for managing an instance of a tile map
struct TileMap {
    /// The tile set associated with this tile map
    TileSet mTileSet;

    /// 2d array to hold which tile is in each tile map slot
    Tile[MAP_WIDTH][MAP_HEIGHT] mMap;

    /// 2d array to hold whether a tile is already occupied by a game object
    bool[MAP_WIDTH][MAP_HEIGHT] mOccupiedMap;

    /// Constructor that loads from a JSON file, or uses default if file doesn't exist
    this(TileSet tileSet, string jsonFilepath = "") {
        mTileSet = tileSet;

        // Try to load from JSON file
        if (exists(jsonFilepath)) {
            LoadFromJson(jsonFilepath);
        } else {
            // Initialize with default pattern if file doesn't exist
            for (int x = -MAP_WIDTH/2; x < MAP_WIDTH/2; x++) {
                for (int y = -MAP_HEIGHT/2; y < MAP_HEIGHT/2; y++) {
                    SetTile(Tile(abs(x)%2, abs(y)%2), x, y);
                }
            }
        }
    }

    bool IsOccupied(int xIndex, int yIndex) {
        int mapXIndex = xIndex + MAP_WIDTH/2;
        int mapYIndex = yIndex + MAP_HEIGHT/2;
        mapXIndex.writeln;
        mapYIndex.writeln;
        return mOccupiedMap[mapXIndex][mapYIndex];
    }

    void SetOccupied(int xIndex, int yIndex, bool occupied) {
        int mapXIndex = xIndex + MAP_WIDTH/2;
        int mapYIndex = yIndex + MAP_HEIGHT/2;
        mOccupiedMap[mapXIndex][mapYIndex] = occupied;
    }

    /// Sets the tile map slot at (xIndex, yIndex) to tile
    void SetTile(Tile tile, int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH/2 + xIndex;
        int correctedY = MAP_HEIGHT/2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT){
            mMap[correctedX][correctedY] = tile;
        }
    }

    int[] WorldToTile(float x, float y){
        int tileX = cast(int) floor(x / TILE_WIDTH);
        int tileY = cast(int) floor(y / TILE_HEIGHT);
        return [tileX, tileY];
    }

    /// Save the tile map to a JSON file
    void SaveToJson(string filepath) {
        JSONValue json = JSONValue.init;
        json["width"] = MAP_WIDTH;
        json["height"] = MAP_HEIGHT;
        
        JSONValue[] rows;
        for (int y = 0; y < MAP_HEIGHT; y++) {
            JSONValue[] row;
            for (int x = 0; x < MAP_WIDTH; x++) {
                JSONValue tileJson = JSONValue.init;
                tileJson["xIndex"] = mMap[x][y].xIndex;
                tileJson["yIndex"] = mMap[x][y].yIndex;
                row ~= tileJson;
            }
            rows ~= JSONValue(row);
        }
        json["tiles"] = JSONValue(rows);
        
        auto file = File(filepath, "w");
        file.write(json.toPrettyString());
        file.close();
    }

    /// Load the tile map from a JSON file
    void LoadFromJson(string filepath) {
        import std.algorithm;
        
        // Read all lines (same pattern as ResourceManager)
        // Note: Don't close file before consuming byLine range
        auto file = File(filepath, "r");
        auto jsonContent = file.byLine.joiner("\n");
        
        auto json = parseJSON(jsonContent);
        
        // File will be closed automatically when it goes out of scope
        
        // Validate dimensions
        int loadedWidth = cast(int)json["width"].integer;
        int loadedHeight = cast(int)json["height"].integer;
        
        if (loadedWidth != MAP_WIDTH || loadedHeight != MAP_HEIGHT) {
            writeln("Warning: JSON map dimensions (", loadedWidth, "x", loadedHeight, 
                    ") don't match expected dimensions (", MAP_WIDTH, "x", MAP_HEIGHT, "). Using default map.");
            return;
        }
        
        // Load tiles
        auto tilesArray = json["tiles"].array;
        for (int y = 0; y < MAP_HEIGHT; y++) {
            auto row = tilesArray[y].array;
            for (int x = 0; x < MAP_WIDTH; x++) {
                auto tileJson = row[x];
                int xIndex = cast(int)tileJson["xIndex"].integer;
                int yIndex = cast(int)tileJson["yIndex"].integer;
                mMap[x][y] = Tile(xIndex, yIndex);
            }
        }
    }

    /// Render all tiles in the tile map to the screen
    void Render(SDL_Renderer* renderer) {
        for (int x = 0; x < MAP_WIDTH; x++) {
            for (int y = 0; y < MAP_HEIGHT; y++) {
                int worldX = (x - MAP_WIDTH/2) * TILE_WIDTH;
                int worldY = -(y - MAP_HEIGHT/2) * TILE_HEIGHT;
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