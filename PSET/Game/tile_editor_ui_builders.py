"""
UI builder functions for creating tile editor components.
"""

from pathlib import Path
from PyQt6.QtWidgets import (
    QWidget, QVBoxLayout, QHBoxLayout, QPushButton, QGridLayout, 
    QLabel, QGroupBox, QScrollArea
)
from PyQt6.QtCore import Qt, QSize
from PyQt6.QtGui import QImage, QPixmap
from PIL import Image

from tile_editor_constants import MAP_WIDTH, MAP_HEIGHT, TILE_SIZE, Tool
from tile_editor_ui_components import TileMapContainer, TileWidget
from tile_editor_ui_styles import (
    APP_STYLE, PANEL_STYLE, SCROLL_AREA_STYLE, TITLE_FALLBACK_STYLE,
    DIRT_BUTTON_STYLE, GRASS_BUTTON_STYLE, COBBLESTONE_BUTTON_STYLE,
    WATER_BUTTON_STYLE, ERASE_BUTTON_STYLE, FILE_BUTTON_STYLE, INSTRUCTIONS_STYLE
)


def create_title_label(grid_size: int) -> QLabel:
    """Create the title label with image or fallback text."""
    title_image_path = Path(__file__).parent / "assets" / "sprites" / "inventory_ui" / "title_inverted.png"
    title_label = QLabel()
    title_label.setAlignment(Qt.AlignmentFlag.AlignCenter)
    title_label.setScaledContents(False)
    
    if title_image_path.exists():
        try:
            img = Image.open(title_image_path)
            target_width = grid_size + 6
            aspect_ratio = img.height / img.width
            target_height = int(target_width * aspect_ratio)
            
            scaled_img = img.resize((target_width, target_height), Image.Resampling.NEAREST)
            img_bytes = scaled_img.tobytes("raw", "RGBA")
            q_image = QImage(img_bytes, target_width, target_height, QImage.Format.Format_RGBA8888)
            pixmap = QPixmap.fromImage(q_image)
            title_label.setPixmap(pixmap)
            title_label.setFixedSize(target_width, target_height)
        except Exception as e:
            print(f"Error loading title image: {e}")
            title_label.setText("🌾 Farm Map Editor")
            title_label.setStyleSheet(TITLE_FALLBACK_STYLE)
    else:
        title_label.setText("🌾 Farm Map Editor")
        title_label.setStyleSheet(TITLE_FALLBACK_STYLE)
    
    return title_label


def create_tool_button(text: str, tool: Tool, style: str, on_click, checked: bool = False) -> QPushButton:
    """Create a tool button with the given style."""
    btn = QPushButton(text)
    btn.setCheckable(True)
    btn.setChecked(checked)
    btn.clicked.connect(on_click)
    btn.setMinimumHeight(50)
    btn.setStyleSheet(style)
    return btn


def create_file_button(text: str, on_click) -> QPushButton:
    """Create a file operation button."""
    btn = QPushButton(text)
    btn.setMinimumHeight(45)
    btn.clicked.connect(on_click)
    btn.setStyleSheet(FILE_BUTTON_STYLE)
    return btn


def create_tile_grid(editor, tiles_dict: dict) -> QWidget:
    """Create the tile grid widget."""
    outer_container = QWidget()
    layout = QVBoxLayout()
    outer_container.setLayout(layout)
    layout.setSpacing(10)
    layout.setContentsMargins(15, 15, 15, 15)
    
    grid_size = MAP_WIDTH * TILE_SIZE
    
    # Title
    title_label = create_title_label(grid_size)
    layout.addWidget(title_label)
    
    # Scroll area
    scroll = QScrollArea()
    scroll.setWidgetResizable(False)
    scroll.setFixedSize(grid_size + 6, grid_size + 6)
    scroll.setStyleSheet(SCROLL_AREA_STYLE)
    
    # Container
    tilemap_container = TileMapContainer(editor)
    tilemap_container.setFixedSize(grid_size, grid_size)
    
    # Grid widget
    grid_widget = QWidget(tilemap_container)
    grid_layout = QGridLayout()
    grid_widget.setLayout(grid_layout)
    grid_layout.setSpacing(0)
    grid_layout.setContentsMargins(0, 0, 0, 0)
    grid_widget.setFixedSize(grid_size, grid_size)
    grid_widget.move(0, 0)
    
    # Create tiles
    for y in range(MAP_HEIGHT):
        for x in range(MAP_WIDTH):
            tile = TileWidget(x, y, editor, grid_widget)
            tiles_dict[(x, y)] = tile
            grid_layout.addWidget(tile, y, x)
    
    scroll.setWidget(tilemap_container)
    layout.addWidget(scroll)
    
    return outer_container


