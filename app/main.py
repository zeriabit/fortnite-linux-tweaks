
import sys

from PySide6.QtCore import Qt, QThread, Signal
from PySide6.QtWidgets import (
    QApplication,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QPushButton,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)

from app.core.engine import Engine


STYLESHEET = """
QMainWindow { background-color: #0b0e14; }
QWidget {
    color: #c9d1d9;
    font-family: "Inter", sans-serif;
    font-size: 14px;
}
#sidebar {
    background-color: #11161d;
    border-right: 1px solid #252c36;
}
#logo {
    color: #9ece6a;
    font-size: 18px;
    font-weight: bold;
    padding: 20px 12px;
}
#nav-label {
    color: #6e7681;
    font-size: 10px;
    font-weight: bold;
    padding: 12px 12px 5px 12px;
}
QPushButton {
    background-color: transparent;
    color: #aab3c0;
    border: none;
    text-align: left;
    padding: 12px;
    border-radius: 6px;
}
QPushButton:hover {
    background-color: #1c2530;
    color: white;
}
QPushButton:checked {
    background-color: #263b35;
    color: #9ece6a;
    font-weight: bold;
}
#content { background-color: #0b0e14; }
#page-title {
    font-size: 27px;
    font-weight: bold;
    color: white;
}
#page-description {
    color: #8b949e;
    font-size: 13px;
}
#analysis-banner {
    background-color: #192820;
    border: 1px solid #344b3a;
    border-radius: 12px;
}
#section-label {
    color: #9ece6a;
    font-size: 10px;
    font-weight: bold;
    letter-spacing: 1px;
}
#banner-heading {
    color: white;
    font-size: 25px;
    font-weight: bold;
}
#optimisation-card {
    background-color: #141a23;
    border: 1px solid #29313d;
    border-radius: 10px;
}
#card-title {
    color: #9ece6a;
    font-size: 17px;
    font-weight: bold;
}
#card-description {
    color: #8b949e;
    font-size: 12px;
}
#info-panel {
    background-color: #141a23;
    border: 1px solid #29313d;
    border-radius: 10px;
    padding: 15px;
}
#cpu-output {
    color: #c9d1d9;
    font-family: monospace;
    font-size: 13px;
}
#refresh-button {
    background-color: #263b35;
    color: #9ece6a;
    font-weight: bold;
    padding: 10px 18px;
}
"""


class EngineWorker(QThread):
    finished = Signal(str)
    failed = Signal(str)

    def __init__(self, command):
        super().__init__()
        self.command = command

    def run(self):
        try:
            engine = Engine()

            if self.command == "cpu":
                result = engine.get_cpu_info()
            else:
                result = "Unsupported command."

            self.finished.emit(result)

        except Exception as error:
            self.failed.emit(str(error))


