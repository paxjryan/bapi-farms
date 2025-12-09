#!/usr/bin/env python3
"""
Tile Editor for the game engine - Refactored for better modularity.

Features:
- 20x20 tile grid for editing
- Right panel with grass/erase tools
- Autotiling for grass tiles
- Save/load JSON map files

Usage:
    python3 tile_editor.py [map_file.json]
"""

import sys
import json
from pathlib import Path
from enum import Enum
from typing import Optional, Dict, Tuple, List
from dataclasses import dataclass

from PyQt6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, 
    QHBoxLayout, QPushButton, QGridLayout, QLabel,
    QFileDialog, QMessageBox, QGroupBox, QScrollArea,
    QFrame
)
from PyQt6.QtCore import Qt, QSize, QRect
from PyQt6.QtGui import QPainter, QColor, QPen, QBrush, QPixmap, QMouseEvent, QImage, QFont, QIcon
from PIL import Image

# ============================================================================
# Constants
# ============================================================================

MAP_WIDTH = 20
MAP_HEIGHT = 20
TILE_SIZE = 32
TILESHEET_TILE_SIZE = 16  # Size of each tile in the tilesheet
GRASS_TILESHEET_PATH = "assets/sprites/tiles_final/Grass.png"
DIRT_TILESHEET_PATH = "assets/sprites/tiles_final/dirt.png"
COBBLESTONE_TILESHEET_PATH = "assets/sprites/tiles_final/cobblestone.png"  # Using grass tilesheet as placeholder
WATER_TILESHEET_PATH = "assets/sprites/tiles_final/water.png"  # Using grass tilesheet as placeholder


# ============================================================================
# Enums and Data Classes
# ============================================================================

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
        # For backward compatibility, assume non-zero indices are grass
        # In the future, we might store tile_type in the JSON
        if 'tileType' in data:
            try:
                tile_type = TileType(data['tileType'])
            except ValueError:
                tile_type = TileType.GRASS if (x_index != 0 or y_index != 0) else TileType.DIRT
        else:
            # Default: non-zero indices = grass, zero indices = dirt (new default)
            tile_type = TileType.GRASS if (x_index != 0 or y_index != 0) else TileType.DIRT
        return cls(tile_type=tile_type, x_index=x_index, y_index=y_index)


# ============================================================================
# Autotiler
# ============================================================================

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
        """
        Calculate bitmask value for a tile based on its neighbors.
        
        Args:
            tilemap: 2D array of tile data
            row: Row index of the tile
            col: Column index of the tile
            tile_type: The type of tile we're checking for (to match neighbors)
        
        Returns:
            Bitmask value (0-15 for 4-bit)
        """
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
        """
        Get the tile indices (xIndex, yIndex) for a given bitmask value.
        
        Args:
            bitmask_value: Calculated bitmask value (0-15)
        
        Returns:
            Tuple (xIndex, yIndex) for the tilesheet
        """
        return Autotiler.BITMASK_TO_TILE.get(bitmask_value, (0, 0))
    
    @staticmethod
    def get_neighbors_to_update(tilemap: List[List[Optional[TileData]]], 
                                row: int, col: int, tile_type: TileType) -> List[Tuple[int, int]]:
        """
        Get list of positions that need updating after a tile is placed.
        Only includes neighbors that are of the same tile type.
        
        Args:
            tilemap: 2D array of tile data
            row: Row index of the placed tile
            col: Column index of the placed tile
            tile_type: Type of tile that was placed
        
        Returns:
            List of (row, col) positions that need to be updated
        """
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


# ============================================================================
# Resource Manager
# ============================================================================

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
        """Clear the tilesheet cache (useful for testing or reloading)"""
        cls._cache.clear()


