import time

from .device import DeviceError, split
from .digest import MODEL, Digests
from .library import OUT, detached_warning, digest, ink_of, write_atomic

NOTE_TREES = ("Note", "MyStyle")
OPTIONAL_TREES = ("INBOX", "SCREENSHOT")


class Sync:
    def __init__(self, library, device, dry=False, force=False):
        self.library = library
        self.device = device
        self.dry = dry
        self.force = force
        self.config = library.config()
        self.entries, self.state, self.changes = library.refresh(apply=not dry)
        self.done, self.waiting, self.attention = [], [], []
        if not dry:
            self.attention += map(detached_warning, self.changes["detached"])

    def remote(self, name):
        return f"Document/{self.config['folder']}/{name}"

    def checked_out(self, name):
        return self.entries.get(name, [None])[0] == OUT

    def save(self):
        if not self.dry:
            self.library.save_state(self.state)

    def guarded(self, label, action, *args):
        try:
            action(*args)
        except (DeviceError, OSError, ValueError) as error:
            self.attention.append(f"{label}: {error}")
        self.save()

    def run(self, trees=True):
        # Ink first, so that nothing below can replace or remove unsaved ink
        for name in list(self.state["pdfs"]):
            self.guarded(name, self.pull_ink, name)
        for name in list(self.state["pdfs"]):
            if not self.checked_out(name):
                self.guarded(name, self.remove, name)
        for name, (status, content) in sorted(self.entries.items()):
            if status == OUT:
                self.guarded(name, self.push, name, content)
        self.guarded("digests", self.pull_digests)
        if trees:
            self.pull_trees()
            if not self.dry:
                self.state["last_pull"] = time.time()
        self.save()

    def pull(self, path, entry, target, always=False):
        """Copy a device file here if it differs from what was last seen."""
        record = self.state["pulled"].get(path, {})
        seen = (record.get("size"), record.get("minute")) == (entry.size, entry.minute)
        if seen and target.exists() and not always:
            return
        if self.dry:
            if not (seen and target.exists()):
                self.done.append(f"would pull {path}")
            return
        data = self.device.read(path)
        if len(data) != entry.size:
            raise DeviceError(f"{path}: got {len(data)} of {entry.size} bytes")
        if not target.exists() or target.read_bytes() != data:
            write_atomic(target, data, mode=0o444)
            self.done.append(f"pulled {path}")
        self.state["pulled"][path] = {"size": entry.size, "minute": entry.minute}

    def pull_ink(self, name, always=False):
        path = self.remote(name) + ".mark"
        entry = self.device.stat(path)
        if entry is None:
            return
        record = self.state["pdfs"][name]
        local = name if self.checked_out(name) else record.get("moved_to", name)
        # The renamed copy is on the device now, and has its own ink
        if local != name and local in self.state["pdfs"]:
            local = name
        self.pull(path, entry, ink_of(self.library.root / local), always)
        self.state["ink_pdf"][local] = record["hash"]

    def remove(self, name):
        present = [
            path for path in (self.remote(name) + ".mark", self.remote(name))
            if self.device.stat(path) is not None
        ]
        if present and (self.dry or not self.device.can_modify):
            self.waiting.append(f"remove {name} (needs USB)" if not self.device.can_modify
                                else f"would remove {name}")
            return
        if present:
            # Read the ink again: a listing's minute is too coarse to delete on
            self.pull_ink(name, always=True)
            for path in present:
                self.device.delete(path)
            self.done.append(f"removed {name} from the Supernote")
        if not self.dry:
            del self.state["pdfs"][name]
            self.state["pulled"].pop(self.remote(name) + ".mark", None)

    def push(self, name, content):
        source = self.library.root / name
        if not source.exists():
            self.attention.append(f"{name}: checked out, but the file is missing")
            return
        path = self.remote(name)
        folder = split(path)[0]
        present = self.device.stat(path)
        record = self.state["pdfs"].get(name)
        if record:
            record.pop("moved_to", None)

        if present is not None:
            if record and record["hash"] == content:
                if record.get("restore_ink"):
                    self.restore_ink(name, content)
                return
            if not record and present.size == source.stat().st_size \
                    and digest(self.device.read(path)) == content:
                if not self.dry:
                    self.state["pdfs"][name] = {"hash": content}
                return
            inked = self.device.stat(path + ".mark") is not None
            if not self.force and (inked or not record):
                reason = "it has ink that may no longer line up" if inked \
                    else "a different file is already on the Supernote"
                self.attention.append(f"{name}: not replaced, {reason} (--force)")
                return
            if not self.device.can_modify:
                self.waiting.append(f"replace {name} (needs USB)")
                return
        elif self.device.list(folder) is None:
            if not self.device.can_modify:
                self.waiting.append(f"send {name} (its folder needs USB)")
                return

        if self.dry:
            self.done.append(f"would send {name}")
            return
        if self.device.can_modify:
            self.device.make_folders(folder)
        self.device.write(path, source.read_bytes())
        self.done.append(f"sent {name}")
        self.state["pdfs"][name] = {"hash": content}
        if present is None and ink_of(source).exists():
            self.state["pdfs"][name]["restore_ink"] = True
            self.restore_ink(name, content)

    def restore_ink(self, name, content):
        ink = ink_of(self.library.root / name)
        path = self.remote(name) + ".mark"
        if self.dry:
            return
        if ink.exists() and self.device.stat(path) is None:
            if self.state["ink_pdf"].get(name, content) != content:
                self.attention.append(f"{name}: has changed since its ink was drawn")
            self.device.write(path, ink.read_bytes())
            self.done.append(f"sent the ink for {name}")
        self.state["pdfs"][name].pop("restore_ink", None)

    def pull_digests(self):
        """Read the newest backup in EXPORT/ if it is new, then any new handwriting."""
        digests = Digests(self.library, self.config["folder"])
        backups = [
            name for name, entry in (self.device.list("EXPORT") or {}).items()
            if name.endswith(".snbak") and not entry.is_dir
        ]
        name = max(backups, default="")
        if name > digests.load()["backup"]:
            if self.dry:
                self.done.append(f"would read digests from {name}")
                return
            self.done.append(digests.update(name, self.device.read(f"EXPORT/{name}")))
        self.transcribe(digests)

    def transcribe(self, digests):
        model = self.config.get("ocr_model", MODEL)
        pending = len(digests.untranscribed(digests.load()))
        if not model or not pending:
            return
        if self.dry:
            self.done.append(f"would transcribe {pending} comments")
            return
        try:
            self.done.append(f"transcribed {digests.transcribe(model)} comments")
        except (OSError, ValueError, KeyError) as error:
            self.attention.append(
                f"comments not transcribed, is Ollama running with {model}? {error}"
            )

    def pull_trees(self):
        extra = [tree for tree in self.config["pull"] if tree in OPTIONAL_TREES]
        for tree in (*NOTE_TREES, *extra):
            try:
                if self.device.list(tree) is None:
                    continue
                found = dict(self.device.walk(tree))
            except DeviceError as error:
                self.attention.append(f"{tree}: {error}")
                continue
            for path, entry in found.items():
                self.guarded(path, self.pull, path, entry, self.library.data / path)
            for path, record in self.state["pulled"].items():
                if not path.startswith(tree + "/"):
                    continue
                if path in found:
                    record.pop("gone", None)
                elif not record.get("gone"):
                    self.attention.append(
                        f"{path}: deleted on the Supernote, your copy is kept"
                    )
                    if not self.dry:
                        record["gone"] = True


def import_exports(library, device):
    state = library.state()
    target = library.root.parent / "import"
    copied = []
    for path, entry in device.walk("EXPORT"):
        if path.endswith(".snbak"):
            continue
        seen = [entry.size, entry.minute]
        if state["imported"].get(path) == seen:
            continue
        data = device.read(path)
        local = target / path.removeprefix("EXPORT/")
        number = 2
        free = local
        while free.exists() and free.read_bytes() != data:
            free = local.with_stem(f"{local.stem} ({number})")
            number += 1
        write_atomic(free, data)
        copied.append(free)
        state["imported"][path] = seen
        library.save_state(state)
    return copied
