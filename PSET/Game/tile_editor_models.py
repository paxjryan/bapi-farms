"""
Data models for the tile editor.
"""

from pathlib import Path
from typing import Optional, Dict, Tuple, List
from tile_editor_constants import TileType, MAP_WIDTH, MAP_HEIGHT, TileData
from tile_editor_managers import Autotiler, MapFileManager


class TileMapModel:
    """Manages the tile map data (separate from UI)"""
    
    def __init__(self):
        self.tilemap: List[List[Optional[TileData]]] = [
            [None for _ in range(MAP_WIDTH)] 
            for _ in range(MAP_HEIGHT)
        ]
    
    def get_tile(self, row: int, col: int) -> Optional[TileData]:
        """Get tile data at position"""
        if 0 <= row < MAP_HEIGHT and 0 <= col < MAP_WIDTH:
            return self.tilemap[row][col]
        return None
    
    def set_tile(self, row: int, col: int, tile_data: Optional[TileData]) -> None:
        """Set tile data at position"""
        if 0 <= row < MAP_HEIGHT and 0 <= col < MAP_WIDTH:
            self.tilemap[row][col] = tile_data
    
    def place_tile(self, row: int, col: int, tile_type: TileType) -> List[Tuple[int, int]]:
        """Place a tile of the specified type with autotiling and return positions that need updating"""
        # Create tile (will be updated with correct autotile indices)
        self.tilemap[row][col] = TileData(tile_type=tile_type)
        
        # All tile types use autotiling - get positions that need updating
        positions = Autotiler.get_neighbors_to_update(
            self.tilemap, row, col, tile_type
        )
        
        # Update all affected tiles with correct autotile indices
        for r, c in positions:
            bitmask = Autotiler.calculate_bitmask(self.tilemap, r, c, tile_type)
            x_idx, y_idx = Autotiler.get_tile_indices(bitmask)
            self.tilemap[r][c] = TileData(
                tile_type=tile_type,
                x_index=x_idx,
                y_index=y_idx
            )
        
        return positions
    
    def place_grass(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Place a grass tile and return positions that need updating"""
        return self.place_tile(row, col, TileType.GRASS)
    
    def place_dirt(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Place a dirt tile and return positions that need updating"""
        return self.place_tile(row, col, TileType.DIRT)
    
    def place_cobblestone(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Place a cobblestone tile and return positions that need updating"""
        return self.place_tile(row, col, TileType.COBBLESTONE)
    
    def place_water(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Place a water tile and return positions that need updating"""
        return self.place_tile(row, col, TileType.WATER)
    
    def erase_tile(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Erase a tile (set to dirt as default) and update autotiling for all affected neighbors"""
        old_tile = self.tilemap[row][col]
        old_type = old_tile.tile_type if old_tile else None
        
        # Set to dirt (will be updated with autotile indices)
        self.tilemap[row][col] = TileData(tile_type=TileType.DIRT)
        
        # Collect all positions that need updating
        positions_to_update = set()
        
        # Get all neighbor positions
        neighbors = [
            (row - 1, col),  # North
            (row, col - 1),  # West
            (row, col + 1),  # East
            (row + 1, col),  # South
        ]
        
        # Update neighbors of the old tile type (if it existed and wasn't empty)
        if old_type and old_type != TileType.EMPTY:
            for r, c in neighbors:
                if (0 <= r < MAP_HEIGHT and 0 <= c < MAP_WIDTH and
                    self.tilemap[r][c] is not None and
                    self.tilemap[r][c].tile_type == old_type):
                    positions_to_update.add((r, c))
                    bitmask = Autotiler.calculate_bitmask(self.tilemap, r, c, old_type)
                    x_idx, y_idx = Autotiler.get_tile_indices(bitmask)
                    self.tilemap[r][c] = TileData(
                        tile_type=old_type,
                        x_index=x_idx,
                        y_index=y_idx
                    )
        
        # Update dirt neighbors (including the newly placed dirt tile)
        dirt_positions = Autotiler.get_neighbors_to_update(
            self.tilemap, row, col, TileType.DIRT
        )
        
        # Update all affected dirt tiles with correct autotile indices
        for r, c in dirt_positions:
            positions_to_update.add((r, c))
            bitmask = Autotiler.calculate_bitmask(self.tilemap, r, c, TileType.DIRT)
            x_idx, y_idx = Autotiler.get_tile_indices(bitmask)
            self.tilemap[r][c] = TileData(
                tile_type=TileType.DIRT,
                x_index=x_idx,
                y_index=y_idx
            )
        
        return list(positions_to_update)
    
    def load_from_file(self, filepath: Path) -> bool:
        """Load map from JSON file"""
        try:
            data = MapFileManager.load_map(filepath)
            
            if not MapFileManager.validate_map_data(data):
                return False
            
            tiles = data.get('tiles', [])
            
            for y in range(MAP_HEIGHT):
                if y < len(tiles):
                    row = tiles[y]
                    for x in range(MAP_WIDTH):
                        if x < len(row):
                            tile_data = TileData.from_dict(row[x])
                            self.tilemap[y][x] = tile_data if tile_data.tile_type != TileType.EMPTY else TileData(tile_type=TileType.DIRT, x_index=0, y_index=0)
                        else:
                            self.tilemap[y][x] = TileData(tile_type=TileType.DIRT, x_index=0, y_index=0)
                else:
                    for x in range(MAP_WIDTH):
                        self.tilemap[y][x] = TileData(tile_type=TileType.DIRT, x_index=0, y_index=0)
            
            return True
            
        except Exception as e:
            print(f"Error loading map: {e}")
            return False
    
    def save_to_file(self, filepath: Path) -> bool:
        """Save map to JSON file"""
        try:
            MapFileManager.save_map(filepath, self.tilemap)
            return True
        except Exception as e:
            print(f"Error saving map: {e}")
            return False
    
    def clear(self):
        """Clear all tiles (set to dirt)"""
        self.tilemap = [[TileData(tile_type=TileType.DIRT, x_index=0, y_index=0) 
                         for _ in range(MAP_WIDTH)] for _ in range(MAP_HEIGHT)]
