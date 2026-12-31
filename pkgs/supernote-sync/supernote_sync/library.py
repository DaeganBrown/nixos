import hashlib
import json
import os
import socket
import tempfile
from pathlib import Path

OUT, IN = "out", "in"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def write_atomic(path, data, mode=0o644):
    path.parent.mkdir(parents=True, exist_ok=True)
    handle, temporary = tempfile.mkstemp(dir=path.parent, prefix=".sn-")
    with os.fdopen(handle, "wb") as file:
        file.write(data)
    os.chmod(temporary, mode)
    os.replace(temporary, path)


def detached_warning(name):
    return f"{name}: its digests stay with the old path. Move it back to keep them in it."


def ink_of(path):
    return path.with_name(path.name + ".mark")


class Library:
    def __init__(self, root):
        self.root = Path(root).expanduser().resolve()
        self.data = self.root / "supernote"
        self.manifest_path = self.root / "manifest"
        self.config_path = self.data / "config"
        self.state_path = self.data / "state.json"

    def init(self):
        self.data.mkdir(parents=True, exist_ok=True)
        if not self.config_path.exists():
            self.save_config({
                "folder": f"{socket.gethostname()}-lib",
                "id": None,
                "address": None,
                "pull": [],
                "interval_hours": 24,
                "poll_seconds": 120,
                "ocr_model": "glm-ocr",
            })
        if not self.manifest_path.exists():
            self.save_manifest({})

    @property
    def initialized(self):
        return self.config_path.exists() and self.manifest_path.exists()

    def config(self):
        return json.loads(self.config_path.read_text())

    def save_config(self, config):
        write_atomic(self.config_path, (json.dumps(config, indent=2) + "\n").encode())

    def state(self):
        state = {"pdfs": {}, "pulled": {}, "ink_pdf": {}, "imported": {}, "last_pull": 0}
        if self.state_path.exists():
            state.update(json.loads(self.state_path.read_text()))
        return state

    def save_state(self, state):
        write_atomic(self.state_path, (json.dumps(state, indent=1) + "\n").encode())

    def manifest(self):
        entries = {}
        for line in self.manifest_path.read_text().splitlines():
            status, content, path = line.split("\t", 2)
            entries[path] = [status, content]
        return entries

    def save_manifest(self, entries):
        lines = (
            f"{status}\t{content}\t{path}\n"
            for path, (status, content) in sorted(entries.items())
        )
        write_atomic(self.manifest_path, "".join(lines).encode())

    def pdfs(self):
        found = {}
        for path in self.root.rglob("*"):
            relative = path.relative_to(self.root)
            if relative.parts[0] == self.data.name or path.suffix.lower() not in (".pdf", ".epub"):
                continue
            if path.is_file() and "\t" not in str(relative) and "\n" not in str(relative):
                found[relative.as_posix()] = path
        return found

    def refresh(self, apply=True):
        """Match the manifest to the files on disk. Checkout states never change."""
        entries = self.manifest()
        state = self.state()
        found = self.pdfs()
        hashes = {name: digest(path.read_bytes()) for name, path in found.items()}
        gone = [name for name in entries if name not in found]
        added, moved = [], []

        for name, content in sorted(hashes.items()):
            if name in entries:
                entries[name][1] = content
                continue
            old = next((other for other in gone if entries[other][1] == content), None)
            if old is None:
                entries[name] = [IN, content]
                added.append(name)
                continue
            gone.remove(old)
            entries[name] = [entries.pop(old)[0], content]
            moved.append((old, name))

        for old, new in moved:
            for device_name, record in state["pdfs"].items():
                if record.get("moved_to", device_name) == old:
                    record["moved_to"] = new
            if old in state["ink_pdf"]:
                state["ink_pdf"][new] = state["ink_pdf"].pop(old)
            ink, target = ink_of(self.root / old), ink_of(self.root / new)
            if apply and ink.exists() and not target.exists():
                ink.rename(target)

        if apply:
            self.save_manifest(entries)
            self.save_state(state)
        digested = self.digested() if moved else set()
        detached = [old for old, _ in moved if old in digested]
        return entries, state, {
            "added": added, "moved": moved, "missing": sorted(gone), "detached": detached}

    def digested(self):
        """Documents that have digests on the Supernote, by library path."""
        index = self.data / "digest/digests.json"
        if not index.exists():
            return set()
        prefix = f"Document/{self.config()['folder']}/"
        return {
            record["source"].removeprefix(prefix)
            for record in json.loads(index.read_text())["records"].values()
            if not record["deleted"]
        }
