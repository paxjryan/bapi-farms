"""
UI stylesheet definitions for the tile editor.
"""


# Application-wide styles
APP_STYLE = """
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
"""

# Panel styles
PANEL_STYLE = """
    QWidget {
        background-color: #E4D7A1;
    }
"""

# Scroll area styles
SCROLL_AREA_STYLE = """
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
"""

# Title label fallback style
TITLE_FALLBACK_STYLE = """
    QLabel {
        font-size: 18px;
        font-weight: bold;
        color: white;
        padding: 2px;
        border: none;
        background: transparent;
    }
"""

# Tool button styles
DIRT_BUTTON_STYLE = """
    QPushButton {
        background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
            stop:0 #8b7355, stop:1 #6b5a4a);
        color: white;
        font-weight: bold;
        font-size: 14px;
        padding: 12px;
        border: 3px solid #5a4a3a;
        border-radius: 8px;
        text-align: center;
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
"""

GRASS_BUTTON_STYLE = """
    QPushButton {
        background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
            stop:0 #6b8e23, stop:1 #556b2f);
        color: white;
        font-weight: bold;
        font-size: 14px;
        padding: 12px;
        border: 3px solid #4a5a1f;
        border-radius: 8px;
        text-align: center;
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
"""

COBBLESTONE_BUTTON_STYLE = """
    QPushButton {
        background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
            stop:0 #808080, stop:1 #606060);
        color: white;
        font-weight: bold;
        font-size: 14px;
        padding: 12px;
        border: 3px solid #505050;
        border-radius: 8px;
        text-align: center;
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
"""

WATER_BUTTON_STYLE = """
    QPushButton {
        background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
            stop:0 #4a90e2, stop:1 #357abd);
        color: white;
        font-weight: bold;
        font-size: 14px;
        padding: 12px;
        border: 3px solid #2a5a9d;
        border-radius: 8px;
        text-align: center;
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
"""

ERASE_BUTTON_STYLE = """
    QPushButton {
        background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
            stop:0 #c85a4a, stop:1 #b84a3a);
        color: white;
        font-weight: bold;
        font-size: 14px;
        padding: 12px;
        border: 3px solid #a83a2a;
        border-radius: 8px;
        text-align: center;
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
"""

# File operation button style (shared by all file buttons)
FILE_BUTTON_STYLE = """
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
"""

# Instructions label style
INSTRUCTIONS_STYLE = """
    QLabel {
        padding: 12px;
        background-color: #E4D7A1;
        border-radius: 6px;
        color: #5a4a3a;
        font-size: 12px;
        line-height: 1.6;
    }
"""