class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()

        self.setWindowTitle("Fortnite Linux Tweaks")
        self.resize(1200, 760)
        self.setMinimumSize(950, 600)
        self.setStyleSheet(STYLESHEET)

        self.nav_buttons = []
        self.pages = QStackedWidget()
        self.cpu_worker = None
        self.cpu_output = None
        self.cpu_status = None
        self.cpu_refresh = None

        self.build_ui()

    def build_ui(self):
        central = QWidget()
        self.setCentralWidget(central)

        main_layout = QHBoxLayout(central)
        main_layout.setContentsMargins(0, 0, 0, 0)
        main_layout.setSpacing(0)

        sidebar = QWidget()
        sidebar.setObjectName("sidebar")
        sidebar.setFixedWidth(230)

        sidebar_layout = QVBoxLayout(sidebar)
        sidebar_layout.setContentsMargins(12, 12, 12, 12)
        sidebar_layout.setSpacing(5)

        logo = QLabel("⚡ FORTNITE TWEAKS")
        logo.setObjectName("logo")
        sidebar_layout.addWidget(logo)

        sidebar_layout.addWidget(self.nav_label("WORKSPACE"))

        navigation = [
            "Dashboard", "CPU", "GPU", "Memory",
            "Gaming", "Thermals", "Desktop",
        ]

        for name in navigation:
            self.add_navigation_button(sidebar_layout, name)

        sidebar_layout.addWidget(self.nav_label("MANAGEMENT"))

        for name in ["Backups & Restore", "History", "Settings"]:
            self.add_navigation_button(sidebar_layout, name)

        sidebar_layout.addStretch()

        main_layout.addWidget(sidebar)
        main_layout.addWidget(self.pages, 1)

        self.navigate(self.nav_buttons[0])

    def nav_label(self, text):
        label = QLabel(text)
        label.setObjectName("nav-label")
        return label

    def add_navigation_button(self, layout, name):
        button = QPushButton(name)
        button.setCheckable(True)
        button.clicked.connect(
            lambda checked=False, b=button: self.navigate(b)
        )

        layout.addWidget(button)
        self.nav_buttons.append(button)
        self.pages.addWidget(self.create_page(name))

    def create_page(self, name):
        page = QWidget()
        page.setObjectName("content")

        layout = QVBoxLayout(page)
        layout.setContentsMargins(40, 35, 40, 35)
        layout.setSpacing(20)

        title = QLabel(name)
        title.setObjectName("page-title")
        layout.addWidget(title)

        if name == "Dashboard":
            self.build_dashboard(layout)
        elif name == "CPU":
            self.build_cpu_page(layout)
        else:
            description = QLabel(
                "Manage and inspect your system optimisations."
            )
            description.setObjectName("page-description")
            layout.addWidget(description)

        layout.addStretch()
        return page

    def build_dashboard(self, layout):
        description = QLabel(
            "Your Linux gaming optimisation centre."
        )
        description.setObjectName("page-description")
        layout.addWidget(description)

        banner = QFrame()
        banner.setObjectName("analysis-banner")

        banner_layout = QVBoxLayout(banner)
        banner_layout.setContentsMargins(25, 25, 25, 25)
        banner_layout.setSpacing(10)

        status = QLabel("SYSTEM ANALYSIS")
        status.setObjectName("section-label")

        heading = QLabel("Ready to optimise?")
        heading.setObjectName("banner-heading")

        subtitle = QLabel(
            "Review your system and discover safe, "
            "reversible optimisation opportunities."
        )
        subtitle.setObjectName("page-description")
        subtitle.setWordWrap(True)

        banner_layout.addWidget(status)
        banner_layout.addWidget(heading)
        banner_layout.addWidget(subtitle)

        layout.addWidget(banner)

        section = QLabel("OPTIMISATION AREAS")
        section.setObjectName("section-label")
        layout.addWidget(section)

        grid = QGridLayout()
        grid.setSpacing(15)

        areas = [
            ("CPU", "Processor performance and power management."),
            ("GPU", "Graphics performance and driver capabilities."),
            ("Memory", "Memory pressure and resource management."),
            ("Gaming", "GameMode and gaming-related settings."),
            ("Thermals", "Temperature monitoring and thermal safety."),
            ("Desktop", "Desktop environment and compositor settings."),
        ]

        for index, (title_text, description_text) in enumerate(areas):
            card = QFrame()
            card.setObjectName("optimisation-card")

            card_layout = QVBoxLayout(card)
            card_layout.setContentsMargins(18, 18, 18, 18)

            card_title = QLabel(title_text)
            card_title.setObjectName("card-title")

            card_description = QLabel(description_text)
            card_description.setObjectName("card-description")
            card_description.setWordWrap(True)

            card_layout.addWidget(card_title)
            card_layout.addWidget(card_description)
            card_layout.addStretch()

            grid.addWidget(card, index // 2, index % 2)

        layout.addLayout(grid)

    def build_cpu_page(self, layout):
        description = QLabel(
            "Inspect processor configuration and performance settings."
        )
        description.setObjectName("page-description")
        layout.addWidget(description)

        self.cpu_status = QLabel("CPU inspection has not started.")
        self.cpu_status.setObjectName("section-label")
        layout.addWidget(self.cpu_status)

        panel = QFrame()
        panel.setObjectName("info-panel")

        panel_layout = QVBoxLayout(panel)

        self.cpu_output = QLabel("Waiting for CPU inspection...")
        self.cpu_output.setObjectName("cpu-output")
        self.cpu_output.setTextInteractionFlags(
            Qt.TextInteractionFlag.TextSelectableByMouse
        )
        self.cpu_output.setWordWrap(True)

        panel_layout.addWidget(self.cpu_output)
        layout.addWidget(panel)

        self.cpu_refresh = QPushButton("Refresh CPU Information")
        self.cpu_refresh.setObjectName("refresh-button")
        self.cpu_refresh.clicked.connect(self.inspect_cpu)
        layout.addWidget(self.cpu_refresh, alignment=Qt.AlignmentFlag.AlignLeft)

    def inspect_cpu(self):
        if self.cpu_worker and self.cpu_worker.isRunning():
            return

        self.cpu_status.setText("ANALYSING CPU...")
        self.cpu_output.setText("Reading CPU configuration...")
        self.cpu_refresh.setEnabled(False)

        self.cpu_worker = EngineWorker("cpu")
        self.cpu_worker.finished.connect(self.cpu_inspection_finished)
        self.cpu_worker.failed.connect(self.cpu_inspection_failed)
        self.cpu_worker.finished.connect(self.cpu_worker.deleteLater)
        self.cpu_worker.failed.connect(self.cpu_worker.deleteLater)
        self.cpu_worker.start()

    def cpu_inspection_finished(self, result):
        self.cpu_status.setText("CPU INSPECTION COMPLETE")
        self.cpu_output.setText(result)
        self.cpu_refresh.setEnabled(True)

    def cpu_inspection_failed(self, error):
        self.cpu_status.setText("CPU INSPECTION FAILED")
        self.cpu_output.setText(error)
        self.cpu_refresh.setEnabled(True)

    def navigate(self, selected_button):
        for index, button in enumerate(self.nav_buttons):
            active = button == selected_button
            button.setChecked(active)

            if active:
                self.pages.setCurrentIndex(index)

                if button.text() == "CPU":
                    self.inspect_cpu()


def main():
    app = QApplication(sys.argv)

    window = MainWindow()
    window.show()

    sys.exit(app.exec())


if __name__ == "__main__":
    main()
