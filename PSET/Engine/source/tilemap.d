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

/// Enum for tile types
enum TileType {
    dirt,
    grass,
    cobblestone,
    water
}

/// Struct representing a tile within a tilesheet, e.g. Tile(0, 3) is the tile in row 0, 
/// column 3 in the associated tilesheet.
struct Tile {
    int xIndex, yIndex;
    TileType tileType = TileType.grass;  // Default to grass for backward compatibility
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

        // Set texture scale mode to nearest neighbor for pixel-perfect rendering
        SDL_SetTextureScaleMode(mTexture, SDL_SCALEMODE_NEAREST);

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
        
        // Round coordinates to integers for pixel-perfect rendering
        // This ensures tiles align exactly to pixel boundaries
        float tileSize = cast(float)TILE_WIDTH;
        SDL_FRect destRect = SDL_FRect(
            cast(float)cast(int)(screenPt.x + 0.5f),  // Round to nearest integer
            cast(float)cast(int)(screenPt.y + 0.5f),  // Round to nearest integer
            tileSize,
            tileSize
        );
        
        SDL_RenderTexture(renderer, mTexture, &srcRect, &destRect);
        if (HITBOXES_VISIBLE) {
            SDL_RenderRect(renderer, &destRect);
        }
    }
}

/// Struct for managing an instance of a tile map
struct TileMap {
    /// The tile sets associated with this tile map (one for each tile type)
    TileSet mGrassTileSet;
    TileSet mDirtTileSet;
    TileSet mCobblestoneTileSet;
    TileSet mWaterTileSet;

    /// Width of the tile map, in tiles
    int mMapWidth = MAP_WIDTH;
    /// Height of the tile map, in tiles
    int mMapHeight = MAP_HEIGHT;

    /// 2d array to hold which tile is in each tile map slot
    Tile[MAP_WIDTH][MAP_HEIGHT] mMap;

    GameObject[MAP_WIDTH][MAP_HEIGHT] mGameObjectMap;
    
    int mTileSize;
    /// 2d array to hold whether a tile is already occupied by a game object
    bool[MAP_WIDTH][MAP_HEIGHT] mOccupiedMap;

    /// Helper to get the appropriate tileset based on tile type
    TileSet* GetTileSet(TileType tileType) {
        switch (tileType) {
            case TileType.grass:
                return &mGrassTileSet;
            case TileType.dirt:
                return &mDirtTileSet;
            case TileType.cobblestone:
                return &mCobblestoneTileSet;
            case TileType.water:
                return &mWaterTileSet;
            default:
                return &mGrassTileSet;
        }
    }

    /// Constructor that initializes with default pattern
    this(TileSet grassTileSet, TileSet dirtTileSet, TileSet cobblestoneTileSet, TileSet waterTileSet) {
        mGrassTileSet = grassTileSet;
        mDirtTileSet = dirtTileSet;
        mCobblestoneTileSet = cobblestoneTileSet;
        mWaterTileSet = waterTileSet;
        mTileSize = TILE_WIDTH;

        // Initialize mMap with dirt tiles (default)
        for (int x = -MAP_WIDTH/2; x < MAP_WIDTH/2; x++) {
            for (int y = -MAP_HEIGHT/2; y < MAP_HEIGHT/2; y++) {
                SetTile(Tile(abs(x)%2, abs(y)%2, TileType.dirt), x, y);
            }
        }
    }

    /// Constructor that loads from a JSON file, or uses default if file doesn't exist
    this(TileSet grassTileSet, TileSet dirtTileSet, TileSet cobblestoneTileSet, TileSet waterTileSet, string jsonFilepath) {
        mGrassTileSet = grassTileSet;
        mDirtTileSet = dirtTileSet;
        mCobblestoneTileSet = cobblestoneTileSet;
        mWaterTileSet = waterTileSet;
        mTileSize = TILE_WIDTH;

        // Try to load from JSON file
        if (exists(jsonFilepath)) {
            LoadFromJson(jsonFilepath);
        } else {
            // Initialize with default pattern if file doesn't exist
            for (int x = -MAP_WIDTH/2; x < MAP_WIDTH/2; x++) {
                for (int y = -MAP_HEIGHT/2; y < MAP_HEIGHT/2; y++) {
                    SetTile(Tile(abs(x)%2, abs(y)%2, TileType.dirt), x, y);
                }
            }
        }
    }

