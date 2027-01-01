import contextlib
import io
import json
import shutil
import struct
import tempfile
import threading
import unittest
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from unittest import mock
from urllib.parse import unquote

from supernote_sync import cli
from supernote_sync.device import Device, DeviceError, Entry, Usb, WiFi
from supernote_sync.digest import Digests
from supernote_sync.inbox import DATE, Inbox
from supernote_sync.library import IN, OUT, Library
from supernote_sync.sync import Sync, import_exports


class Fake(Device):
    def __init__(self, root, usb):
        super().__init__()
        self.root = root
        self.can_modify = usb

    def _list(self, path):
        return {
            item.name: Entry(item.is_dir(), item.stat().st_size,
                             int(item.stat().st_mtime) // 60)
            for item in (self.root / path).iterdir()
        }

    def read(self, path):
        return (self.root / path).read_bytes()

    def _write(self, path, data):
        if not self.can_modify and (self.root / path).exists():
            raise DeviceError("exists")
        (self.root / path).write_bytes(data)

    def _delete(self, path):
        assert self.can_modify
        (self.root / path).unlink()

    def _mkdir(self, path):
        assert self.can_modify
        (self.root / path).mkdir()


class SyncTest(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        base = Path(scratch.name)
        self.lib = base / "lib"
        self.dev = base / "dev"
        for folder in ("Document", "Note", "EXPORT"):
            (self.dev / folder).mkdir(parents=True)
        (self.lib / "papers").mkdir(parents=True)
        (self.lib / "papers/foo.pdf").write_bytes(b"foo v1")
        (self.lib / "other.pdf").write_bytes(b"other")
        self.library = Library(self.lib)
        self.library.init()
        config = self.library.config()
        config["folder"] = "box-lib"
        config["ocr_model"] = ""
        self.library.save_config(config)
        self.library.refresh()
        self.remote = self.dev / "Document/box-lib/papers"

    def mark(self, name, status):
        with contextlib.redirect_stdout(io.StringIO()):
            cli.set_status(self.library, [name], status)

    def sync(self, usb=False, **options):
        sync = Sync(self.library, Fake(self.dev, usb), **options)
        sync.run()
        return sync

    def draw(self, ink=b"ink", name="foo.pdf"):
        (self.remote / f"{name}.mark").write_bytes(ink)

    def test_only_checked_out_documents_are_sent_and_folders_need_usb(self):
        (self.lib / "papers/book.EPUB").write_bytes(b"book")
        self.library.refresh()
        self.mark("papers/book.EPUB", OUT)
        self.mark("papers/foo.pdf", OUT)
        self.assertTrue(self.sync().waiting)
        self.assertFalse((self.dev / "Document/box-lib").exists())
        self.sync(usb=True)
        self.assertEqual((self.remote / "foo.pdf").read_bytes(), b"foo v1")
        self.assertEqual((self.remote / "book.EPUB").read_bytes(), b"book")
        self.assertFalse((self.dev / "Document/box-lib/other.pdf").exists())

    def test_ink_is_pulled_read_only(self):
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        self.draw()
        self.sync()
        local = self.lib / "papers/foo.pdf.mark"
        self.assertEqual(local.read_bytes(), b"ink")
        self.assertEqual(local.stat().st_mode & 0o777, 0o444)
        self.draw(b"more ink")
        self.sync()
        self.assertEqual(local.read_bytes(), b"more ink")

    def test_checkin_removes_over_usb_only_and_ink_returns(self):
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        self.draw()
        self.mark("papers/foo.pdf", IN)
        self.assertTrue(self.sync().waiting)
        self.assertTrue((self.remote / "foo.pdf").exists())
        self.draw(b"INK")
        self.sync(usb=True)
        self.assertFalse((self.remote / "foo.pdf").exists())
        self.assertFalse((self.remote / "foo.pdf.mark").exists())
        self.assertEqual((self.lib / "papers/foo.pdf.mark").read_bytes(), b"INK")
        self.mark("papers/foo.pdf", OUT)
        self.sync()
        self.assertEqual((self.remote / "foo.pdf.mark").read_bytes(), b"INK")

    def test_prune_forgets_a_missing_checked_out_document(self):
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        (self.lib / "papers/foo.pdf").unlink()
        with mock.patch("sys.argv", ["sn", "--lib", str(self.lib), "regen", "--prune"]):
            cli.main()
        self.assertNotIn("papers/foo.pdf", self.library.manifest())
        self.sync(usb=True)
        self.assertFalse((self.remote / "foo.pdf").exists())

    def test_changed_pdf_with_ink_needs_force_and_usb(self):
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        self.draw()
        (self.lib / "papers/foo.pdf").write_bytes(b"foo v2")
        self.assertTrue(self.sync(usb=True).attention)
        self.assertEqual((self.remote / "foo.pdf").read_bytes(), b"foo v1")
        self.assertTrue(self.sync(force=True).waiting)
        self.sync(usb=True, force=True)
        self.assertEqual((self.remote / "foo.pdf").read_bytes(), b"foo v2")

    def test_unknown_device_file_is_not_replaced(self):
        self.remote.mkdir(parents=True)
        (self.remote / "foo.pdf").write_bytes(b"someone else's")
        self.mark("papers/foo.pdf", OUT)
        self.assertTrue(self.sync(usb=True).attention)
        self.assertEqual((self.remote / "foo.pdf").read_bytes(), b"someone else's")

    def test_rename_keeps_checkout_and_latest_ink(self):
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        self.draw()
        self.sync()
        self.draw(b"newest ink")
        (self.lib / "papers/foo.pdf").rename(self.lib / "papers/bar.pdf")
        self.sync(usb=True)
        self.assertEqual(self.library.manifest()["papers/bar.pdf"][0], OUT)
        self.assertEqual((self.remote / "bar.pdf.mark").read_bytes(), b"newest ink")
        self.assertFalse((self.remote / "foo.pdf").exists())
        self.assertFalse((self.lib / "papers/foo.pdf.mark").exists())

    def test_old_copy_ink_stays_off_the_renamed_file(self):
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        (self.lib / "papers/foo.pdf").rename(self.lib / "papers/bar.pdf")
        self.sync()
        self.draw(b"old copy")
        self.sync()
        self.assertFalse((self.lib / "papers/bar.pdf.mark").exists())
        self.assertEqual((self.lib / "papers/foo.pdf.mark").read_bytes(), b"old copy")

    def test_notes_are_kept_when_deleted_on_the_device(self):
        (self.dev / "Note/Meeting").mkdir()
        (self.dev / "MyStyle").mkdir(exist_ok=True)
        (self.dev / "Note/Meeting/x.note").write_bytes(b"note")
        self.sync()
        local = self.lib / "supernote/Note/Meeting/x.note"
        self.assertEqual(local.read_bytes(), b"note")
        (self.dev / "Note/Meeting/x.note").unlink()
        self.assertTrue(self.sync().attention)
        self.assertFalse(self.sync().attention)
        self.assertTrue(local.exists())

    def test_status_changes_nothing(self):
        self.mark("papers/foo.pdf", OUT)
        (self.dev / "Note/x.note").write_bytes(b"note")
        before = self.library.state()
        sync = self.sync(usb=True, dry=True)
        self.assertTrue(sync.done)
        self.assertEqual(self.library.state(), before)
        self.assertFalse((self.dev / "Document/box-lib").exists())
        self.assertFalse((self.lib / "supernote/Note").exists())

    def test_import_never_overwrites(self):
        (self.dev / "EXPORT/a.pdf").write_bytes(b"one")
        import_exports(self.library, Fake(self.dev, False))
        (self.lib.parent / "import/a.pdf").write_bytes(b"edited")
        state = self.library.state()
        state["imported"] = {}
        self.library.save_state(state)
        import_exports(self.library, Fake(self.dev, False))
        self.assertEqual((self.lib.parent / "import/a.pdf").read_bytes(), b"edited")
        self.assertEqual((self.lib.parent / "import/a (2).pdf").read_bytes(), b"one")


def fake_mark():
    """A one-page ink file with 100 black pixels in the top left."""
    blank = 1404 * 1872 - 100
    stream = bytes([0x61, 99]) + bytes([0x62, 127]) * (blank // 128)
    stream += bytes([0x62, blank % 128 - 1])
    data = bytearray(b"markSN_FILE_VER_20260016")

    def block(body):
        address = len(data)
        data.extend(struct.pack("<I", len(body)) + body)
        return address

    header = block(b"<APPLY_EQUIPMENT:N6>")
    bitmap = block(stream)
    layer = block(f"<LAYERPROTOCOL:RATTA_RLE><LAYERBITMAP:{bitmap}>".encode())
    page = block(f"<MAINLAYER:{layer}>".encode())
    footer = block(f"<FILE_FEATURE:{header}><PAGE3:{page}>".encode())
    return bytes(data) + struct.pack("<I", footer)


def backup(*items, name="todo"):
    archive = io.BytesIO()
    with zipfile.ZipFile(archive, "w") as file:
        file.writestr("backup/DIGEST/knowledge_bases.json",
                      json.dumps([{"uniqueAttribute": "t", "name": name}]))
        file.writestr("backup/DIGEST/knowledge.json", json.dumps([
            {"creationTime": number, "knowledgeBaseUniqueAttribute": category,
             "sourcePath": "Document/box-lib/papers/foo.pdf", "sourcePage": "5",
             "content": f"passage {number}", "commentStr": "",
             "commentHandwriteName": "a.mark", "metadata": "{}"}
            for number, category in items
        ]))
        file.writestr("backup/DIGEST/handwrite/a.mark", fake_mark())
    return archive.getvalue()


class DigestTest(unittest.TestCase):
    setUp, sync = SyncTest.setUp, SyncTest.sync

    def test_digests_are_filed_by_category_and_kept(self):
        folder = self.lib / "supernote/digest"
        (self.dev / "EXPORT/Supernote_1.snbak").write_bytes(backup((1, "t"), (2, "")))
        self.sync()
        todo = (folder / "todo/foo.md").read_text()
        self.assertIn("> passage 1", todo)
        self.assertIn("Source: papers/foo.pdf", todo)
        self.assertTrue((folder / "todo/images/1-1.png").read_bytes().startswith(b"\x89PNG"))
        self.assertIn("> passage 2", (folder / "uncategorized/foo.md").read_text())

        (self.dev / "EXPORT/Supernote_2.snbak").write_bytes(backup((2, "t")))
        self.sync()
        todo = (folder / "todo/foo.md").read_text()
        self.assertIn("> passage 2", todo)
        self.assertIn("(deleted on the Supernote)", todo)
        self.assertFalse((folder / "uncategorized").exists())
        self.assertTrue((folder / "todo/images/2-1.png").exists())
        self.assertEqual(import_exports(self.library, Fake(self.dev, False)), [])


    def test_a_backup_without_digests_is_read_only_once(self):
        archive = io.BytesIO()
        zipfile.ZipFile(archive, "w").close()
        (self.dev / "EXPORT/Supernote_1.snbak").write_bytes(archive.getvalue())
        self.assertFalse(self.sync().attention)
        self.assertEqual(Digests(self.library, "box-lib").load()["backup"], "Supernote_1.snbak")

    def test_comments_are_transcribed_once_and_retried_if_ollama_is_down(self):
        config = self.library.config()
        config["ocr_model"] = "glm-ocr"
        self.library.save_config(config)
        page = self.lib / "supernote/digest/todo/foo.md"
        (self.dev / "EXPORT/Supernote_1.snbak").write_bytes(backup((1, "t")))
        with mock.patch("supernote_sync.digest.recognize", side_effect=OSError("down")):
            self.assertTrue(self.sync().attention)
        self.assertNotIn("Comment:", page.read_text())
        with mock.patch("supernote_sync.digest.recognize", return_value="scope: vault\nlook it up") as reader:
            self.sync()
            self.sync()
        self.assertEqual(reader.call_count, 1)
        self.assertIn("Comment: scope: vault\nlook it up", page.read_text())


class InboxTest(unittest.TestCase):
    sync, mark = SyncTest.sync, SyncTest.mark

    def setUp(self):
        SyncTest.setUp(self)
        self.vault = self.lib.parent / "vault"
        (self.vault / "Meta").mkdir(parents=True)
        (self.vault / "Meta/Supernote Digest.md").write_text("| todo | x | add it |\n")
        (self.vault / "Personal").mkdir()
        (self.vault / "Personal/Tasks.md").write_text("#tasks\n- [ ] \n")
        config = self.library.config()
        config["vault"] = str(self.vault)
        self.library.save_config(config)
        self.store = self.lib / "supernote/digest/digests.json"

    def read_digests(self, *items, **options):
        (self.dev / "EXPORT/Supernote_1.snbak").write_bytes(backup(*items, **options))
        self.sync()
        data = json.loads(self.store.read_text())
        for record in data["records"].values():
            for name in record["images"]:
                data["texts"][name] = "To do: look it up"
        self.store.write_text(json.dumps(data))

    def convert(self, model=None, redo=None):
        Inbox(self.library, model).run(redo, lambda line: None)
        return sorted(p.name for p in self.vault.glob("_inbox/foo/*.md"))

    def test_digests_are_filed_once_and_redo_keeps_the_old_note(self):
        self.read_digests((1, "t"), (2, ""))
        self.convert()
        self.assertEqual(self.convert(), ["index.md", "p5 - passage 1.md"])
        tasks = (self.vault / "Personal/Tasks.md").read_text()
        self.assertEqual(tasks, "#tasks\n- [ ] look it up\n- [ ] \n")
        self.assertIn("p5 - passage 1 (2).md", self.convert(redo="todo"))
        self.assertEqual((self.vault / "Personal/Tasks.md").read_text(), tasks)

    def test_a_moved_document_is_reported_found_and_blocks_until_synced(self):
        self.read_digests((1, "t"))
        self.mark("papers/foo.pdf", OUT)
        self.sync(usb=True)
        (self.lib / "papers/foo.pdf").rename(self.lib / "foo.pdf")
        self.assertEqual(cli.unsynced(self.library), ["foo.pdf", "papers/foo.pdf"])
        self.assertIn("digests stay with the old path", self.sync(usb=True).attention[0])
        self.assertEqual(cli.unsynced(self.library), [])
        self.assertEqual(Inbox(self.library).locate("papers/foo.pdf"), "foo.pdf")

    def test_only_real_dates_and_todo_prefixes_are_recognized(self):
        self.assertFalse(DATE.search("compare marker 5 with decay 2"))
        self.assertTrue(DATE.search("email Bob on March 3"))
        self.read_digests((1, "t"))
        self.store.write_text(self.store.read_text().replace("To do: look it up", "to double check"))
        self.convert()
        self.assertIn("- [ ] to double check", (self.vault / "Personal/Tasks.md").read_text())

    def test_searches_need_a_model_and_only_found_links_are_kept(self):
        self.read_digests((1, "t"), name="verify")
        found = [{"title": "Real", "authors": "A", "year": "2000",
                  "url": "https://real.example", "abstract": ""}]
        reply = "Supported [S1], see https://made.up/x"
        with mock.patch("supernote_sync.inbox.ask", return_value=reply) as model, \
                mock.patch("supernote_sync.inbox.search", return_value=found), \
                mock.patch("supernote_sync.inbox.crossref", return_value=[]):
            self.convert()
            self.assertEqual(model.call_count, 0)
            self.convert(model="claude")
        note = (self.vault / "_inbox/foo/p5 - passage 1.md").read_text()
        self.assertIn("[Real](https://real.example)", note)
        self.assertNotIn("made.up", note)


class FixTest(unittest.TestCase):
    setUp, sync = SyncTest.setUp, SyncTest.sync

    def test_a_corrected_transcript_reaches_the_markdown(self):
        (self.dev / "EXPORT/Supernote_1.snbak").write_bytes(backup((1, "t")))
        self.sync()

        def edit(command, **options):
            Path(command[-1]).write_text("Millsian\n")

        with mock.patch("subprocess.run", side_effect=edit), \
                contextlib.redirect_stdout(io.StringIO()):
            self.assertTrue(Digests(self.library, "box-lib").fix("1"))
        page = self.lib / "supernote/digest/todo/foo.md"
        self.assertIn("Comment: Millsian", page.read_text())


class Handler(BaseHTTPRequestHandler):
    root = None

    def log_message(self, *args):
        pass

    def reply(self, body):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = self.root / unquote(self.path).strip("/")
        if path.is_file():
            return self.reply(path.read_bytes())
        items = [
            {"name": item.name, "isDirectory": item.is_dir(),
             "size": item.stat().st_size, "date": "2026-12-30 19:31"}
            for item in path.iterdir()
        ]
        page = json.dumps({"deviceName": "Fake", "fileList": items})
        self.reply(f"<script>const json = '{page}'</script>".encode())

    def do_POST(self):
        body = self.rfile.read(int(self.headers["Content-Length"]))
        name = body.split(b'filename="')[1].split(b'"')[0].decode()
        data = body.split(b"\r\n\r\n", 1)[1].rsplit(b"\r\n--", 1)[0]
        (self.root / unquote(self.path).strip("/") / name).write_bytes(data)
        self.reply(json.dumps([{"name": name}]).encode())


class TransportTest(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        (self.root / "Document").mkdir()

    def exercise(self, device):
        device.write("Document/a b (1).pdf", b"data")
        self.assertEqual(device.stat("Document/a b (1).pdf").size, 4)
        self.assertEqual(device.read("Document/a b (1).pdf"), b"data")
        self.assertIsNone(device.list("Document/missing"))

    def test_wifi(self):
        Handler.root = self.root
        server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        device = WiFi(f"127.0.0.1:{server.server_port}")
        self.exercise(device)
        with self.assertRaises(DeviceError):
            device.write("Document/a b (1).pdf", b"again")

    @unittest.skipUnless(shutil.which("gio"), "gio not available")
    def test_usb(self):
        device = Usb(self.root.as_uri())
        self.exercise(device)
        device.write("Document/a b (1).pdf", b"replaced")
        device.make_folders("Document/x/y")
        device.write("Document/x/y/z.pdf", b"z")
        device.delete("Document/x/y/z.pdf")
        self.assertEqual(device.list("Document/x/y"), {})


if __name__ == "__main__":
    unittest.main()
