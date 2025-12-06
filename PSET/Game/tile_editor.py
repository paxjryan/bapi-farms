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
    QFileDialog, QMessageBox, QGroupBox, QScrollArea
)
from PyQt6.QtCore import Qt, QSize, QRect
from PyQt6.QtGui import QPainter, QColor, QPen, QBrush, QPixmap, QMouseEvent, QImage
from PIL import Image

# ============================================================================
# Constants
# ============================================================================

MAP_WIDTH = 20
MAP_HEIGHT = 20
TILE_SIZE = 32
TILESHEET_TILE_SIZE = 16  # Size of each tile in the tilesheet
GRASS_TILESHEET_PATH = "assets/sprites/Tiles/Grass/Grass_fourth.png"


# ============================================================================
# Enums and Data Classes
# ============================================================================

class Tool(Enum):
    """Available tools in the editor"""
    GRASS = "grass"
    ERASE = "erase"


class TileType(Enum):
    """Types of tiles that can be placed"""
    GRASS = "grass"
    EMPTY = None


@dataclass
class TileData:
    """Represents tile data in the map"""
    tile_type: Optional[TileType]
    x_index: int = 0
    y_index: int = 0
    
    def to_dict(self) -> Dict:
        """Convert to dictionary for JSON serialization"""
        return {
            'xIndex': self.x_index,
            'yIndex': self.y_index
        }
    
    @classmethod
    def from_dict(cls, data: Dict) -> 'TileData':
        """Create from dictionary (JSON deserialization)"""
        x_index = data.get('xIndex', 0)
        y_index = data.get('yIndex', 0)
        # Determine tile type based on indices (non-zero = grass)
        tile_type = TileType.GRASS if (x_index != 0 or y_index != 0) else TileType.EMPTY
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
    
    _cache: Optional[QPixmap] = None
    
    @classmethod
    def load_tilesheet(cls, filepath: Path) -> Optional[QPixmap]:
        """Load the tilesheet image, using cache if available"""
        if cls._cache is not None:
            return cls._cache
        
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
            cls._cache = QPixmap.fromImage(q_image)
            return cls._cache
            
        except Exception as e:
            print(f"Error loading tilesheet: {e}")
            return None
    
    @classmethod
    def clear_cache(cls):
        """Clear the tilesheet cache (useful for testing or reloading)"""
        cls._cache = None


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
            tile_row = [tile.to_dict() if tile else {'xIndex': 0, 'yIndex': 0} 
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
    
    def place_grass(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Place a grass tile and return positions that need updating"""
        # Create grass tile (will be updated with correct indices)
        self.tilemap[row][col] = TileData(tile_type=TileType.GRASS)
        
        # Get positions to update
        positions = Autotiler.get_neighbors_to_update(
            self.tilemap, row, col, TileType.GRASS
        )
        
        # Update all affected tiles with correct autotile indices
        for r, c in positions:
            bitmask = Autotiler.calculate_bitmask(self.tilemap, r, c, TileType.GRASS)
            x_idx, y_idx = Autotiler.get_tile_indices(bitmask)
            self.tilemap[r][c] = TileData(
                tile_type=TileType.GRASS,
                x_index=x_idx,
                y_index=y_idx
            )
        
        return positions
    
    def erase_tile(self, row: int, col: int) -> List[Tuple[int, int]]:
        """Erase a tile and return positions that need updating"""
        old_tile = self.tilemap[row][col]
        old_type = old_tile.tile_type if old_tile else None
        
        # Erase the tile
        self.tilemap[row][col] = None
        
        # If it was grass, update neighbors
        positions_to_update = []
        if old_type == TileType.GRASS:
            neighbors = [
                (row - 1, col),  # North
                (row, col - 1),  # West
                (row, col + 1),  # East
                (row + 1, col),  # South
            ]
            
            for r, c in neighbors:
                if (0 <= r < MAP_HEIGHT and 0 <= c < MAP_WIDTH and
                    self.tilemap[r][c] is not None and
                    self.tilemap[r][c].tile_type == TileType.GRASS):
                    positions_to_update.append((r, c))
                    
                    # Recalculate autotile for this neighbor
                    bitmask = Autotiler.calculate_bitmask(self.tilemap, r, c, TileType.GRASS)
                    x_idx, y_idx = Autotiler.get_tile_indices(bitmask)
                    self.tilemap[r][c] = TileData(
                        tile_type=TileType.GRASS,
                        x_index=x_idx,
                        y_index=y_idx
                    )
        
        return positions_to_update
    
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
                            self.tilemap[y][x] = tile_data if tile_data.tile_type != TileType.EMPTY else None
                        else:
                            self.tilemap[y][x] = None
                else:
                    for x in range(MAP_WIDTH):
                        self.tilemap[y][x] = None
            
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
        """Clear all tiles"""
        self.tilemap = [[None for _ in range(MAP_WIDTH)] for _ in range(MAP_HEIGHT)]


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
        self.setStyleSheet("border: 1px solid #888; background-color: #333;")
    
    def set_tile_data(self, tile_data: Optional[TileData]):
        """Set the tile data and update display"""
        self.tile_data = tile_data
        self.update()
    
    @property
    def is_grass(self) -> bool:
        """Check if this tile is grass"""
        return self.tile_data is not None and self.tile_data.tile_type == TileType.GRASS
    
    def paintEvent(self, event):
        """Draw the tile"""
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        
        # Draw background
        if not self.is_grass:
            painter.fillRect(self.rect(), QColor(100, 100, 100))
        else:
            # Draw the actual tile from the tilesheet
            tilesheet_path = Path(__file__).parent / GRASS_TILESHEET_PATH
            tilesheet = TilesheetManager.load_tilesheet(tilesheet_path)
            
            if tilesheet and not tilesheet.isNull():
                # Calculate source rectangle in tilesheet
                src_x = self.tile_data.x_index * TILESHEET_TILE_SIZE
                src_y = self.tile_data.y_index * TILESHEET_TILE_SIZE
                src_rect = QRect(src_x, src_y, TILESHEET_TILE_SIZE, TILESHEET_TILE_SIZE)
                
                # Draw the tile scaled to widget size
                painter.drawPixmap(self.rect(), tilesheet, src_rect)
            else:
                # Fallback to green tint if tilesheet not loaded
                painter.fillRect(self.rect(), QColor(50, 150, 50))
        
        # Draw grid border
        pen = QPen(QColor(150, 150, 150), 1)
        painter.setPen(pen)
        painter.drawRect(0, 0, self.width() - 1, self.height() - 1)


class TileEditorWindow(QMainWindow):
    """Main window for the tile editor"""
    
    def __init__(self, map_file: Optional[str] = None):
        super().__init__()
        self.current_tool = Tool.GRASS
        self.tiles: Dict[Tuple[int, int], TileWidget] = {}
        self.model = TileMapModel()
        self.map_file: Optional[Path] = Path(map_file) if map_file else None
        
        self.setWindowTitle("Tile Editor")
        self.setGeometry(100, 100, 1000, 800)
        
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
        
        # Title
        title = QLabel("Tile Map")
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)
        title.setStyleSheet("font-size: 16px; font-weight: bold; padding: 10px;")
        layout.addWidget(title)
        
        # Scroll area for grid
        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setMinimumSize(700, 700)
        
        # Create container widget that handles mouse events
        tilemap_container = TileMapContainer(self)
        tilemap_container.setFixedSize(MAP_WIDTH * TILE_SIZE, MAP_HEIGHT * TILE_SIZE)
        
        # Grid widget for layout
        grid_widget = QWidget(tilemap_container)
        grid_layout = QGridLayout()
        grid_widget.setLayout(grid_layout)
        grid_layout.setSpacing(0)
        grid_layout.setContentsMargins(0, 0, 0, 0)
        grid_widget.setGeometry(0, 0, MAP_WIDTH * TILE_SIZE, MAP_HEIGHT * TILE_SIZE)
        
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
        panel.setFixedWidth(250)
        layout = QVBoxLayout()
        panel.setLayout(layout)
        
        # Title
        title = QLabel("Tools")
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)
        title.setStyleSheet("font-size: 16px; font-weight: bold; padding: 10px;")
        layout.addWidget(title)
        
        # Tool selection group
        tool_group = QGroupBox("Select Tool")
        tool_layout = QVBoxLayout()
        tool_group.setLayout(tool_layout)
        
        # Grass tool button
        self.grass_btn = QPushButton("Grass")
        self.grass_btn.setCheckable(True)
        self.grass_btn.setChecked(True)
        self.grass_btn.clicked.connect(lambda: self._set_tool(Tool.GRASS))
        self.grass_btn.setStyleSheet("""
            QPushButton {
                background-color: #4CAF50;
                color: white;
                font-weight: bold;
                padding: 10px;
                border: 2px solid #45a049;
            }
            QPushButton:checked {
                background-color: #45a049;
                border: 3px solid #2e7d32;
            }
        """)
        tool_layout.addWidget(self.grass_btn)
        
        # Erase tool button
        self.erase_btn = QPushButton("Erase")
        self.erase_btn.setCheckable(True)
        self.erase_btn.clicked.connect(lambda: self._set_tool(Tool.ERASE))
        self.erase_btn.setStyleSheet("""
            QPushButton {
                background-color: #f44336;
                color: white;
                font-weight: bold;
                padding: 10px;
                border: 2px solid #da190b;
            }
            QPushButton:checked {
                background-color: #da190b;
                border: 3px solid #c62828;
            }
        """)
        tool_layout.addWidget(self.erase_btn)
        
        layout.addWidget(tool_group)
        
        # File operations group
        file_group = QGroupBox("File Operations")
        file_layout = QVBoxLayout()
        file_group.setLayout(file_layout)
        
        # Load button
        load_btn = QPushButton("Load Map")
        load_btn.clicked.connect(self._load_map_dialog)
        file_layout.addWidget(load_btn)
        
        # Save button
        save_btn = QPushButton("Save Map")
        save_btn.clicked.connect(self._save_map_dialog)
        file_layout.addWidget(save_btn)
        
        # Save As button
        save_as_btn = QPushButton("Save As...")
        save_as_btn.clicked.connect(self._save_as_map_dialog)
        file_layout.addWidget(save_as_btn)
        
        layout.addWidget(file_group)
        
        # Instructions
        instructions = QLabel(
            "Instructions:\n\n"
            "1. Select a tool (Grass or Erase)\n"
            "2. Click on tiles in the grid to edit\n"
            "3. Grass tiles will autotile based on neighbors\n"
            "4. Save your map to JSON format"
        )
        instructions.setWordWrap(True)
        instructions.setStyleSheet("padding: 10px; background-color: #f0f0f0; border-radius: 5px;")
        layout.addWidget(instructions)
        
        layout.addStretch()
        
        return panel
    
    def _set_tool(self, tool: Tool):
        """Set the current tool"""
        self.current_tool = tool
        self.grass_btn.setChecked(tool == Tool.GRASS)
        self.erase_btn.setChecked(tool == Tool.ERASE)
    
    def on_tile_clicked(self, x: int, y: int):
        """Handle tile click (called by container widget)"""
        if self.current_tool == Tool.GRASS:
            self._place_grass(x, y)
        elif self.current_tool == Tool.ERASE:
            self._erase_tile(x, y)
    
    def _place_grass(self, x: int, y: int):
        """Place a grass tile with autotiling"""
        positions = self.model.place_grass(y, x)
        
        # Update UI for all affected tiles
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _erase_tile(self, x: int, y: int):
        """Erase a tile (set to empty)"""
        positions = self.model.erase_tile(y, x)
        
        # Update UI for erased tile
        self.tiles[(x, y)].set_tile_data(None)
        
        # Update UI for affected neighbors
        for row, col in positions:
            if 0 <= col < MAP_WIDTH and 0 <= row < MAP_HEIGHT:
                tile_data = self.model.get_tile(row, col)
                self.tiles[(col, row)].set_tile_data(tile_data)
    
    def _initialize_empty_map(self):
        """Initialize map with all empty tiles"""
        self.model.clear()
        for y in range(MAP_HEIGHT):
            for x in range(MAP_WIDTH):
                self.tiles[(x, y)].set_tile_data(None)
    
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