    bool IsOccupied(int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - yIndex;
        return mOccupiedMap[correctedX][correctedY];
    }

    void SetOccupied(int xIndex, int yIndex, bool occupied) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - yIndex;
        mOccupiedMap[correctedX][correctedY] = occupied;
    }

    bool IsInBounds(int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - yIndex;
        return correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT;
    }


    /// Sets the tile map slot at (xIndex, yIndex) to tile
    void SetTile(Tile tile, int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT) {
            mMap[correctedX][correctedY] = tile;
        }
    }


    Tile GetTile(int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - 1 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT) {
            return mMap[correctedX][correctedY];
        }
        return Tile.init;
    }


    void SetTile(int tileXIndex, int tileYIndex, int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH/2 + xIndex;
        int correctedY = MAP_HEIGHT/2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT){
            // Preserve existing tileType when setting by indices
            TileType existingType = mMap[correctedX][correctedY].tileType;
            mMap[correctedX][correctedY] = Tile(tileXIndex, tileYIndex, existingType);
        }
    }

    int[] WorldToTile(float x, float y) {
        int tileX = cast(int) floor((x) / TILE_WIDTH);
        int tileY = cast(int) floor((y) / TILE_HEIGHT);

        return [tileX, tileY];
    }

    GameObject GetEntityAt(int xIndex, int yIndex) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT) {
            return mGameObjectMap[correctedX][correctedY];
        }
        return null;
    }


    void SetEntityAt(int xIndex, int yIndex, GameObject entity) {
        int correctedX = MAP_WIDTH / 2 + xIndex;
        int correctedY = MAP_HEIGHT / 2 - yIndex;
        if (correctedX >= 0 && correctedX < MAP_WIDTH && correctedY >= 0 && correctedY < MAP_HEIGHT) {
            mGameObjectMap[correctedX][correctedY] = entity;
            mOccupiedMap[correctedX][correctedY] = true;
        }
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
                
                // Save tileType
                string tileTypeStr;
                switch (mMap[x][y].tileType) {
                    case TileType.dirt:
                        tileTypeStr = "dirt";
                        break;
                    case TileType.grass:
                        tileTypeStr = "grass";
                        break;
                    case TileType.cobblestone:
                        tileTypeStr = "cobblestone";
                        break;
                    case TileType.water:
                        tileTypeStr = "water";
                        break;
                    default:
                        tileTypeStr = "grass";
                }
                tileJson["tileType"] = tileTypeStr;
                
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
                
                // Read tileType if present, default to grass for backward compatibility
                TileType tileType = TileType.grass;
                if (tileJson.type == JSONType.object && "tileType" in tileJson) {
                    string tileTypeStr = tileJson["tileType"].str;
                    if (tileTypeStr == "dirt") {
                        tileType = TileType.dirt;
                    } else if (tileTypeStr == "grass") {
                        tileType = TileType.grass;
                    } else if (tileTypeStr == "cobblestone") {
                        tileType = TileType.cobblestone;
                    } else if (tileTypeStr == "water") {
                        tileType = TileType.water;
                    }
                }
                
                mMap[x][y] = Tile(xIndex, yIndex, tileType);
            }
        }
    }

    /// Render all tiles in the tile map to the screen
    void Render(SDL_Renderer* renderer) {
        for (int x = 0; x < mMapWidth; x++) {
            for (int y = 0; y < mMapHeight; y++) {
                int worldX = (x - MAP_WIDTH/2) * mTileSize;
                int worldY = -(y - MAP_HEIGHT/2) * mTileSize;
                Tile tile = mMap[x][y];
                TileSet* tileSet = GetTileSet(tile.tileType);
                tileSet.RenderTile(renderer, tile, worldX, worldY);
            }
        }
    }

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        // j["cameraRect"] = JSONValue(["x": x, "y": y, "w": w, "h": h]);
        return j;
    }

}