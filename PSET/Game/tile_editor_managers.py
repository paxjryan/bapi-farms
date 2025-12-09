"""
Managers for tilesheets, maps, and autotiling.
"""

import json
from pathlib import Path
from typing import Optional, Dict, Tuple, List
from PyQt6.QtGui import QPixmap, QImage
from PyQt6.QtCore import Qt, QRect
from PIL import Image

from tile_editor_constants import TileType, MAP_WIDTH, MAP_HEIGHT, TileData


class Autotiler:
    """Handles tile bitmasking for automatic tile selection"""
    
    # 4-bit directional values (North, West, East, South)
    NORTH = 2**0  # 1
    WEST = 2**1   # 2
    EAST = 2**2   # 4
    SOUTH = 2**3  # 8
    
    # Mapping from bitmask value to tile index in tilesheet
    BITMASK_TO_TILE: Dict[int, Tuple[int, int]] = {
        0: (0, 0),   # No neighbors
        1: (1, 0),   # North only
        2: (2, 0),   # West only
        3: (3, 0),   # North + West
        4: (0, 1),   # East only
        5: (1, 1),   # North + East
        6: (2, 1),   # West + East
        7: (3, 1),   # North + West + East
        8: (0, 2),   # South only
        9: (1, 2),   # North + South
        10: (2, 2),  # West + South
        11: (3, 2),  # North + West + South
        12: (0, 3),  # East + South
        13: (1, 3),  # North + East + South
        14: (2, 3),  # West + East + South
        15: (3, 3),  # All neighbors
    }
    
    @staticmethod
    def calculate_bitmask(tilemap: List[List[Optional[TileData]]], row: int, col: int, 
                         tile_type: TileType) -> int:
        """Calculate bitmask value for a tile based on its neighbors."""
        bitmask = 0
        height = len(tilemap)
        width = len(tilemap[0]) if height > 0 else 0
        
        # Check North
        if row > 0 and tilemap[row - 1][col] is not None:
            if tilemap[row - 1][col].tile_type == tile_type:
                bitmask |= Autotiler.NORTH
        
        # Check West
        if col > 0 and tilemap[row][col - 1] is not None:
            if tilemap[row][col - 1].tile_type == tile_type:
                bitmask |= Autotiler.WEST
        
        # Check East
        if col < width - 1 and tilemap[row][col + 1] is not None:
            if tilemap[row][col + 1].tile_type == tile_type:
                bitmask |= Autotiler.EAST
        
        # Check South
        if row < height - 1 and tilemap[row + 1][col] is not None:
            if tilemap[row + 1][col].tile_type == tile_type:
                bitmask |= Autotiler.SOUTH
        
        return bitmask
    
    @staticmethod
    def get_tile_indices(bitmask_value: int) -> Tuple[int, int]:
        """Get the tile indices (xIndex, yIndex) for a given bitmask value."""
        return Autotiler.BITMASK_TO_TILE.get(bitmask_value, (0, 0))
    
    @staticmethod
    def get_neighbors_to_update(tilemap: List[List[Optional[TileData]]], 
                                row: int, col: int, tile_type: TileType) -> List[Tuple[int, int]]:
        """Get list of positions that need updating after a tile is placed."""
        positions = [(row, col)]
        height = len(tilemap)
        width = len(tilemap[0]) if height > 0 else 0
        
        # Check each neighbor
        neighbors = [
            (row - 1, col),  # North
            (row, col - 1),  # West
            (row, col + 1),  # East
            (row + 1, col),  # South
        ]
        
        for n_row, n_col in neighbors:
            if (0 <= n_row < height and 0 <= n_col < width and 
                tilemap[n_row][n_col] is not None and
                tilemap[n_row][n_col].tile_type == tile_type):
                positions.append((n_row, n_col))
        
        return positions


class TilesheetManager:
    """Manages tilesheet loading and caching"""
    
    _cache: Dict[str, QPixmap] = {}
    
    @classmethod
    def load_tilesheet(cls, filepath: Path) -> Optional[QPixmap]:
        """Load the tilesheet image, using cache if available"""
        filepath_str = str(filepath)
        
        # Check cache first
        if filepath_str in cls._cache:
            return cls._cache[filepath_str]
        
        try:
            if not filepath.exists():
                print(f"Warning: Tilesheet not found at {filepath}")
                return None
            
            # Load with PIL first to handle different formats
            img = Image.open(filepath)
            if img.mode != 'RGBA':
                img = img.convert('RGBA')
            
            # Convert to QPixmap
            img_bytes = img.tobytes('raw', 'RGBA')
            q_image = QImage(img_bytes, img.width, img.height, QImage.Format.Format_RGBA8888)
            pixmap = QPixmap.fromImage(q_image)
            cls._cache[filepath_str] = pixmap
            return pixmap
            
        except Exception as e:
            print(f"Error loading tilesheet: {e}")
            return None
    
    @classmethod
    def clear_cache(cls):
        """Clear the tilesheet cache"""
        cls._cache.clear()
    
    @classmethod
    def get_icon(cls, filepath: Path, row: int, col: int, size: int = 24) -> Optional[QPixmap]:
        """Extract an icon from the spritesheet at the given row and column."""
        iconsheet = cls.load_iconsheet(filepath)
        if iconsheet is None or iconsheet.isNull():
            return None
        
        src_x = col * cls.ICON_SIZE
        src_y = row * cls.ICON_SIZE
        src_rect = QRect(src_x, src_y, cls.ICON_SIZE, cls.ICON_SIZE)
        
        icon = iconsheet.copy(src_rect)
        
        if size != cls.ICON_SIZE:
            icon = icon.scaled(size, size, Qt.AspectRatioMode.KeepAspectRatio, 
                              Qt.TransformationMode.SmoothTransformation)
        
        return icon
    
    @classmethod
    def clear_cache(cls):
        """Clear the iconsheet cache"""
        cls._iconsheet_cache = None


class MapFileManager:
    """Handles loading and saving map files"""
    
    @staticmethod
    def load_map(filepath: Path) -> Dict:
        """Load map data from JSON file"""
        with open(filepath, 'r') as f:
            return json.load(f)
    
    @staticmethod
    def save_map(filepath: Path, tilemap: List[List[Optional[TileData]]]) -> None:
        """Save map data to JSON file"""
        data = {
            'width': MAP_WIDTH,
            'height': MAP_HEIGHT,
            'tiles': []
        }
        
        # Save tiles (as rows, so y is outer, x is inner)
        for row in tilemap:
            tile_row = [tile.to_dict() if tile else {'xIndex': 0, 'yIndex': 0, 'tileType': 'dirt'} 
                       for tile in row]
            data['tiles'].append(tile_row)
        
        with open(filepath, 'w') as f:
            json.dump(data, f, indent=4)
    
    @staticmethod
    def validate_map_data(data: Dict) -> bool:
        """Validate that map data has correct structure"""
        width = data.get('width', MAP_WIDTH)
        height = data.get('height', MAP_HEIGHT)
        return width == MAP_WIDTH and height == MAP_HEIGHT
