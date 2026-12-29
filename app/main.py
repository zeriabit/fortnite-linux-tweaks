"""PySide6 desktop interface for Fortnite Linux Tweaks."""

import sys
from collections.abc import Callable

from PySide6.QtCore import Qt, QThread, Signal
from PySide6.QtWidgets import (
    QApplication,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QPlainTextEdit,
    QPushButton,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)

from app.core.engine import Engine


STYLESHEET = """
QMainWindow, QWidget#content { background-color: #0b0e14; }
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
    padding: 11px 12px;
    border-radius: 6px;
}
QPushButton:hover { background-color: #1c2530; color: white; }
QPushButton:checked {
    background-color: #263b35;
    color: #9ece6a;
    font-weight: bold;
}
QPushButton:disabled { color: #59616d; }
#page-title { font-size: 27px; font-weight: bold; color: white; }
#page-description { color: #8b949e; font-size: 13px; }
#section-label {
    color: #9ece6a;
    font-size: 10px;
    font-weight: bold;
    letter-spacing: 1px;
}
#analysis-banner {
    background-color: #192820;
    border: 1px solid #344b3a;
    border-radius: 12px;
}
#banner-heading { color: white; font-size: 25px; font-weight: bold; }
#optimisation-card {
    background-color: #141a23;
    border: 1px solid #29313d;
    border-radius: 10px;
}
#card-title { color: #9ece6a; font-size: 16px; font-weight: bold; }
#card-description { color: #8b949e; font-size: 12px; }
#info-panel {
    background-color: #141a23;
    border: 1px solid #29313d;
    border-radius: 10px;
}
QPlainTextEdit {
    background-color: #10151d;
    color: #c9d1d9;
    border: 1px solid #29313d;
    border-radius: 7px;
    padding: 12px;
    font-family: "JetBrains Mono", monospace;
    font-size: 12px;
    selection-background-color: #344b3a;
}
QPushButton#primary-button {
    background-color: #263b35;
    color: #9ece6a;
    font-weight: bold;
    padding: 10px 16px;
}
QPushButton#secondary-button {
    background-color: #1b2430;
    color: #c9d1d9;
    border: 1px solid #303b49;
    padding: 10px 16px;
}
"""


class EngineWorker(QThread):
    """Run one engine operation without blocking the Qt event loop."""

    succeeded = Signal(str)
    failed = Signal(str)

    def __init__(self, task: Callable[[], str], parent=None):
        super().__init__(parent)
        self.task = task

    def run(self):
        try:
            self.succeeded.emit(self.task())
        except Exception as error:
            self.failed.emit(str(error))