class IconManager:
    """Manages icon extraction from Icons.png spritesheet"""
    
    _iconsheet_cache: Optional[QPixmap] = None
    ICON_SIZE = 16  # Size of each icon in the spritesheet (adjust if needed)
    ICONS_PER_ROW = 6  # Number of icons per row in the spritesheet
    
    @classmethod
    def load_iconsheet(cls, filepath: Path) -> Optional[QPixmap]:
        """Load the icons spritesheet, using cache if available"""
        if cls._iconsheet_cache is not None:
            return cls._iconsheet_cache
        
        try:
            if not filepath.exists():
                print(f"Warning: Icons spritesheet not found at {filepath}")
                return None
            
            # Load with PIL first to handle different formats
            img = Image.open(filepath)
            if img.mode != 'RGBA':
                img = img.convert('RGBA')
            
            # Convert to QPixmap
            img_bytes = img.tobytes('raw', 'RGBA')
            q_image = QImage(img_bytes, img.width, img.height, QImage.Format.Format_RGBA8888)
            cls._iconsheet_cache = QPixmap.fromImage(q_image)
            return cls._iconsheet_cache
            
        except Exception as e:
            print(f"Error loading iconsheet: {e}")
            return None
    
    @classmethod
    def get_icon(cls, filepath: Path, row: int, col: int, size: int = 24) -> Optional[QPixmap]:
        """
        Extract an icon from the spritesheet at the given row and column.
        
        Args:
            filepath: Path to Icons.png
            row: Row index (0-based)
            col: Column index (0-based)
            size: Desired size of the icon in pixels (will be scaled)
        
        Returns:
            QPixmap of the extracted icon, or None if not found
        """
        iconsheet = cls.load_iconsheet(filepath)
        if iconsheet is None or iconsheet.isNull():
            return None
        
        # Calculate source rectangle
        src_x = col * cls.ICON_SIZE
        src_y = row * cls.ICON_SIZE
        src_rect = QRect(src_x, src_y, cls.ICON_SIZE, cls.ICON_SIZE)
        
        # Extract the icon region
        icon = iconsheet.copy(src_rect)
        
        # Scale to desired size
        if size != cls.ICON_SIZE:
            icon = icon.scaled(size, size, Qt.AspectRatioMode.KeepAspectRatio, 
                              Qt.TransformationMode.SmoothTransformation)
        
        return icon
    
    @classmethod
    def clear_cache(cls):
        """Clear the iconsheet cache"""
        cls._iconsheet_cache = None


# ============================================================================
# File I/O
# ============================================================================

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


# ============================================================================
# Tile Map Model
# ============================================================================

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
        # This uses the autotiler to get all dirt tiles that need updating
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


# ============================================================================
# UI Components
# ============================================================================

