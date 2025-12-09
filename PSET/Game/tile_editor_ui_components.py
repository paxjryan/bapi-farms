"""
UI components for the tile editor.
"""

from pathlib import Path
from typing import Optional, Tuple
from PyQt6.QtWidgets import QWidget
from PyQt6.QtGui import QPainter, QColor, QPen, QPixmap, QMouseEvent
from PyQt6.QtCore import Qt, QRect

from tile_editor_constants import (
    TILE_SIZE, TILESHEET_TILE_SIZE, MAP_WIDTH, MAP_HEIGHT,
    GRASS_TILESHEET_PATH, DIRT_TILESHEET_PATH, 
    COBBLESTONE_TILESHEET_PATH, WATER_TILESHEET_PATH,
    TileData
)
from tile_editor_managers import TilesheetManager


class TileMapContainer(QWidget):
    """Container widget that handles mouse events for continuous tile placement"""
    
    def __init__(self, editor, parent=None):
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
    
    def __init__(self, x: int, y: int, editor=None, parent=None):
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
        from tile_editor_constants import TileType
        
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        
        if self.tile_data is None:
            # Default dirt color for empty tiles
            painter.fillRect(self.rect(), QColor(139, 115, 85))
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
