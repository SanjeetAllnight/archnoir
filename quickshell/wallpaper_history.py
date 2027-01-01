"""Recent palettes observed by the HUD and selection via niri's restore action."""
import fcntl
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

home = Path.home()
state = home / ".config/niri/current-wallpaper"
directory = Path(os.environ.get("XDG_STATE_HOME") or home / ".local/state") / "archnoir"
history = directory / "wallpapers.json"


def replace(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as temp:
        temp.write(data)
    os.replace(temp.name, path)


def is_displayed(path):
    if shutil.which("swww"):
        result = subprocess.run(["swww", "query"], capture_output=True, text=True)
        return any(line.endswith("image: " + path) for line in result.stdout.splitlines())
    # swaybg is started in the background by set-wallpaper. Check its argv
    # before accepting the state file as evidence of a successful change.
    for pid in subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "swaybg"],
                              capture_output=True, text=True).stdout.split():
        try:
            args = Path("/proc", pid, "cmdline").read_bytes().split(b"\0")
            if os.fsencode(path) in args:
                return True
        except OSError:
            continue
    return False


def entries():
    try:
        rows = json.loads(history.read_text())
    except (OSError, ValueError):
        return []
    return [r for r in rows if isinstance(r, dict) and isinstance(r.get("path"), str)
            and Path(r["path"]).is_file() and len(r.get("swatches", [])) == 3]


def apply(path):
    if not Path(path).is_file():
        raise ValueError("Wallpaper no longer exists")
    previous = state.read_bytes() if state.exists() else None
    selected = os.fsencode(path) + b"\n"
    replace(state, selected)
    try:
        subprocess.run([home / ".local/bin/set-wallpaper", "--restore"], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(16):
            if is_displayed(path):
                return
            time.sleep(0.08)
        raise RuntimeError("Wallpaper setter did not apply the image")
    except Exception:
        if state.exists() and state.read_bytes() == selected:
            if previous is None:
                state.unlink()
            else:
                replace(state, previous)
                subprocess.run([home / ".local/bin/set-wallpaper", "--restore"],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        raise


def main():
    command, *args = sys.argv[1:]
    if command == "gallery":
        from PIL import Image
        images = []
        for path in sorted(Path(args[0]).absolute().iterdir(), key=lambda p: p.name.casefold()):
            if path.name.startswith(".") or not path.is_file():
                continue
            try:
                with Image.open(path) as image:
                    if image.format in {"PNG", "JPEG", "WEBP", "BMP", "GIF"}:
                        preview = path
                        if image.format == "WEBP":
                            import hashlib
                            cache = Path(os.getenv("XDG_CACHE_HOME") or home / ".cache") / "archnoir/previews"
                            cache.mkdir(mode=0o700, parents=True, exist_ok=True)
                            key = hashlib.sha256(os.fsencode(path) + str(path.stat().st_mtime_ns).encode()).hexdigest()
                            preview = cache / (key + ".png")
                            if not preview.exists():
                                image.thumbnail((540, 540))
                                image.save(preview)
                        images.append(dict(path=str(path), url=preview.as_uri()))
            except (OSError, ValueError, Image.DecompressionBombError):
                continue
        print(json.dumps(images))
        return
    directory.mkdir(parents=True, exist_ok=True)
    with (directory / "wallpapers.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if command == "apply":
            apply(args[0])
        rows = entries()
        if command == "record":
            path, *swatches = args[:4]
            # F1 writes the selection just before starting the wallpaper process.
            for _ in range(12):
                if not Path(path).is_file() or not state.exists() or state.read_text().rstrip("\n") != path:
                    return
                if is_displayed(path):
                    break
                time.sleep(0.08)
            else:
                return
            if state.read_text().rstrip("\n") == path:
                rows = [dict(path=path, swatches=swatches)] + [r for r in rows if r["path"] != path]
                rows = rows[:8]
                replace(history, json.dumps(rows).encode())
                if len(args) > 4:
                    import desktop_palette
                    desktop_palette.apply(json.loads(args[4]))
        print(json.dumps(rows))


if __name__ == "__main__":
    main()
