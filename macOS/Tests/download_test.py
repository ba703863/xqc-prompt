"""Offline tests of the first-launch downloader. No packages or accounts required."""
import hashlib
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import MagicMock, patch

VOICE = Path(__file__).resolve().parents[1] / "Voice"
spec = importlib.util.spec_from_file_location("download", VOICE / "download.py")
download = importlib.util.module_from_spec(spec)
with patch.dict(sys.modules, {"requests": MagicMock(RequestException=ConnectionError)}):
    spec.loader.exec_module(download)


def response(data, offset=None):
    reply = MagicMock()
    reply.__enter__.return_value = reply
    reply.status_code = 200 if offset is None else 206
    reply.headers = {"Content-Range": f"bytes {offset}-5/6"}
    reply.iter_content.return_value = [data]
    return reply


class VoiceDownloads(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.target = Path(directory.name) / "weights"
        self.part = self.target.with_suffix(".part")
        self.payload = b"abcdef"
        self.item = {"bytes": len(self.payload), "sha256": hashlib.sha256(self.payload).hexdigest()}
        self.get = MagicMock()

    def fetch(self):
        with patch.object(download.time, "sleep"):
            download.fetch(self.item, "https://example.invalid/", self.target, lambda _: None, self.get)

    def test_resume_and_reuse(self):
        self.part.write_bytes(b"ab")
        self.get.return_value = response(b"cdef", offset=2)
        self.fetch()
        self.assertEqual(self.get.call_args.kwargs["headers"]["Range"], "bytes=2-")
        self.assertFalse(self.part.exists())
        self.assertEqual(self.target.read_bytes(), self.payload)
        self.fetch()
        self.get.assert_called_once()

    def test_retry_with_ignored_range(self):
        self.get.side_effect = [response(b"ab"), ConnectionError(), response(self.payload)]
        self.fetch()
        self.assertEqual(self.target.read_bytes(), self.payload)

    def test_bad_range_is_discarded(self):
        self.part.write_bytes(b"ab")
        self.get.side_effect = [response(b"cdef", offset=3), response(self.payload)]
        self.fetch()
        self.assertNotIn("Range", self.get.call_args.kwargs["headers"])
        self.assertEqual(self.target.read_bytes(), self.payload)

    def test_digest_and_size_rejection(self):
        for data in (b"abcdex", b"abcdef-extra"):
            self.get.return_value = response(data)
            with self.assertRaises(RuntimeError):
                self.fetch()
            self.assertFalse(self.target.exists())
            self.assertFalse(self.part.exists())

    def test_release_inputs(self):
        manifest = json.loads((VOICE / "model.json").read_text())
        self.assertRegex(manifest["revision"], r"^[0-9a-f]{40}$")
        self.assertEqual(sum(i["bytes"] for i in manifest["files"].values()), 2336074141)
        for name, entry in manifest["files"].items():
            self.assertFalse(Path(name).is_absolute() or ".." in Path(name).parts)
            self.assertRegex(entry["sha256"], r"^[0-9a-f]{64}$")
        self.assertTrue(manifest["reference"]["url"].startswith("https://github.com/ba703863/xqc-prompt/releases/download/"))
        self.assertEqual(manifest["reference"]["sha256"],
                         "9581b994ddbde79b074af82b82f2f9f9e9e98b8a132de945539ca5cd1003c85c")


if __name__ == "__main__":
    unittest.main()
