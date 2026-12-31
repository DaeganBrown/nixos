"""Turn a .snbak backup's digests into Markdown, one folder per category."""

import base64
import io
import json
import os
import shlex
import struct
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path, PurePosixPath

from .ink import render
from .library import write_atomic

PREFIX = "backup/DIGEST/"
UNCATEGORIZED = "uncategorized"
OLLAMA = "http://127.0.0.1:11434/api/generate"
MODEL = "glm-ocr"


def recognize(model, image):
    """The text in a PNG of handwriting, read by a local model."""
    prompt = "Text Recognition:" if model.startswith("glm-ocr") \
        else "Transcribe this handwriting. Reply with the text only."
    body = {
        "model": model,
        "prompt": prompt,
        "images": [base64.b64encode(image).decode()],
        "stream": False,
    }
    request = urllib.request.Request(
        OLLAMA, json.dumps(body).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=600) as response:
        lines = json.load(response)["response"].splitlines()
    return "\n".join(" ".join(line.split()) for line in lines if line.strip())


def safe(name, fallback):
    return name.replace("/", "-").strip(" .") or fallback


def position(record):
    page = record["page"]
    return (int(page) if page.isdigit() else 0, record["start"], record["id"])


def read_item(item, categories):
    try:
        location = json.loads(json.loads(item["metadata"])["document_location_data"])
        start = location[0]["startPosition"]
    except (KeyError, IndexError, TypeError, ValueError):
        start = 0
    return {
        "id": str(item["creationTime"]),
        "category": categories.get(item.get("knowledgeBaseUniqueAttribute"), ""),
        "source": item.get("sourcePath") or "",
        "page": str(item.get("sourcePage") or ""),
        "start": start,
        "passage": item.get("content") or "",
        "comment": item.get("commentStr") or "",
        "images": [],
        "deleted": False,
    }


def markdown(records, source, texts):
    lines = [f"# {PurePosixPath(source).stem or 'No source'}", ""]
    if source:
        lines += [f"Source: {source}", ""]
    for record in sorted(records, key=position):
        title = f"## Page {record['page']}" if record["page"] else "## Digest"
        if record["deleted"]:
            title += " (deleted on the Supernote)"
        lines += [title, ""]
        lines += [f"> {line}" for line in record["passage"].splitlines()] + [""]
        lines += [f"![handwritten comment](images/{name})" for name in record["images"]]
        if record["images"]:
            lines.append("")
        parts = [record["comment"], *(texts.get(name, "") for name in record["images"])]
        comment = "\n".join(part for part in parts if part).strip()
        if comment:
            lines += [f"Comment: {comment}", ""]
        lines += [f"Category: {record['category'] or UNCATEGORIZED}", f"ID: {record['id']}", ""]
    return "\n".join(lines)


class Digests:
    def __init__(self, library, device_folder):
        self.folder = library.data / "digest"
        self.index = self.folder / "digests.json"
        self.prefix = f"Document/{device_folder}/"

    def load(self):
        store = {"backup": "", "records": {}, "files": [], "texts": {}}
        if self.index.exists():
            store.update(json.loads(self.index.read_text()))
        return store

    def untranscribed(self, store):
        return [
            (record, name) for record in store["records"].values()
            for name in record["images"] if name not in store["texts"]
        ]

    def transcribe(self, model):
        """Read the text of new handwriting. Returns how many images were read."""
        store = self.load()
        pending = self.untranscribed(store)
        done = 0
        try:
            for record, name in pending:
                store["texts"][name] = recognize(model, self.image(record, name).read_bytes())
                done += 1
        finally:
            if done:
                self.write(store)
        return done

    def fix(self, key):
        """Correct a comment's transcript in an editor. Returns whether it changed."""
        store = self.load()
        record = store["records"].get(key)
        if not record or not record["images"]:
            raise ValueError(f"no handwritten comment with ID {key}")
        editor = shlex.split(os.environ.get("VISUAL") or os.environ.get("EDITOR") or "nano")
        changed = False
        with tempfile.TemporaryDirectory() as scratch:
            for name in record["images"]:
                draft = Path(scratch) / f"{PurePosixPath(name).stem}.md"
                old = store["texts"].get(name, "")
                draft.write_text(old + "\n")
                print(f"handwriting: {self.image(record, name)}")
                subprocess.run([*editor, str(draft)], check=True)
                new = draft.read_text().strip()
                if new != old:
                    store["texts"][name] = new
                    changed = True
        if changed:
            self.write(store)
        return changed

    def update(self, name, data):
        """Merge a backup in. Returns a line saying what was done."""
        store = self.load()
        if name < store["backup"]:
            raise ValueError(f"{name} is older than {store['backup']}, already read")
        try:
            with zipfile.ZipFile(io.BytesIO(data)) as backup:
                if PREFIX + "knowledge.json" in backup.namelist():
                    self.merge(store, backup)
        except (zipfile.BadZipFile, KeyError, struct.error) as error:
            raise ValueError(f"cannot read the digests in {name}: {error}") from error
        store["backup"] = name
        self.write(store)
        live = sum(not record["deleted"] for record in store["records"].values())
        return f"read {live} digests from {name}"

    def merge(self, store, backup):
        def load(file):
            return json.loads(backup.read(PREFIX + file))

        categories = {
            base["uniqueAttribute"]: base["name"] for base in load("knowledge_bases.json")
        }
        seen = set()
        for item in load("knowledge.json"):
            record = read_item(item, categories)
            ink = item.get("commentHandwriteName")
            if ink:
                pages = render(backup.read(f"{PREFIX}handwrite/{PurePosixPath(ink).name}"))
                for number, image in enumerate(pages, 1):
                    file = f"{record['id']}-{number}.png"
                    record["images"].append(file)
                    previous = store["records"].get(record["id"])
                    if previous and file in previous["images"]:
                        old = self.image(previous, file)
                        if not old.exists() or old.read_bytes() != image:
                            store["texts"].pop(file, None)
                    write_atomic(self.image(record, file), image)
            store["records"][record["id"]] = record
            seen.add(record["id"])
        for key, record in store["records"].items():
            record["deleted"] = key not in seen

    def category_folder(self, record):
        return self.folder / safe(record["category"], UNCATEGORIZED)

    def image(self, record, name):
        return self.category_folder(record) / "images" / name

    def write(self, store):
        documents = {}
        for record in store["records"].values():
            key = (self.category_folder(record), record["source"])
            documents.setdefault(key, []).append(record)

        files, taken = [], set()
        for (folder, source), records in sorted(documents.items()):
            stem = safe(PurePosixPath(source).stem, "no-source")
            path, number = folder / f"{stem}.md", 2
            while path in taken:
                path, number = folder / f"{stem} ({number}).md", number + 1
            taken.add(path)
            text = markdown(records, source.removeprefix(self.prefix), store["texts"])
            write_atomic(path, text.encode())
            files.append(path)
            files += [self.image(record, name) for record in records for name in record["images"]]

        current = [file.relative_to(self.folder).as_posix() for file in files]
        for stale in set(store["files"]) - set(current):
            path = self.folder / stale
            path.unlink(missing_ok=True)
            for parent in (path.parent, path.parent.parent):
                if parent != self.folder and parent.is_dir() and not any(parent.iterdir()):
                    parent.rmdir()
        store["files"] = current
        write_atomic(self.index, (json.dumps(store, indent=1) + "\n").encode())
