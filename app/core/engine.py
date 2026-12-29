
import subprocess
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
ENGINE_SCRIPT = PROJECT_ROOT / "scripts" / "fortnite-linux-tweaks.sh"


class Engine:
    """Interface between the PySide6 application and Bash engine."""

    def run(self, *args: str) -> str:
        if not ENGINE_SCRIPT.is_file():
            raise FileNotFoundError(
                f"Engine script not found: {ENGINE_SCRIPT}"
            )

        result = subprocess.run(
            ["bash", str(ENGINE_SCRIPT), *args],
            cwd=PROJECT_ROOT,
            capture_output=True,
            text=True,
            check=False,
            timeout=30,
        )

        if result.returncode != 0:
            error = result.stderr.strip() or result.stdout.strip()
            raise RuntimeError(error or "Engine command failed.")

        return result.stdout.strip()

    def get_cpu_info(self) -> str:
        return self.run("cpu")

    def get_gpu_info(self) -> str:
        return self.run("gpu")

    def get_memory_info(self) -> str:
        return self.run("memory")

    def get_system_info(self) -> str:
        return self.run("info")
