import argparse
import contextlib
import fcntl
import fnmatch
import os
import subprocess
import sys
import time
import uuid
from pathlib import Path

from .device import ID_FILE, DeviceError, Usb, WiFi, scan
from .digest import MODEL, Digests
from .inbox import Inbox
from .library import IN, OUT, Library, detached_warning
from .sync import Sync, import_exports

POLL_SECONDS = 120


@contextlib.contextmanager
def lock(library, name=".lock"):
    with (library.data / name).open("w") as file:
        fcntl.flock(file, fcntl.LOCK_EX)
        yield


def connect(library, usb=False, search=True, timeout=60):
    """The paired Supernote, or DeviceError."""
    config = library.config()
    if not config["id"]:
        raise DeviceError("not paired yet: run sn pair")
    if usb:
        device = Usb.find()
        if device.identity() != config["id"]:
            raise DeviceError("the Supernote on USB is not the paired one")
        return device
    if config["address"]:
        with contextlib.suppress(DeviceError):
            device = WiFi(config["address"], timeout=5)
            if device.identity() == config["id"]:
                device.timeout = timeout
                return device
    for device in scan() if search else []:
        with contextlib.suppress(DeviceError):
            if device.identity() == config["id"]:
                device.timeout = timeout
                config["address"] = device.address
                library.save_config(config)
                return device
    raise DeviceError("the paired Supernote was not found. Is Browse & Access on?")


def choose(devices):
    if not devices:
        raise DeviceError("no Supernote found. Turn on Browse & Access, or give its IP.")
    for number, device in enumerate(devices, 1):
        print(f"{number}. {device.name}  {device.address}")
    answer = input("Which one is yours? ")
    if not answer.isdigit() or not 0 < int(answer) <= len(devices):
        raise DeviceError("nothing picked")
    return devices[int(answer) - 1]


def pair(library, args):
    if args.usb:
        device = Usb.find()
    elif args.address:
        device = WiFi(args.address)
    else:
        device = choose(scan())
    identity = device.identity()
    if identity is None:
        identity = uuid.uuid4().hex
        device.write(ID_FILE, identity.encode())
    config = library.config()
    config["id"] = identity
    if not args.usb:
        config["address"] = device.address
    library.save_config(config)
    print("Paired.")


def select(library, entries, patterns):
    chosen = []
    for pattern in patterns:
        path = Path(pattern).expanduser()
        forms = [pattern.rstrip("/")]
        for candidate in (path.resolve(), path):
            if candidate.is_relative_to(library.root):
                forms.append(candidate.relative_to(library.root).as_posix())
        matches = [
            name for name in entries
            if any(
                form in (".", name) or name.startswith(form + "/")
                or fnmatch.fnmatch(name, form)
                for form in forms
            )
        ]
        if not matches:
            raise SystemExit(f"sn: no PDF or EPUB in {library.root} matches {pattern}")
        chosen += matches
    return sorted(set(chosen))


def set_status(library, names, status):
    entries = library.manifest()
    for name in names:
        if entries[name][0] != status:
            entries[name][0] = status
            print(f"checked {status}: {name}")
    library.save_manifest(entries)


def check_in(library, names):
    state = library.state()
    on_device = [name for name in names if name in state["pdfs"]]
    set_status(library, names, IN)
    if not on_device:
        return
    try:
        sync = Sync(library, connect(library, search=False, timeout=5))
        for name in on_device:
            sync.guarded(name, sync.pull_ink, name)
        report(sync)
    except DeviceError:
        print("Supernote not reachable: the next sync saves the ink before removing.")
    print("Removal from the Supernote happens at the next sn sync --usb.")


def pick(library):
    entries = library.manifest()
    if not entries:
        raise SystemExit(f"sn: no PDFs or EPUBs in {library.root}")
    lines = "".join(
        f"[{'x' if status == OUT else ' '}] {name}\n"
        for name, (status, _) in sorted(entries.items())
    )
    result = subprocess.run(
        ["fzf", "--multi", "--header", "Tab marks, Enter toggles checkout"],
        input=lines, stdout=subprocess.PIPE, text=True,
    )
    names = [line[4:] for line in result.stdout.splitlines()]
    check_in(library, [name for name in names if entries[name][0] == OUT])
    set_status(library, [name for name in names if entries[name][0] == IN], OUT)


def report(sync, quiet=False):
    groups = (("", sync.done), ("waiting: ", sync.waiting), ("! ", sync.attention))
    for prefix, lines in groups:
        for line in lines:
            if prefix or not quiet:
                print(prefix + line)
    if not quiet and not any(lines for _, lines in groups):
        print("Nothing to do.")


def report_changes(changes):
    for name in changes["added"]:
        print(f"new: {name}")
    for old, new in changes["moved"]:
        print(f"moved: {old} -> {new}")
    for name in changes["missing"]:
        print(f"! missing: {name}")
    for name in changes["detached"]:
        print(f"! {detached_warning(name)}")


def unsynced(library):
    """Documents whose move, send or removal the Supernote has not seen yet."""
    entries, state, _ = library.refresh(apply=False)
    sends = [name for name, (value, content) in entries.items()
             if value == OUT and state["pdfs"].get(name, {}).get("hash") != content]
    removals = [name for name in state["pdfs"] if entries.get(name, [IN])[0] != OUT]
    return sorted(sends + removals)


