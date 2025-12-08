#!/usr/bin/env python3
"""
Interactive tool to rearrange tiles in a tilesheet to match autotiling bitmask order.

This tool provides a visual interface to:
- View all tiles from your current tilesheet
- Drag and drop tiles to assign them to bitmask positions
- See which bitmask value each position represents
- Save the rearranged tilesheet

Usage:
    python3 rearrange_tilesheet_interactive.py [tilesheet_path] [tile_size]
"""

import sys
import numpy as np
from pathlib import Path
from PyQt6.QtWidgets import (QApplication, QMainWindow, QWidget, QVBoxLayout, 
                            QHBoxLayout, QLabel, QPushButton, QGridLayout, 
                            QScrollArea, QMessageBox, QFileDialog)
from PyQt6.QtCore import Qt, QMimeData
from PyQt6.QtGui import QPixmap, QDrag, QPainter, QImage
from PIL import Image

# Bitmask to tile position mapping (matches Autotiler.BITMASK_TO_TILE)
BITMASK_TO_POSITION = {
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

# Descriptions for each bitmask
BITMASK_DESCRIPTIONS = {
    0: "No neighbors",
    1: "North only",
    2: "West only",
    3: "North + West",
    4: "East only",
    5: "North + East",
    6: "West + East",
    7: "North + West + East",
    8: "South only",
    9: "North + South",
    10: "West + South",
    11: "North + West + South",
    12: "East + South",
    13: "North + East + South",
    14: "West + East + South",
    15: "All neighbors",
}


class DraggableTile(QLabel):
    """A tile that can be dragged"""
    
    def __init__(self, pixmap, tile_index, parent=None):
        super().__init__(parent)
        self.setPixmap(pixmap)
        self.tile_index = tile_index
        self.drag_start_position = None
        self.setStyleSheet("""
            QLabel {
                border: 2px solid #333;
                background-color: #555;
            }
            QLabel:hover {
                border: 2px solid #0f0;
            }
        """)
        self.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self.setScaledContents(True)
        self.setFixedSize(64, 64)
        self.setAcceptDrops(False)
    
    def mousePressEvent(self, event):
        if event.button() == Qt.MouseButton.LeftButton:
            self.drag_start_position = event.position().toPoint()
        super().mousePressEvent(event)
    
    def mouseMoveEvent(self, event):
        if not (event.buttons() & Qt.MouseButton.LeftButton):
            super().mouseMoveEvent(event)
            return
        
        if self.drag_start_position is None:
            super().mouseMoveEvent(event)
            return
        
        if ((event.position().toPoint() - self.drag_start_position).manhattanLength() < 
            QApplication.startDragDistance()):
            super().mouseMoveEvent(event)
            return
        
        drag = QDrag(self)
        mime_data = QMimeData()
        mime_data.setText(str(self.tile_index))
        
        pixmap = self.pixmap()
        if pixmap:
            drag.setMimeData(mime_data)
            drag.setPixmap(pixmap)
            drag.setHotSpot(event.position().toPoint() - self.rect().topLeft())
            
            drag.exec(Qt.DropAction.CopyAction)


class DroppableTile(QLabel):
    """A target position that can receive dropped tiles"""
    
    def __init__(self, bitmask_value, parent=None):
        super().__init__(parent)
        self.bitmask_value = bitmask_value
        self.assigned_tile_index = None
        self.assigned_pixmap = None
        self.setFixedSize(80, 80)
        self.setAcceptDrops(True)
        self.setStyleSheet("""
            QLabel {
                border: 2px dashed #888;
                background-color: #333;
                color: white;
            }
            QLabel:hover {
                border: 2px solid #0ff;
            }
        """)
        self.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self._update_display()
    
    def _update_display(self):
        if self.assigned_pixmap:
            self.setPixmap(self.assigned_pixmap.scaled(76, 76, 
                Qt.AspectRatioMode.KeepAspectRatio,
                Qt.TransformationMode.SmoothTransformation))
        else:
            self.setText(f"Bitmask {self.bitmask_value}\n{BITMASK_DESCRIPTIONS[self.bitmask_value]}")
    
    def dragEnterEvent(self, event):
        if event.mimeData().hasText():
            event.setDropAction(Qt.DropAction.CopyAction)
            event.accept()
        else:
            event.ignore()
    
    def dragMoveEvent(self, event):
        if event.mimeData().hasText():
            event.setDropAction(Qt.DropAction.CopyAction)
            event.accept()
        else:
            event.ignore()
    
    def dropEvent(self, event):
        if event.mimeData().hasText():
            tile_index = int(event.mimeData().text())
            # Get the pixmap from the source widget
            source_widget = event.source()
            if source_widget and hasattr(source_widget, 'pixmap'):
                pixmap = source_widget.pixmap()
                if pixmap:
                    self.assigned_tile_index = tile_index
                    self.assigned_pixmap = pixmap
                    self._update_display()
                    event.setDropAction(Qt.DropAction.CopyAction)
                    event.accept()
                    return
        event.ignore()
    
    def mousePressEvent(self, event):
        if event.button() == Qt.MouseButton.RightButton:
            # Right-click to clear
            self.assigned_tile_index = None
            self.assigned_pixmap = None
            self._update_display()
        super().mousePressEvent(event)


class TileRearrangerWindow(QMainWindow):
    """Main window for the interactive tile rearranger"""
    
    def __init__(self, tilesheet_path=None, tile_size=16):
        super().__init__()
        self.tilesheet_path = tilesheet_path
        self.tile_size = tile_size
        self.tiles = []
        self.target_tiles = {}  # bitmask_value -> DroppableTile
        self.initUI()
    
    def initUI(self):
        self.setWindowTitle("Interactive Tile Rearranger")
        self.setGeometry(100, 100, 1200, 800)
        
        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        main_layout = QVBoxLayout()
        central_widget.setLayout(main_layout)
        
        # Top: Horizontal layout for panels
        panels_layout = QHBoxLayout()
        
        # Left side: Source tiles
        source_panel = self._create_source_panel()
        panels_layout.addWidget(source_panel, 1)
        
        # Right side: Target grid
        target_panel = self._create_target_panel()
        panels_layout.addWidget(target_panel, 1)
        
        main_layout.addLayout(panels_layout, 1)
        
        # Bottom: Buttons
        button_widget = QWidget()
        button_layout = QHBoxLayout()
        button_widget.setLayout(button_layout)
        
        open_btn = QPushButton("Open Tilesheet")
        open_btn.clicked.connect(self._open_tilesheet)
        button_layout.addWidget(open_btn)
        
        save_btn = QPushButton("Save Rearranged Tilesheet")
        save_btn.setStyleSheet("""
            QPushButton {
                background-color: #4CAF50;
                color: white;
                font-size: 16px;
                font-weight: bold;
                padding: 10px;
                border-radius: 5px;
            }
            QPushButton:hover {
                background-color: #45a049;
            }
        """)
        save_btn.clicked.connect(self._save_tilesheet)
        button_layout.addWidget(save_btn)
        
        main_layout.addWidget(button_widget)
    
    def _create_source_panel(self):
        """Create panel showing source tiles"""
        panel = QWidget()
        layout = QVBoxLayout()
        panel.setLayout(layout)
        
        title = QLabel("Source Tiles\n(Drag to target positions)")
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)
        title.setStyleSheet("font-size: 14px; font-weight: bold; padding: 5px;")
        layout.addWidget(title)
        
        scroll = QScrollArea()
        scroll_widget = QWidget()
        scroll_layout = QGridLayout()
        scroll_widget.setLayout(scroll_layout)
        
        if self.tilesheet_path and Path(self.tilesheet_path).exists():
            self._load_tilesheet(scroll_layout)
        else:
            no_file_label = QLabel("No tilesheet loaded.\nUse: File -> Open Tilesheet")
            no_file_label.setAlignment(Qt.AlignmentFlag.AlignCenter)
            scroll_layout.addWidget(no_file_label)
        
        scroll.setWidget(scroll_widget)
        scroll.setWidgetResizable(True)
        layout.addWidget(scroll)
        
        return panel
    
    def _create_target_panel(self):
        """Create panel showing target bitmask grid"""
        panel = QWidget()
        layout = QVBoxLayout()
        panel.setLayout(layout)
        
        title = QLabel("Target Grid (4x4 for Autotiling)\n(Drop tiles here)")
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)
        title.setStyleSheet("font-size: 14px; font-weight: bold; padding: 5px;")
        layout.addWidget(title)
        
        grid_widget = QWidget()
        grid_layout = QGridLayout()
        grid_widget.setLayout(grid_layout)
        grid_layout.setSpacing(5)
        
        # Create target positions in bitmask order
        for bitmask_value in range(16):
            x, y = BITMASK_TO_POSITION[bitmask_value]
            target_tile = DroppableTile(bitmask_value)
            self.target_tiles[bitmask_value] = target_tile
            grid_layout.addWidget(target_tile, y, x)
        
        layout.addWidget(grid_widget)
        layout.addStretch()
        
        return panel
    
    def _open_tilesheet(self):
        """Open a tilesheet file"""
        file_path, _ = QFileDialog.getOpenFileName(
            self, "Open Tilesheet",
            str(Path(__file__).parent / "assets" / "sprites" / "Tiles" / "Grass"),
            "Image Files (*.bmp *.png *.jpg);;All Files (*)"
        )
        
        if file_path:
            self.tilesheet_path = Path(file_path)
            # Reload the UI by recreating the source panel
            self._reload_source_panel()
    
    def _reload_source_panel(self):
        """Reload the source panel with new tilesheet"""
        # Find the source panel in the main layout
        central = self.centralWidget()
        main_layout = central.layout()
        
        # Get the panels layout (first item in main_layout)
        panels_layout = main_layout.itemAt(0).layout()
        
        # Get the source panel (first item in panels_layout)
        source_panel_item = panels_layout.itemAt(0)
        if source_panel_item:
            old_panel = source_panel_item.widget()
            old_panel.deleteLater()
        
        # Create new source panel
        new_source_panel = self._create_source_panel()
        panels_layout.insertWidget(0, new_source_panel)
    
    def _load_tilesheet(self, layout):
        """Load tiles from tilesheet and display them"""
        if not self.tilesheet_path or not self.tilesheet_path.exists():
            return
        
        tilesheet = QPixmap(str(self.tilesheet_path))
        width = tilesheet.width()
        height = tilesheet.height()
        
        tiles_per_row = width // self.tile_size
        tiles_per_col = height // self.tile_size
        
        self.tiles = []
        for row in range(tiles_per_col):
            for col in range(tiles_per_row):
                x = col * self.tile_size
                y = row * self.tile_size
                tile_pixmap = tilesheet.copy(x, y, self.tile_size, self.tile_size)
                
                scaled_pixmap = tile_pixmap.scaled(64, 64,
                    Qt.AspectRatioMode.KeepAspectRatio,
                    Qt.TransformationMode.SmoothTransformation)
                
                tile_index = len(self.tiles)
                draggable_tile = DraggableTile(scaled_pixmap, tile_index)
                self.tiles.append({
                    'index': tile_index,
                    'pixmap': tile_pixmap,
                    'source_pos': (col, row)
                })
                
                layout.addWidget(draggable_tile, row, col)
    
    def _save_tilesheet(self):
        """Save the rearranged tilesheet"""
        # Check if all positions are filled
        missing = []
        for bitmask in range(16):
            if self.target_tiles[bitmask].assigned_tile_index is None:
                missing.append(bitmask)
        
        if missing:
            QMessageBox.warning(self, "Incomplete", 
                f"Please assign tiles to all positions.\nMissing: {missing}")
            return
        
        # Ask for output path (default to PNG for transparency support)
        default_path = str(Path(self.tilesheet_path).parent / "Grass_Tiles_1_rearranged.png")
        output_path, _ = QFileDialog.getSaveFileName(
            self, "Save Rearranged Tilesheet", 
            default_path,
            "PNG Files (*.png);;BMP Files (*.bmp);;All Files (*)"
        )
        
        if not output_path:
            return
        
        # Determine if output format supports transparency
        output_ext = Path(output_path).suffix.lower()
        supports_transparency = output_ext in ['.png']
        
        # Create output image with transparent background
        output_size = 4 * self.tile_size
        if supports_transparency:
            output_img = Image.new('RGBA', (output_size, output_size), color=(0, 0, 0, 0))
        else:
            output_img = Image.new('RGB', (output_size, output_size), color='black')
        
        # Place tiles in bitmask order
        for bitmask_value in range(16):
            target_tile = self.target_tiles[bitmask_value]
            tile_index = target_tile.assigned_tile_index
            tile_data = self.tiles[tile_index]
            
            # Convert QPixmap to PIL Image
            pixmap = tile_data['pixmap']
            qimg = pixmap.toImage()
            
            # Convert QImage to PIL Image (preserve alpha channel)
            width = qimg.width()
            height = qimg.height()
            ptr = qimg.bits()
            ptr.setsize(qimg.sizeInBytes())
            arr = np.frombuffer(ptr, np.uint8).reshape((height, width, 4))
            
            # Convert to RGBA if transparency is supported, otherwise RGB
            if supports_transparency:
                # Preserve alpha channel
                pil_img = Image.fromarray(arr, 'RGBA')
            else:
                # Convert to RGB (no transparency)
                pil_img = Image.fromarray(arr[:, :, :3], 'RGB')
            
            # Place in output (use alpha channel if available)
            x, y = BITMASK_TO_POSITION[bitmask_value]
            dest_x = x * self.tile_size
            dest_y = y * self.tile_size
            
            if supports_transparency and pil_img.mode == 'RGBA':
                # Paste with alpha channel preserved
                output_img.paste(pil_img, (dest_x, dest_y), pil_img)
            else:
                # Paste without alpha
                output_img.paste(pil_img, (dest_x, dest_y))
        
        # Save
        output_img.save(output_path)
        QMessageBox.information(self, "Success", 
            f"Rearranged tilesheet saved to:\n{output_path}")


def main():
    app = QApplication(sys.argv)
    
    tilesheet_path = sys.argv[1] if len(sys.argv) > 1 else None
    tile_size = int(sys.argv[2]) if len(sys.argv) > 2 else 16
    
    if tilesheet_path:
        tilesheet_path = Path(tilesheet_path)
        if not tilesheet_path.exists():
            print(f"Error: Tilesheet not found: {tilesheet_path}")
            sys.exit(1)
    
    window = TileRearrangerWindow(tilesheet_path, tile_size)
    window.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()

