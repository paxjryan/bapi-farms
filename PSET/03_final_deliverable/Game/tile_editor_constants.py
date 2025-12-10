"""
Constants and enums for the tile editor.
"""

from enum import Enum
from typing import Optional, Dict
from dataclasses import dataclass

# Map dimensions
MAP_WIDTH = 20
MAP_HEIGHT = 20
TILE_SIZE = 32
TILESHEET_TILE_SIZE = 16  # Size of each tile in the tilesheet

# Tilesheet paths
GRASS_TILESHEET_PATH = "assets/sprites/tiles_final/Grass.png"
DIRT_TILESHEET_PATH = "assets/sprites/tiles_final/dirt.png"
COBBLESTONE_TILESHEET_PATH = "assets/sprites/tiles_final/cobblestone.png"
WATER_TILESHEET_PATH = "assets/sprites/tiles_final/water.png"


class Tool(Enum):
    """Available tools in the editor"""
    DIRT = "dirt"
    GRASS = "grass"
    COBBLESTONE = "cobblestone"
    WATER = "water"
    ERASE = "erase"


class TileType(Enum):
    """Types of tiles that can be placed"""
    DIRT = "dirt"
    GRASS = "grass"
    COBBLESTONE = "cobblestone"
    WATER = "water"
    EMPTY = None


@dataclass
class TileData:
    """Represents tile data in the map"""
    tile_type: Optional[TileType]
    x_index: int = 0
    y_index: int = 0
    
    def to_dict(self) -> Dict:
        """Convert to dictionary for JSON serialization"""
        result = {
            'xIndex': self.x_index,
            'yIndex': self.y_index
        }
        # Store tile type for better deserialization
        if self.tile_type and self.tile_type != TileType.EMPTY:
            result['tileType'] = self.tile_type.value
        return result
    
    @classmethod
    def from_dict(cls, data: Dict) -> 'TileData':
        """Create from dictionary (JSON deserialization)"""
        x_index = data.get('xIndex', 0)
        y_index = data.get('yIndex', 0)
        # Try to determine tile type from data if available, otherwise infer
        if 'tileType' in data:
            try:
                tile_type = TileType(data['tileType'])
            except ValueError:
                tile_type = TileType.GRASS if (x_index != 0 or y_index != 0) else TileType.DIRT
        else:
            # Default: non-zero indices = grass, zero indices = dirt
            tile_type = TileType.GRASS if (x_index != 0 or y_index != 0) else TileType.DIRT
        return cls(tile_type=tile_type, x_index=x_index, y_index=y_index)