def status(library, args):
    entries, state, changes = library.refresh(apply=False)
    report_changes(changes)
    print(f"{sum(s == OUT for s, _ in entries.values())} of {len(entries)} checked out")
    try:
        sync = Sync(library, connect(library, args.usb, search=False, timeout=5), dry=True)
        sync.run()
        report(sync)
    except DeviceError as error:
        print(f"({error})")
        for name, (value, content) in sorted(entries.items()):
            if value == OUT and state["pdfs"].get(name, {}).get("hash") != content:
                print(f"waiting: send {name}")
        for name in sorted(state["pdfs"]):
            if entries.get(name, [IN])[0] != OUT:
                print(f"waiting: remove {name} (needs USB)")


def run_sync(library, args):
    try:
        device = connect(library, args.usb)
    except DeviceError:
        if args.quiet:
            return
        raise
    with lock(library):
        sync = Sync(library, device, force=args.force)
        sync.run()
    report(sync, args.quiet)


def snapshot(library):
    files = [library.manifest_path, *library.pdfs().values()]
    return {(str(path), path.stat().st_mtime_ns) for path in files}


def watch(library, args):
    connected, seen = False, None
    while True:
        try:
            device = connect(library, search=False, timeout=5)
            interval = library.config()["interval_hours"] * 3600
            due = time.time() - library.state()["last_pull"] >= interval
            if not connected or due or snapshot(library) != seen:
                with lock(library):
                    sync = Sync(library, device)
                    sync.run(trees=due)
                report(sync, quiet=True)
                seen = snapshot(library)
            connected = True
        except (DeviceError, OSError) as error:
            if connected:
                print(f"({error})")
            connected = False
        time.sleep(library.config().get("poll_seconds", POLL_SECONDS))


def parser():
    top = argparse.ArgumentParser(
        prog="sn", description="Keep a Supernote in step with a folder of documents."
    )
    top.add_argument(
        "--lib", default=os.environ.get("SN_LIB", "~/docs/lib"),
        help="library folder (default: $SN_LIB or ~/docs/lib)",
    )
    commands = top.add_subparsers(dest="command", required=True)

    def add(name, text):
        return commands.add_parser(name, help=text)

    add("init", "create the manifest and config")
    add("regen", "rescan the library").add_argument(
        "--prune", action="store_true", help="forget missing documents")
    pairing = add("pair", "pick your Supernote")
    pairing.add_argument("address", nargs="?")
    pairing.add_argument("--usb", action="store_true")
    for name, text in (("checkout", "send documents to the Supernote"),
                       ("checkin", "take documents off the Supernote")):
        add(name, text).add_argument("paths", nargs="+", help="files, folders or globs")
    add("pick", "choose documents interactively")
    add("status", "show what a sync would do").add_argument("--usb", action="store_true")
    syncing = add("sync", "send documents, pull ink and notes")
    syncing.add_argument("--usb", action="store_true", help="also replace and remove")
    syncing.add_argument("--force", action="store_true",
                         help="replace documents even if they have ink")
    syncing.add_argument("--quiet", action="store_true")
    add("import", "copy the device's EXPORT/").add_argument("--usb", action="store_true")
    add("watch", "sync while the Supernote is reachable")
    add("digest", "read the digests in a .snbak file").add_argument("backup", type=Path)
    add("fix", "correct a digest comment's transcript").add_argument("id")
    converting = add("inbox", "turn categorized digests into Obsidian notes")
    converting.add_argument("--redo", metavar="ID|SOURCE|CATEGORY",
                            help="convert again, beside the existing note")
    converting.add_argument("--model", help="claude or an Ollama model; also runs searches")
    return top


def run(args):
    library = Library(args.lib)
    if args.command == "init":
        if not library.root.is_dir():
            raise SystemExit(f"sn: {library.root} is not a folder")
        library.init()
        report_changes(library.refresh()[2])
        return
    if not library.initialized:
        raise SystemExit("sn: run sn init first")

    if args.command == "regen":
        with lock(library):
            entries, _, changes = library.refresh()
            if args.prune:
                for name in changes["missing"]:
                    del entries[name]
                library.save_manifest(entries)
                changes["missing"] = []
            report_changes(changes)
    elif args.command in ("checkout", "checkin", "pick"):
        with lock(library):
            entries, _, changes = library.refresh()
            report_changes(changes)
            if args.command == "pick":
                pick(library)
                return
            names = select(library, entries, args.paths)
            if args.command == "checkout":
                set_status(library, names, OUT)
            else:
                check_in(library, names)
    elif args.command == "pair":
        pair(library, args)
    elif args.command == "status":
        status(library, args)
    elif args.command == "sync":
        run_sync(library, args)
    elif args.command == "import":
        copied = import_exports(library, connect(library, args.usb))
        for path in copied:
            print(f"imported {path}")
        if not copied:
            print("Nothing new in EXPORT/.")
    elif args.command == "watch":
        watch(library, args)
    elif args.command == "inbox":
        waiting = unsynced(library)
        if waiting:
            raise SystemExit(
                "sn: run sn sync --usb first, still waiting on:\n  " + "\n  ".join(waiting))
        with lock(library, ".inbox.lock"):
            Inbox(library, args.model).run(args.redo, lambda line: print(line, flush=True))
    elif args.command == "fix":
        with lock(library):
            changed = Digests(library, library.config()["folder"]).fix(args.id)
        print("saved" if changed else "unchanged")
    elif args.command == "digest":
        with lock(library):
            digests = Digests(library, library.config()["folder"])
            print(digests.update(args.backup.name, args.backup.read_bytes()))
            model = library.config().get("ocr_model", MODEL)
            if model:
                print(f"transcribed {digests.transcribe(model)} comments")


def main():
    try:
        run(parser().parse_args())
    except (DeviceError, OSError, ValueError) as error:
        sys.exit(f"sn: {error}")
    except KeyboardInterrupt:
        sys.exit(130)