def create_right_panel(editor) -> QWidget:
    """Create the right panel with tools and file operations."""
    panel = QWidget()
    panel.setFixedWidth(280)
    panel.setStyleSheet(PANEL_STYLE)
    layout = QVBoxLayout()
    layout.setSpacing(15)
    layout.setContentsMargins(15, 15, 15, 15)
    panel.setLayout(layout)
    
    # Tools group
    tool_group = QGroupBox("Tools")
    tool_layout = QVBoxLayout()
    tool_layout.setSpacing(12)
    tool_group.setLayout(tool_layout)
    
    # Tool buttons
    editor.dirt_btn = create_tool_button(
        "Dirt", Tool.DIRT, DIRT_BUTTON_STYLE,
        lambda: editor._set_tool(Tool.DIRT), checked=True
    )
    tool_layout.addWidget(editor.dirt_btn)
    
    editor.grass_btn = create_tool_button(
        "Grass", Tool.GRASS, GRASS_BUTTON_STYLE,
        lambda: editor._set_tool(Tool.GRASS)
    )
    tool_layout.addWidget(editor.grass_btn)
    
    editor.cobblestone_btn = create_tool_button(
        "Cobblestone", Tool.COBBLESTONE, COBBLESTONE_BUTTON_STYLE,
        lambda: editor._set_tool(Tool.COBBLESTONE)
    )
    tool_layout.addWidget(editor.cobblestone_btn)
    
    editor.water_btn = create_tool_button(
        "Water", Tool.WATER, WATER_BUTTON_STYLE,
        lambda: editor._set_tool(Tool.WATER)
    )
    tool_layout.addWidget(editor.water_btn)
    
    editor.erase_btn = create_tool_button(
        "Clear Tile", Tool.ERASE, ERASE_BUTTON_STYLE,
        lambda: editor._set_tool(Tool.ERASE)
    )
    tool_layout.addWidget(editor.erase_btn)
    
    layout.addWidget(tool_group)
    
    # File operations group
    file_group = QGroupBox("File Operations")
    file_layout = QVBoxLayout()
    file_layout.setSpacing(10)
    file_group.setLayout(file_layout)
    
    load_btn = create_file_button("Load Map", editor._load_map_dialog)
    file_layout.addWidget(load_btn)
    
    save_btn = create_file_button("Save Map", editor._save_map_dialog)
    file_layout.addWidget(save_btn)
    
    save_as_btn = create_file_button("Save As...", editor._save_as_map_dialog)
    file_layout.addWidget(save_as_btn)
    
    layout.addWidget(file_group)
    
    # Instructions
    instructions_group = QGroupBox("Instructions")
    instructions_layout = QVBoxLayout()
    instructions_group.setLayout(instructions_layout)
    
    instructions = QLabel(
        "1. Select a tool<br>"
        "2. Click and drag on tiles to paint<br>"
        "3. Save your farm map when done!"
    )
    instructions.setWordWrap(True)
    instructions.setStyleSheet(INSTRUCTIONS_STYLE)
    instructions_layout.addWidget(instructions)
    layout.addWidget(instructions_group)
    
    layout.addStretch()
    
    return panel
