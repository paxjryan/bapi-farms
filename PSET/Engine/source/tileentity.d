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

enum EntityType { EMPTY, PLANT, CROP, ROCK }

/// TODO: THIS SHOULD BE A SCRIPT NOT A SUBCLASS
/// Represents a game object contained within a tile of the garden
class TileEntity : GameObject {
    EntityType mEntityType;

    /// The position of this tile entity in the tile grid
    uint mRow, mCol;
    TileMap* mTileMap;
    Scene mScene;

    this(string objectType, EntityType entityType, TileMap* tileMap, Scene scene, int row, int col) {
        mEntityType = entityType;
        mTileMap = tileMap;
        mScene = scene;
        mRow = row;
        mCol = col;

        mTileMap.SetTile(Tile(1,1), mRow, mCol);
        super(objectType);
    }

    void RemoveTile() {
        mTileMap.SetTile(Tile(3,3), mRow, mCol);
        mScene.RemoveGameObject(GetID());
    }
}