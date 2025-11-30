/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module tileentity;

import bindbc.sdl;

import gameapplication, gameobject;
import component;
import components;
import tilemap;

enum EntityType { EMPTY, PLANT, ROCK }

/// TODO: THIS SHOULD BE A SCRIPT NOT A SUBCLASS
/// Represents a game object contained within a tile of the garden
class TileEntity : GameObject {
    EntityType mEntityType;
    GameApplication* mGameApp;

    /// The position of this tile entity in the tile grid
    uint mRow, mCol;

    this(string objectType, EntityType entityType, GameApplication* gameApp, int row, int col) {
        mEntityType = entityType;
        mGameApp = gameApp;
        mRow = row;
        mCol = col;

        mGameApp.mTileMap.SetTile(Tile(1,1), mRow, mCol);
        super(objectType);
    }

    void RemoveTile() {
        mGameApp.mTileMap.SetTile(Tile(3,3), mRow, mCol);
        mGameApp.mScene.RemoveGameObject(GetID());
    }
}