class MainWindow(QMainWindow):
    NAVIGATION = {
        "WORKSPACE": [
            "Dashboard", "CPU", "GPU", "Memory", "Gaming",
            "Thermals", "Desktop",
        ],
        "MANAGEMENT": ["Backups & Restore", "History", "Settings"],
    }

    PAGE_TASKS = {
        "Dashboard": "get_hardware_detection",
        "CPU": "get_cpu_info",
        "GPU": "get_gpu_info",
        "Memory": "get_memory_info",
        "Gaming": "get_gaming_info",
        "Thermals": "get_thermal_info",
        "Desktop": "get_system_info",
        "Backups & Restore": "list_backups",
        "History": "get_history",
        "Settings": "get_settings_info",
    }

    RECOMMENDATION_TASKS = {
        "CPU": "get_cpu_recommendations",
        "GPU": "get_gpu_recommendations",
        "Memory": "get_memory_recommendations",
        "Gaming": "get_gaming_recommendations",
    }

    def __init__(self):
        super().__init__()
        self.setWindowTitle("Fortnite Linux Tweaks")
        self.resize(1200, 760)
        self.setMinimumSize(950, 600)
        self.setStyleSheet(STYLESHEET)

        self.engine = Engine()
        self.nav_buttons = []
        self.page_widgets = {}
        self.workers = {}
        self.pages = QStackedWidget()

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

        for section, names in self.NAVIGATION.items():
            sidebar_layout.addWidget(self.nav_label(section))
            for name in names:
                self.add_navigation_button(sidebar_layout, name)

        sidebar_layout.addStretch()
        main_layout.addWidget(sidebar)
        main_layout.addWidget(self.pages, 1)
        self.navigate(self.nav_buttons[0])

    @staticmethod
    def nav_label(text):
        label = QLabel(text)
        label.setObjectName("nav-label")
        return label

    def add_navigation_button(self, layout, name):
        button = QPushButton(name)
        button.setCheckable(True)
        button.clicked.connect(
            lambda checked=False, selected=button: self.navigate(selected)
        )
        layout.addWidget(button)
        self.nav_buttons.append(button)
        self.pages.addWidget(self.create_page(name))

    def create_page(self, name):
        page = QWidget()
        page.setObjectName("content")
        layout = QVBoxLayout(page)
        layout.setContentsMargins(40, 35, 40, 30)
        layout.setSpacing(16)

        title = QLabel(name)
        title.setObjectName("page-title")
        layout.addWidget(title)

        descriptions = {
            "Dashboard": "Your Linux gaming optimisation centre.",
            "CPU": "Inspect processor configuration and review safe recommendations.",
            "GPU": "Inspect graphics hardware, active drivers and available telemetry.",
            "Memory": "Review RAM, swap, ZRAM and current memory pressure.",
            "Gaming": "Check GameMode availability and gaming-tool recommendations.",
            "Thermals": "Read sensor information where supported by your hardware.",
            "Desktop": "Review your Linux distribution, session and gaming environment.",
            "Backups & Restore": "Create and restore Fortnite configuration backups.",
            "History": "Review operations recorded by the Bash engine.",
            "Settings": "Application paths and safety information.",
        }
        description = QLabel(descriptions[name])
        description.setObjectName("page-description")
        description.setWordWrap(True)
        layout.addWidget(description)

        if name == "Dashboard":
            self.build_dashboard(layout)
        elif name == "Backups & Restore":
            self.build_backup_page(layout)
        elif name == "Settings":
            self.build_output_page(name, layout, show_refresh=False)
        else:
            self.build_output_page(name, layout)

        layout.addStretch()
        return page

    def build_dashboard(self, layout):
        banner = QFrame()
        banner.setObjectName("analysis-banner")
        banner_layout = QVBoxLayout(banner)
        banner_layout.setContentsMargins(24, 22, 24, 22)
        banner_layout.setSpacing(9)

        eyebrow = QLabel("SYSTEM ANALYSIS")
        eyebrow.setObjectName("section-label")
        heading = QLabel("Understand your system before changing it.")
        heading.setObjectName("banner-heading")
        heading.setWordWrap(True)
        subtitle = QLabel(
            "Run a read-only hardware scan, review recommendations, and "
            "choose any changes manually."
        )
        subtitle.setObjectName("page-description")
        subtitle.setWordWrap(True)

        banner_layout.addWidget(eyebrow)
        banner_layout.addWidget(heading)
        banner_layout.addWidget(subtitle)
        layout.addWidget(banner)

        section = QLabel("OPTIMISATION AREAS")
        section.setObjectName("section-label")
        layout.addWidget(section)

        grid = QGridLayout()
        grid.setSpacing(12)
        cards = [
            ("CPU", "Processor power and performance settings."),
            ("GPU", "Graphics hardware, drivers and telemetry."),
            ("Memory", "RAM, swap and memory pressure."),
            ("Gaming", "GameMode and gaming tools."),
            ("Thermals", "Temperature and sensor readings."),
            ("Desktop", "Distribution, session and environment."),
        ]
        for index, (heading_text, body_text) in enumerate(cards):
            card = QFrame()
            card.setObjectName("optimisation-card")
            card_layout = QVBoxLayout(card)
            card_layout.setContentsMargins(16, 14, 16, 14)
            card_title = QLabel(heading_text)
            card_title.setObjectName("card-title")
            card_description = QLabel(body_text)
            card_description.setObjectName("card-description")
            card_description.setWordWrap(True)
            card_layout.addWidget(card_title)
            card_layout.addWidget(card_description)
            grid.addWidget(card, index // 2, index % 2)
        layout.addLayout(grid)

        self.build_output_page("Dashboard", layout, show_refresh=True)

    def build_output_page(self, name, layout, show_refresh=True):
        status = QLabel("Ready. No changes have been made.")
        status.setObjectName("section-label")
        layout.addWidget(status)

        panel = QFrame()
        panel.setObjectName("info-panel")
        panel_layout = QVBoxLayout(panel)
        output = QPlainTextEdit()
        output.setReadOnly(True)
        output.setPlaceholderText("Open this page to run its inspection.")
        output.setMinimumHeight(230 if name == "Dashboard" else 300)
        panel_layout.addWidget(output)
        layout.addWidget(panel, 1)

        controls = QHBoxLayout()
        refresh = QPushButton("Run system analysis" if name == "Dashboard" else "Refresh")
        refresh.setObjectName("primary-button")
        refresh.clicked.connect(lambda: self.run_page_task(name))
        controls.addWidget(refresh)

        recommendation = None
        if name in self.RECOMMENDATION_TASKS:
            recommendation = QPushButton("View recommendations")
            recommendation.setObjectName("secondary-button")
            recommendation.clicked.connect(
                lambda: self.run_recommendations(name)
            )
            controls.addWidget(recommendation)

        controls.addStretch()
        layout.addLayout(controls)
        self.page_widgets[name] = {
            "status": status,
            "output": output,
            "refresh": refresh,
            "recommendation": recommendation,
        }

    def build_backup_page(self, layout):
        status = QLabel("Backups are not modified until you choose an action.")
        status.setObjectName("section-label")
        layout.addWidget(status)

        panel = QFrame()
        panel.setObjectName("info-panel")
        panel_layout = QVBoxLayout(panel)
        output = QPlainTextEdit()
        output.setReadOnly(True)
        output.setMinimumHeight(300)
        panel_layout.addWidget(output)
        layout.addWidget(panel, 1)

        controls = QHBoxLayout()
        refresh = QPushButton("Refresh backups")
        refresh.setObjectName("secondary-button")
        refresh.clicked.connect(lambda: self.run_page_task("Backups & Restore"))
        backup = QPushButton("Create backup")
        backup.setObjectName("primary-button")
        backup.clicked.connect(self.create_backup)
        restore = QPushButton("Restore latest backup")
        restore.setObjectName("secondary-button")
        restore.clicked.connect(self.restore_backup)
        controls.addWidget(refresh)
        controls.addWidget(backup)
        controls.addWidget(restore)
        controls.addStretch()
        layout.addLayout(controls)

        self.page_widgets["Backups & Restore"] = {
            "status": status,
            "output": output,
            "refresh": refresh,
            "backup": backup,
            "restore": restore,
        }

    def navigate(self, selected_button):
        for index, button in enumerate(self.nav_buttons):
            active = button is selected_button
            button.setChecked(active)
            if active:
                self.pages.setCurrentIndex(index)
                self.run_page_task(button.text())

    def run_page_task(self, page_name):
        method_name = self.PAGE_TASKS[page_name]
        task = getattr(self.engine, method_name)
        self.start_task(page_name, task, "ANALYSING...")

    def run_recommendations(self, page_name):
        method_name = self.RECOMMENDATION_TASKS[page_name]
        task = getattr(self.engine, method_name)
        self.start_task(page_name, task, "BUILDING RECOMMENDATIONS...")

    def start_task(self, page_name, task, status_text):
        widgets = self.page_widgets[page_name]
        widgets["status"].setText(status_text)
        widgets["output"].setPlainText("Working...")
        widgets["refresh"].setEnabled(False)
        if widgets.get("recommendation"):
            widgets["recommendation"].setEnabled(False)
        if widgets.get("backup"):
            widgets["backup"].setEnabled(False)
            widgets["restore"].setEnabled(False)

        existing = self.workers.get(page_name)
        if existing is not None and existing.isRunning():
            return

        worker = EngineWorker(task, self)
        self.workers[page_name] = worker
        worker.succeeded.connect(
            lambda result, page=page_name: self.task_succeeded(page, result)
        )
        worker.failed.connect(
            lambda error, page=page_name: self.task_failed(page, error)
        )
        worker.finished.connect(
            lambda current=worker, page=page_name: self.worker_finished(page, current)
        )
        worker.start()

    def task_succeeded(self, page_name, result):
        widgets = self.page_widgets[page_name]
        widgets["status"].setText("COMPLETE")
        widgets["output"].setPlainText(result)

    def task_failed(self, page_name, error):
        widgets = self.page_widgets[page_name]
        widgets["status"].setText("INSPECTION FAILED")
        widgets["output"].setPlainText(error)

    def worker_finished(self, page_name, worker):
        if self.workers.get(page_name) is worker:
            self.workers.pop(page_name, None)

        # Only re-enable controls for the page whose worker has exited.
        widgets = self.page_widgets[page_name]
        widgets["refresh"].setEnabled(True)
        if widgets.get("recommendation"):
            widgets["recommendation"].setEnabled(True)
        if widgets.get("backup"):
            widgets["backup"].setEnabled(True)
            widgets["restore"].setEnabled(True)
        worker.deleteLater()

    def closeEvent(self, event):
        # Let active subprocess-backed tasks exit before Qt destroys their threads.
        for worker in list(self.workers.values()):
            worker.wait(50000)
        super().closeEvent(event)

    def create_backup(self):
        self.start_task(
            "Backups & Restore",
            self.engine.create_backup,
            "CREATING BACKUP...",
        )

    def restore_backup(self):
        answer = QMessageBox.question(
            self,
            "Confirm restore",
            "Restore the newest Fortnite configuration backup?\n\n"
            "The current GameUserSettings.ini will be copied aside before "
            "the backup is restored.",
            QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No,
            QMessageBox.StandardButton.No,
        )
        if answer != QMessageBox.StandardButton.Yes:
            return
        self.start_task(
            "Backups & Restore",
            self.engine.restore_latest_backup,
            "RESTORING BACKUP...",
        )


def main():
    app = QApplication(sys.argv)
    window = MainWindow()
    window.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
