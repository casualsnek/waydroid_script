import pathlib
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


class TestSyntaxWarnings(unittest.TestCase):
    def test_no_invalid_escape_sequences(self):
        targets = [str(ROOT / "main.py"), str(ROOT / "stuff"), str(ROOT / "tools")]
        result = subprocess.run(
            [sys.executable, "-W", "error::SyntaxWarning", "-m", "compileall", "-q", "-f", *targets],
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
