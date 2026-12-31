import http.client
import json
import re
import socket
import subprocess
import tempfile
import time
import urllib.request
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import NamedTuple
from urllib.parse import quote

PORT = 8089
ID_FILE = "Document/sn-device-id.txt"


class DeviceError(Exception):
    pass


class Entry(NamedTuple):
    is_dir: bool
    size: int
    minute: int


def split(path):
    parent, _, name = path.rpartition("/")
    return parent, name


class Device:
    """Paths are relative to the device's storage root, such as Note/x.note."""

    can_modify = False

    def __init__(self):
        self._cache = {}

    def list(self, path):
        """Entries of a folder by name, or None if there is no such folder."""
        if path not in self._cache:
            if path:
                parent, name = split(path)
                entry = (self.list(parent) or {}).get(name)
                if entry is None or not entry.is_dir:
                    return None
            entries = self._list(path)
            self._cache[path] = {
                name: entry for name, entry in entries.items()
                if name not in (".", "..") and "/" not in name
            }
        return self._cache[path]

    def stat(self, path):
        parent, name = split(path)
        return (self.list(parent) or {}).get(name)

    def walk(self, path):
        for name, entry in (self.list(path) or {}).items():
            child = f"{path}/{name}"
            if entry.is_dir:
                yield from self.walk(child)
            else:
                yield child, entry

    def write(self, path, data):
        self._write(path, data)
        self._cache.pop(split(path)[0], None)

    def delete(self, path):
        self._delete(path)
        self._cache.pop(split(path)[0], None)

    def make_folders(self, path):
        current = ""
        for name in path.split("/"):
            parent, current = current, f"{current}/{name}".lstrip("/")
            if self.list(current) is None:
                self._mkdir(current)
                self._cache.pop(parent, None)

    def identity(self):
        if self.stat(ID_FILE) is None:
            return None
        return self.read(ID_FILE).decode(errors="replace").strip()


class WiFi(Device):
    """The device's Browse & Access server. It cannot delete, overwrite or mkdir."""

    def __init__(self, address, timeout=60):
        super().__init__()
        self.address = address
        host = address if ":" in address else f"{address}:{PORT}"
        self.base = f"http://{host}"
        self.timeout = timeout
        self.name = None

    def _open(self, request):
        try:
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                return response.read()
        except (OSError, http.client.HTTPException) as error:
            raise DeviceError(f"{self.address}: {error}") from error

    def read(self, path):
        return self._open(self.base + quote(f"/{path}"))

    def page(self, path):
        body = self.read(path).decode(errors="replace")
        match = re.search(r"const json\s*=\s*'(.*)'", body)
        if not match:
            raise DeviceError(f"{self.address}: no file list at /{path}")
        try:
            return json.loads(match.group(1))
        except json.JSONDecodeError:
            return json.loads(match.group(1).replace("\\'", "'"))

    def _list(self, path):
        page = self.page(path)
        self.name = page.get("deviceName", self.name)
        return {
            item["name"]: Entry(
                item["isDirectory"],
                item.get("size", 0),
                int(time.mktime(time.strptime(item["date"], "%Y-%m-%d %H:%M"))) // 60,
            )
            for item in page["fileList"]
        }

    def _write(self, path, data):
        if self.stat(path) is not None:
            raise DeviceError(f"{path} exists, and replacing it needs USB")
        folder, name = split(path)
        boundary = uuid.uuid4().hex
        header = name.replace('"', "%22")
        body = (
            f"--{boundary}\r\n"
            f'Content-Disposition: form-data; name="file"; filename="{header}"\r\n'
            "Content-Type: application/octet-stream\r\n\r\n"
        ).encode() + data + f"\r\n--{boundary}--\r\n".encode()
        request = urllib.request.Request(
            self.base + quote(f"/{folder}/"),
            data=body,
            headers={"Content-Type": f"multipart/form-data; boundary={boundary}"},
        )
        reply = self._open(request)
        try:
            saved = json.loads(reply)[0]["name"]
        except (ValueError, LookupError, TypeError) as error:
            raise DeviceError(f"upload of {path} failed: {reply[:200]!r}") from error
        if saved != name:
            raise DeviceError(f"the Supernote saved {path} as {saved}")


def gio(*args):
    result = subprocess.run(["gio", *args], capture_output=True, text=True)
    if result.returncode:
        raise DeviceError(result.stderr.strip() or f"gio {args[0]} failed")
    return result.stdout


class Usb(Device):
    can_modify = True

    def __init__(self, storage):
        super().__init__()
        self.storage = storage.rstrip("/")

    @classmethod
    def find(cls):
        mounts = gio("mount", "-li")
        uris = sorted(set(re.findall(r"mtp://Supernote[^\s'\"]*", mounts)))
        if len(uris) != 1:
            raise DeviceError(
                "no Supernote on USB" if not uris else f"several on USB: {uris}"
            )
        root = uris[0].rstrip("/")
        try:
            gio("mount", root)
        except DeviceError:
            pass  # already mounted
        for line in gio("list", "-l", root).splitlines():
            storage = f"{root}/{quote(line.split(chr(9))[0])}"
            device = cls(storage)
            if "Document" in device.list(""):
                return device
        raise DeviceError("no Document folder over USB. Is the Supernote unlocked?")

    def uri(self, path):
        return f"{self.storage}/{quote(path)}" if path else self.storage

    def _list(self, path):
        output = gio("list", "-l", "-h", "-a", "time::modified", self.uri(path))
        entries = {}
        for line in output.splitlines():
            name, size, kind, *rest = line.split("\t")
            modified = re.search(r"time::modified=(\d+)", " ".join(rest))
            entries[name] = Entry(
                kind == "(directory)",
                int(size),
                int(modified.group(1)) // 60 if modified else 0,
            )
        return entries

    def read(self, path):
        with tempfile.TemporaryDirectory() as scratch:
            target = Path(scratch) / "file"
            gio("copy", self.uri(path), str(target))
            return target.read_bytes()

    def _write(self, path, data):
        with tempfile.NamedTemporaryFile() as source:
            source.write(data)
            source.flush()
            gio("copy", source.name, self.uri(path))

    def _delete(self, path):
        gio("remove", self.uri(path))

    def _mkdir(self, path):
        gio("mkdir", self.uri(path))


def local_address():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        try:
            probe.connect(("10.255.255.255", 1))
        except OSError:
            return None
        return probe.getsockname()[0]


def scan():
    """Supernotes with Browse & Access on, on this machine's /24."""
    own = local_address()
    if own is None:
        return []
    prefix = own.rsplit(".", 1)[0]

    def probe(number):
        address = f"{prefix}.{number}"
        try:
            socket.create_connection((address, PORT), timeout=0.5).close()
            device = WiFi(address, timeout=3)
            device.list("")
        except (OSError, DeviceError, ValueError, KeyError):
            return None
        return device if device.name else None

    with ThreadPoolExecutor(max_workers=64) as pool:
        return [device for device in pool.map(probe, range(1, 255)) if device]