class TileMapContainer(QWidget):
    """Container widget that handles mouse events for continuous tile placement"""
    
    def __init__(self, editor: 'TileEditorWindow', parent=None):
        super().__init__(parent)
        self.editor = editor
        self.is_dragging = False
        self.last_tile_pos: Optional[Tuple[int, int]] = None
        self.setMouseTracking(True)
    
    def mousePressEvent(self, event: QMouseEvent):
        """Handle mouse clicks and convert to tile coordinates"""
        if event.button() == Qt.MouseButton.LeftButton:
            self.is_dragging = True
            col = int(event.position().x() // TILE_SIZE)
            row = int(event.position().y() // TILE_SIZE)
            self.last_tile_pos = (row, col)
            
            if 0 <= row < MAP_HEIGHT and 0 <= col < MAP_WIDTH:
                self.editor.on_tile_clicked(col, row)
    
    def mouseMoveEvent(self, event: QMouseEvent):
        """Handle mouse movement while dragging"""
        if self.is_dragging and (event.buttons() & Qt.MouseButton.LeftButton):
            col = int(event.position().x() // TILE_SIZE)
            row = int(event.position().y() // TILE_SIZE)
            
            if (row, col) != self.last_tile_pos:
                self.last_tile_pos = (row, col)
                
                if 0 <= row < MAP_HEIGHT and 0 <= col < MAP_WIDTH:
                    self.editor.on_tile_clicked(col, row)
    
    def mouseReleaseEvent(self, event: QMouseEvent):
        """Stop dragging when mouse button is released"""
        if event.button() == Qt.MouseButton.LeftButton:
            self.is_dragging = False
            self.last_tile_pos = None


class TileWidget(QWidget):
    """Widget representing a single tile in the grid"""
    
    def __init__(self, x: int, y: int, editor: 'TileEditorWindow' = None, parent=None):
        super().__init__(parent)
        self.x = x
        self.y = y
        self.editor = editor
        self.tile_data: Optional[TileData] = None
        self.setFixedSize(TILE_SIZE, TILE_SIZE)
        self.setStyleSheet("""
            QWidget {
                border: 1px solid #5a4a3a;
                background-color: #8b7355;
            }
        """)
    
    def set_tile_data(self, tile_data: Optional[TileData]):
        """Set the tile data and update display"""
        self.tile_data = tile_data
        self.update()
    
    def paintEvent(self, event):
        """Draw the tile"""
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        
        if self.tile_data is None:
            # Default dirt color for empty tiles
            painter.fillRect(self.rect(), QColor(139, 115, 85))  # Brown earth tone
        else:
            tile_type = self.tile_data.tile_type
            
            # Determine tilesheet path based on tile type
            tilesheet_paths = {
                TileType.GRASS: GRASS_TILESHEET_PATH,
                TileType.DIRT: DIRT_TILESHEET_PATH,
                TileType.COBBLESTONE: COBBLESTONE_TILESHEET_PATH,
                TileType.WATER: WATER_TILESHEET_PATH,
            }
            
            tilesheet_path = tilesheet_paths.get(tile_type, DIRT_TILESHEET_PATH)
            full_path = Path(__file__).parent / tilesheet_path
            tilesheet = TilesheetManager.load_tilesheet(full_path)
            
            if tilesheet and not tilesheet.isNull():
                # Calculate source rectangle in tilesheet
                src_x = self.tile_data.x_index * TILESHEET_TILE_SIZE
                src_y = self.tile_data.y_index * TILESHEET_TILE_SIZE
                src_rect = QRect(src_x, src_y, TILESHEET_TILE_SIZE, TILESHEET_TILE_SIZE)
                
                # Draw the tile scaled to widget size
                painter.drawPixmap(self.rect(), tilesheet, src_rect)
            else:
                # Fallback colors if tilesheet not loaded
                fallback_colors = {
                    TileType.GRASS: QColor(50, 150, 50),
                    TileType.DIRT: QColor(139, 115, 85),
                    TileType.COBBLESTONE: QColor(120, 120, 120),
                    TileType.WATER: QColor(50, 100, 200),
                }
                color = fallback_colors.get(tile_type, QColor(139, 115, 85))
                painter.fillRect(self.rect(), color)
        
        # Draw subtle grid border
        pen = QPen(QColor(90, 74, 58), 1)
        painter.setPen(pen)
        painter.drawRect(0, 0, self.width() - 1, self.height() - 1)


class TileEditorWindow(QMainWindow):
    """Main window for the tile editor"""
    
    def __init__(self, map_file: Optional[str] = None):
        super().__init__()
        self.current_tool = Tool.DIRT  # Dirt is now the default
        self.tiles: Dict[Tuple[int, int], TileWidget] = {}
        self.model = TileMapModel()
        self.map_file: Optional[Path] = Path(map_file) if map_file else None
        
        self.setWindowTitle("🌾 Farm Tile Editor")
        self.setGeometry(100, 100, 1100, 850)
        
        # Set application-wide style
        self.setStyleSheet("""
            QMainWindow {
                background-color: #E4D7A1;
            }
            QGroupBox {
                font-weight: bold;
                border: 2px solid #5a4a3a;
                border-radius: 8px;
                margin-top: 10px;
                padding-top: 15px;
                background-color: #8b7355;
            }
            QGroupBox::title {
                subcontrol-origin: margin;
                left: 10px;
                padding: 0 5px;
                color: #5a4a3a;
            }
        """)
        
        self._setup_ui()
        
        # Load map if provided
        if map_file and Path(map_file).exists():
            self.load_map(map_file)
        else:
            self._initialize_empty_map()
    
    def _setup_ui(self):
        """Set up the user interface"""
        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        
        main_layout = QHBoxLayout()
        central_widget.setLayout(main_layout)
        
        # Create tools panel (left side)
        tools_panel = self._create_right_panel()
        main_layout.addWidget(tools_panel, stretch=0)
        
        # Create tile grid (right side)
        grid_widget = self._create_tile_grid()
        main_layout.addWidget(grid_widget, stretch=1)
    
    def _create_tile_grid(self) -> QWidget:
        """Create the 20x20 tile grid"""
        outer_container = QWidget()
        layout = QVBoxLayout()
        outer_container.setLayout(layout)
        layout.setSpacing(10)
        layout.setContentsMargins(15, 15, 15, 15)
        
        # Calculate exact grid size (used for banner width too)
        grid_size = MAP_WIDTH * TILE_SIZE  # 20 * 32 = 640
        
        # Title with farm theme - width matches grid
        title_frame = QFrame()
        title_frame.setFixedWidth(grid_size + 6)  # Match grid width + border (same as scroll area)
        title_frame.setMaximumHeight(50)  # Limit the height to make it thinner
        title_frame.setStyleSheet("""
            QFrame {
                background: #3E8948;
                border: 3px solid #5a4a3a;
                border-radius: 10px;
                padding: 3px;
            }
        """)
        title_layout = QVBoxLayout()
        title_layout.setSpacing(0)  # No spacing between title and subtitle
        title_layout.setContentsMargins(3, 3, 3, 3)  # Minimal margins
        title_frame.setLayout(title_layout)
        
        title = QLabel("🌾 Farm Map Editor")
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)
        title.setStyleSheet("""
            QLabel {
                font-size: 18px;
                font-weight: bold;
                color: white;
                padding: 2px;
                border: none;
                background: transparent;
            }
        """)
        title_layout.addWidget(title)
        
        layout.addWidget(title_frame)
        
        # Scroll area for grid - size to match grid exactly (plus 6px for 3px border on each side)
        scroll = QScrollArea()
        scroll.setWidgetResizable(False)  # Don't resize, we want exact size
        scroll.setFixedSize(grid_size + 6, grid_size + 6)
        scroll.setStyleSheet("""
            QScrollArea {
                border: 3px solid #8b7355;
                border-radius: 8px;
                background-color: #d4c5b9;
            }
            QScrollBar:vertical {
                background-color: #c4b5a9;
                width: 15px;
                border-radius: 7px;
            }
            QScrollBar::handle:vertical {
                background-color: #8b7355;
                border-radius: 7px;
                min-height: 30px;
            }
            QScrollBar::handle:vertical:hover {
                background-color: #6b5a4a;
            }
        """)
        
        # Create container widget that handles mouse events - exact grid size
        tilemap_container = TileMapContainer(self)
        tilemap_container.setFixedSize(grid_size, grid_size)
        
        # Grid widget for layout - fill the container
        grid_widget = QWidget(tilemap_container)
        grid_layout = QGridLayout()
        grid_widget.setLayout(grid_layout)
        grid_layout.setSpacing(0)
        grid_layout.setContentsMargins(0, 0, 0, 0)
        grid_widget.setFixedSize(grid_size, grid_size)
        grid_widget.move(0, 0)
        
        # Create 20x20 grid of tiles
        for y in range(MAP_HEIGHT):
            for x in range(MAP_WIDTH):
                tile = TileWidget(x, y, self, grid_widget)
                self.tiles[(x, y)] = tile
                grid_layout.addWidget(tile, y, x)
        
        scroll.setWidget(tilemap_container)
        layout.addWidget(scroll)
        
        return outer_container
    
    def _create_right_panel(self) -> QWidget:
        """Create the right panel with tools and buttons"""
        panel = QWidget()
        panel.setFixedWidth(280)
        panel.setStyleSheet("""
            QWidget {
                background-color: #E4D7A1;
            }
        """)
        layout = QVBoxLayout()
        layout.setSpacing(15)
        layout.setContentsMargins(15, 15, 15, 15)
        panel.setLayout(layout)
        
        # Tool selection group
        tool_group = QGroupBox("Tools")
        tool_layout = QVBoxLayout()
        tool_layout.setSpacing(12)
        tool_group.setLayout(tool_layout)
        
        # Dirt tool button (default)
        self.dirt_btn = QPushButton("Dirt")
        self.dirt_btn.setCheckable(True)
        self.dirt_btn.setChecked(True)  # Dirt is default
        self.dirt_btn.clicked.connect(lambda: self._set_tool(Tool.DIRT))
        self.dirt_btn.setMinimumHeight(50)
        icons_path = Path(__file__).parent / "assets" / "sprites" / "inventory_ui" / "Icons.png"
        self.dirt_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #8b7355, stop:1 #6b5a4a);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 12px;
                padding-left: 45px;
                border: 3px solid #5a4a3a;
                border-radius: 8px;
                text-align: left;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #9b8365, stop:1 #7b6a5a);
            }
            QPushButton:checked {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #6b5a4a, stop:1 #5a4a3a);
                border: 4px solid #4a3a2a;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #5a4a3a, stop:1 #4a3a2a);
            }
        """)
        tool_layout.addWidget(self.dirt_btn)
        
        # Grass tool button with farm theme
        self.grass_btn = QPushButton("Grass")
        self.grass_btn.setCheckable(True)
        self.grass_btn.clicked.connect(lambda: self._set_tool(Tool.GRASS))
        self.grass_btn.setMinimumHeight(50)
        
        # Try to load icon from Icons.png
        # Icon options: row=5, col=4 (two green leaves) or row=13, col=1 (three larger leaves) or row=15, col=4 (stylized plant)
        icons_path = Path(__file__).parent / "assets" / "sprites" / "inventory_ui" / "Icons.png"
        grass_icon_pixmap = IconManager.get_icon(icons_path, row=5, col=4, size=28)
        if grass_icon_pixmap and not grass_icon_pixmap.isNull():
            grass_icon = QIcon(grass_icon_pixmap)
            self.grass_btn.setIcon(grass_icon)
            self.grass_btn.setIconSize(QSize(28, 28))
        
        self.grass_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #6b8e23, stop:1 #556b2f);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 12px;
                padding-left: 45px;
                border: 3px solid #4a5a1f;
                border-radius: 8px;
                text-align: left;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #7a9e33, stop:1 #657b3f);
            }
            QPushButton:checked {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #556b2f, stop:1 #4a5a1f);
                border: 4px solid #3a4a0f;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #4a5a1f, stop:1 #3a4a0f);
            }
        """)
        tool_layout.addWidget(self.grass_btn)
        
        # Cobblestone tool button
        self.cobblestone_btn = QPushButton("Cobblestone")
        self.cobblestone_btn.setCheckable(True)
        self.cobblestone_btn.clicked.connect(lambda: self._set_tool(Tool.COBBLESTONE))
        self.cobblestone_btn.setMinimumHeight(50)
        self.cobblestone_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #808080, stop:1 #606060);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 12px;
                padding-left: 45px;
                border: 3px solid #505050;
                border-radius: 8px;
                text-align: left;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #909090, stop:1 #707070);
            }
            QPushButton:checked {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #606060, stop:1 #505050);
                border: 4px solid #404040;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #505050, stop:1 #404040);
            }
        """)
        tool_layout.addWidget(self.cobblestone_btn)
        
        # Water tool button
        self.water_btn = QPushButton("Water")
        self.water_btn.setCheckable(True)
        self.water_btn.clicked.connect(lambda: self._set_tool(Tool.WATER))
        self.water_btn.setMinimumHeight(50)
        self.water_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #4a90e2, stop:1 #357abd);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 12px;
                padding-left: 45px;
                border: 3px solid #2a5a9d;
                border-radius: 8px;
                text-align: left;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #5aa0f2, stop:1 #458acd);
            }
            QPushButton:checked {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #357abd, stop:1 #2a5a9d);
                border: 4px solid #1a4a8d;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #2a5a9d, stop:1 #1a4a8d);
            }
        """)
        tool_layout.addWidget(self.water_btn)
        
        # Erase tool button with farm theme
        self.erase_btn = QPushButton("Clear Tile")
        self.erase_btn.setCheckable(True)
        self.erase_btn.clicked.connect(lambda: self._set_tool(Tool.ERASE))
        self.erase_btn.setMinimumHeight(50)
        
        # Load X icon from Icons.png (17th tile = row 2, col 4)
        erase_icon_pixmap = IconManager.get_icon(icons_path, row=2, col=4, size=28)
        if erase_icon_pixmap and not erase_icon_pixmap.isNull():
            erase_icon = QIcon(erase_icon_pixmap)
            self.erase_btn.setIcon(erase_icon)
            self.erase_btn.setIconSize(QSize(28, 28))
        
        self.erase_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #c85a4a, stop:1 #b84a3a);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 12px;
                padding-left: 45px;
                border: 3px solid #a83a2a;
                border-radius: 8px;
                text-align: left;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #d86a5a, stop:1 #c85a4a);
                border: 3px solid #b84a3a;
            }
            QPushButton:checked {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #b84a3a, stop:1 #a83a2a);
                border: 4px solid #983a1a;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #a83a2a, stop:1 #983a1a);
            }
        """)
        tool_layout.addWidget(self.erase_btn)
        
        layout.addWidget(tool_group)
        
        # File operations group
        file_group = QGroupBox("File Operations")
        file_layout = QVBoxLayout()
        file_layout.setSpacing(10)
        file_group.setLayout(file_layout)
        
        # Load button - Golden wheat/harvest theme
        load_btn = QPushButton("Load Map")
        load_btn.setMinimumHeight(45)
        load_btn.clicked.connect(self._load_map_dialog)
        load_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #cd853f, stop:1 #a0522d);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 10px 15px;
                border: 3px solid #8b4513;
                border-radius: 8px;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #dd954f, stop:1 #b0623d);
                border: 3px solid #9b5533;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #a0522d, stop:1 #8b4513);
                border: 3px solid #6b3413;
            }
        """)
        file_layout.addWidget(load_btn)
        
        save_btn = QPushButton("Save Map")
        save_btn.setMinimumHeight(45)
        save_btn.clicked.connect(self._save_map_dialog)
        save_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #cd853f, stop:1 #a0522d);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 10px 15px;
                border: 3px solid #8b4513;
                border-radius: 8px;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #dd954f, stop:1 #b0623d);
                border: 3px solid #9b5533;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #a0522d, stop:1 #8b4513);
                border: 3px solid #6b3413;
            }
        """)
        file_layout.addWidget(save_btn)
        
        # Save As button - Warm terracotta/barn red theme
        save_as_btn = QPushButton("Save As...")
        save_as_btn.setMinimumHeight(45)
        save_as_btn.clicked.connect(self._save_as_map_dialog)
        save_as_btn.setStyleSheet("""
            QPushButton {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #cd853f, stop:1 #a0522d);
                color: white;
                font-weight: bold;
                font-size: 14px;
                padding: 10px 15px;
                border: 3px solid #8b4513;
                border-radius: 8px;
            }
            QPushButton:hover {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #dd954f, stop:1 #b0623d);
                border: 3px solid #9b5533;
            }
            QPushButton:pressed {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 #a0522d, stop:1 #8b4513);
                border: 3px solid #6b3413;
            }
        """)
        file_layout.addWidget(save_as_btn)
        
        layout.addWidget(file_group)
        
        # Instructions with farm theme
        instructions_group = QGroupBox("Instructions")
        instructions_layout = QVBoxLayout()
        instructions_group.setLayout(instructions_layout)
        
        instructions = QLabel(
            "1. Select a tool<br>"
            "2. Click and drag on tiles to paint<br>"
            "3. Save your farm map when done!"
        )
        instructions.setWordWrap(True)
        instructions.setStyleSheet("""
            QLabel {
                padding: 12px;
                background-color: #E4D7A1;
                border-radius: 6px;
                color: #5a4a3a;
                font-size: 12px;
                line-height: 1.6;
            }
        """)
        instructions_layout.addWidget(instructions)
        layout.addWidget(instructions_group)
        
        layout.addStretch()
        
        return panel
    
    def _set_tool(self, tool: Tool):
        """Set the current tool"""
        self.current_tool = tool
        self.dirt_btn.setChecked(tool == Tool.DIRT)
        self.grass_btn.setChecked(tool == Tool.GRASS)
        self.cobblestone_btn.setChecked(tool == Tool.COBBLESTONE)
        self.water_btn.setChecked(tool == Tool.WATER)
        self.erase_btn.setChecked(tool == Tool.ERASE)
    
    def on_tile_clicked(self, x: int, y: int):
        """Handle tile click (called by container widget)"""
        if self.current_tool == Tool.DIRT:
            self._place_dirt(x, y)
        elif self.current_tool == Tool.GRASS:
            self._place_grass(x, y)
        elif self.current_tool == Tool.COBBLESTONE:
            self._place_cobblestone(x, y)
        elif self.current_tool == Tool.WATER:
            self._place_water(x, y)
        elif self.current_tool == Tool.ERASE:
            self._erase_tile(x, y)
    
    def _place_dirt(self, x: int, y: int):
        """Place a dirt tile"""
        positions = self.model.place_dirt(y, x)
        
        # Update UI for all affected tiles
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _place_grass(self, x: int, y: int):
        """Place a grass tile with autotiling"""
        positions = self.model.place_grass(y, x)
        
        # Update UI for all affected tiles
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _place_cobblestone(self, x: int, y: int):
        """Place a cobblestone tile"""
        positions = self.model.place_cobblestone(y, x)
        
        # Update UI for all affected tiles
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _place_water(self, x: int, y: int):
        """Place a water tile"""
        positions = self.model.place_water(y, x)
        
        # Update UI for all affected tiles
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _erase_tile(self, x: int, y: int):
        """Erase a tile (set to dirt)"""
        positions = self.model.erase_tile(y, x)
        
        # Update UI for erased tile (now dirt)
        tile_data = self.model.get_tile(y, x)
        self.tiles[(x, y)].set_tile_data(tile_data)
        
        # Update UI for affected neighbors
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _initialize_empty_map(self):
        """Initialize map with all dirt tiles"""
        self.model.clear()
        for y in range(MAP_HEIGHT):
            for x in range(MAP_WIDTH):
                tile_data = self.model.get_tile(y, x)
                self.tiles[(x, y)].set_tile_data(tile_data)
    
    def load_map(self, filepath: str):
        """Load a map from JSON file"""
        filepath_obj = Path(filepath)
        
        if not self.model.load_from_file(filepath_obj):
            QMessageBox.warning(
                self, "Warning",
                f"Map dimensions don't match expected ({MAP_WIDTH}x{MAP_HEIGHT})"
            )
            return
        
        # Update UI
        for y in range(MAP_HEIGHT):
            for x in range(MAP_WIDTH):
                tile_data = self.model.get_tile(y, x)
                self.tiles[(x, y)].set_tile_data(tile_data)
        
        self.map_file = filepath_obj
    
    def save_map(self, filepath: str):
        """Save the map to JSON file"""
        filepath_obj = Path(filepath)
        
        if not self.model.save_to_file(filepath_obj):
            QMessageBox.critical(self, "Error", f"Failed to save map")
            return
        
        self.map_file = filepath_obj
        QMessageBox.information(self, "Success", f"Map saved to {filepath}")
    
    def _load_map_dialog(self):
        """Open dialog to load a map"""
        filepath, _ = QFileDialog.getOpenFileName(
            self, "Load Map",
            str(Path(__file__).parent / "assets" / "maps"),
            "JSON Files (*.json);;All Files (*)"
        )
        if filepath:
            self.load_map(filepath)
    
    def _save_map_dialog(self):
        """Save map to current file or prompt for new file"""
        if self.map_file:
            self.save_map(str(self.map_file))
        else:
            self._save_as_map_dialog()
    
    def _save_as_map_dialog(self):
        """Open dialog to save map as new file"""
        filepath, _ = QFileDialog.getSaveFileName(
            self, "Save Map As",
            str(Path(__file__).parent / "assets" / "maps" / "default_map.json"),
            "JSON Files (*.json);;All Files (*)"
        )
        if filepath:
            self.save_map(filepath)


# ============================================================================
# Main Entry Point
# ============================================================================

def main():
    """Main entry point"""
    app = QApplication(sys.argv)
    
    map_file = sys.argv[1] if len(sys.argv) > 1 else None
    
    window = TileEditorWindow(map_file)
    window.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
    window.show()

    
    sys.exit(app.exec())


if __name__ == "__main__":
    main()

