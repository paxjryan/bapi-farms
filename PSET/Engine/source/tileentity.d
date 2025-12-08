/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module tileentity;

import bindbc.sdl;

import gameobject;
import component;
import components;
import tilemap;
import scene;

import engine_config;

/// Represents a game object contained within a tile of the farm (crop, water, etc)
class TileEntity : GameObject {
    /// The position of this tile entity in the tile grid
    int mRow, mCol;
    /// A reference to the tilemap with which this tile entity is associated
    TileMap* mTileMap;

    this(string objectType, TileMap* tileMap, int row, int col) {
        super(objectType);

        mTileMap = tileMap;
        mRow = row;
        mCol = col;

        // Set transform component
        auto transform = cast(TransformComponent)GetComponent(ComponentType.TRANSFORM);

        // Set transform to position determined by the tile entity's row and col in the tile map
        float worldX = ((row - mTileMap.mMapWidth/2 + 0.5) * mTileMap.mTileSize);
        float worldY = ((col - mTileMap.mMapHeight/2 + 0.5) * mTileMap.mTileSize);
        transform.SetTransform(worldX, worldY, mTileMap.mTileSize, mTileMap.mTileSize, 0, 0);
    }
}