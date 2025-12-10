#!/usr/bin/env python3
"""
Tile Editor for the game engine - Main window.

This is the main entry point. UI components, styles, and builders are in separate modules.
"""

import sys
from pathlib import Path
from typing import Optional, Dict, Tuple

from PyQt6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, 
    QHBoxLayout, QMessageBox, QFileDialog
)
from PyQt6.QtCore import Qt

from tile_editor_constants import Tool, MAP_WIDTH, MAP_HEIGHT
from tile_editor_models import TileMapModel
from tile_editor_ui_builders import create_tile_grid, create_right_panel
from tile_editor_ui_styles import APP_STYLE
from tile_editor_ui_components import TileWidget


class TileEditorWindow(QMainWindow):
    """Main window for the tile editor"""
    
    def __init__(self, map_file: Optional[str] = None):
        super().__init__()
        self.current_tool = Tool.DIRT
        self.tiles: Dict[Tuple[int, int], TileWidget] = {}
        self.model = TileMapModel()
        self.map_file: Optional[Path] = Path(map_file) if map_file else None
        
        self.setWindowTitle("Bapi Farm Tile Editor")
        self.setGeometry(100, 100, 1100, 850)
        self.setStyleSheet(APP_STYLE)
        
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
        
        # Create tools panel
        tools_panel = create_right_panel(self)
        main_layout.addWidget(tools_panel, stretch=0)
        
        # Create tile grid
        grid_widget = create_tile_grid(self, self.tiles)
        main_layout.addWidget(grid_widget, stretch=1)
    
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
        self._update_tiles(positions)
    
    def _place_grass(self, x: int, y: int):
        """Place a grass tile with autotiling"""
        positions = self.model.place_grass(y, x)
        self._update_tiles(positions)
    
    def _place_cobblestone(self, x: int, y: int):
        """Place a cobblestone tile"""
        positions = self.model.place_cobblestone(y, x)
        self._update_tiles(positions)
    
    def _place_water(self, x: int, y: int):
        """Place a water tile"""
        positions = self.model.place_water(y, x)
        self._update_tiles(positions)
    
    def _erase_tile(self, x: int, y: int):
        """Erase a tile (set to dirt)"""
        positions = self.model.erase_tile(y, x)
        # Update erased tile
        tile_data = self.model.get_tile(y, x)
        self.tiles[(x, y)].set_tile_data(tile_data)
        # Update affected neighbors
        self._update_tiles(positions)
    
    def _update_tiles(self, positions: list):
        """Update UI for a list of tile positions"""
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
