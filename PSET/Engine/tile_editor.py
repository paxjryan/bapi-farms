#!/usr/bin/env python3
"""
Tile Editor using PyQt6
Opens a tile editor window for editing game tile maps.
Press ESC to close the window.
"""

import sys
from PyQt6.QtWidgets import QApplication, QMainWindow, QLabel, QVBoxLayout, QWidget
from PyQt6.QtCore import Qt
from PyQt6.QtGui import QKeyEvent


class TileEditorWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.initUI()
    
    def initUI(self):
        self.setWindowTitle("Tile Editor")
        self.setGeometry(100, 100, 800, 600)
        
        # Create central widget and layout
        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        layout = QVBoxLayout()
        central_widget.setLayout(layout)
        
        # Add a label as placeholder
        label = QLabel("Tile Editor", self)
        label.setAlignment(Qt.AlignmentFlag.AlignCenter)
        label.setStyleSheet("font-size: 36px; font-weight: bold;")
        layout.addWidget(label)
        
        # Add instructions
        instructions = QLabel("Press ESC to close", self)
        instructions.setAlignment(Qt.AlignmentFlag.AlignCenter)
        instructions.setStyleSheet("font-size: 14px; color: gray;")
        layout.addWidget(instructions)
    
    def keyPressEvent(self, event: QKeyEvent):
        """Handle key press events"""
        if event.key() == Qt.Key.Key_Escape:
            self.close()
        super().keyPressEvent(event)


def main():
    app = QApplication(sys.argv)
    window = TileEditorWindow()
    window.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
    window.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
