"""Filesystem policy for the independent, network-isolated Craft MCP launcher."""
import json
import stat
from pathlib import Path


def load_json(path):
    if path.stat().st_size > 1_000_000:
        raise ValueError("JSON document exceeds 1 MB")
    return json.loads(path.read_text(encoding="utf-8"))


def no_links(path):
    for component in (path, *path.parents):
        try:
            if stat.S_ISLNK(component.lstat().st_mode):
                raise ValueError("symlinks are not authorized for media/project/output paths")
        except FileNotFoundError:
            continue
    return path


class Policy:
    def __init__(self, config):
        self.config = config
        self.write_root = self._root(config["writeRoot"])
        self.read_roots = [self._root(p) for p in config["readRoots"]]
        if any(self.write_root.is_relative_to(p) or p.is_relative_to(self.write_root) for p in self.read_roots):
            raise ValueError("raw read roots and derived write root must be disjoint")
        if type(config.get("concurrency", 1)) is not int or type(config.get("timeoutSeconds", 1200)) is not int or not 1 <= config.get("concurrency", 1) <= 4 or not 30 <= config.get("timeoutSeconds", 1200) <= 7200:
            raise ValueError("concurrency must be integer 1..4 and job deadline integer 30..7200 seconds")
        if type(config.get("maxAutomaticRepairAttempts", 2)) is not int or not 0 <= config.get("maxAutomaticRepairAttempts", 2) <= 3:
            raise ValueError("automatic repair budget must be integer 0..3")

    @staticmethod
    def _root(value):
        p = Path(value)
        if not p.is_absolute() or ".." in p.parts or p == Path("/"):
            raise ValueError("authorization roots must be absolute, non-root paths without traversal")
        return no_links(p)

    def read(self, value, raw=False):
        p = self._root(value)
        roots = self.read_roots if raw else [*self.read_roots, self.write_root]
        if not any(p.is_relative_to(root) for root in roots):
            raise ValueError("path is outside authorized read roots")
        if not p.is_file() or p.stat().st_size == 0:
            raise ValueError("input is missing, empty, or not a regular file")
        return p

    def write(self, value):
        p = self._root(value)
        if not p.is_relative_to(self.write_root) or p == self.write_root:
            raise ValueError("path is outside the derived write root")
        no_links(p.parent)
        p.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        return p

    def sandbox(self, argv, cwd=None):
        c = self.config
        args = [c["bubblewrap"], "--unshare-all", "--die-with-parent", "--new-session",
                "--ro-bind", "/nix/store", "/nix/store", "--proc", "/proc", "--dev", "/dev",
                "--tmpfs", "/tmp", "--dir", "/tmp/home", "--dir", "/tmp/config",
                "--dir", "/tmp/data", "--dir", "/tmp/cache", "--dir", "/tmp/runtime",
                "--dir", "/bin", "--ro-bind", c["bash"], "/bin/sh", "--clearenv",
                "--setenv", "HOME", "/tmp/home", "--setenv", "XDG_CONFIG_HOME", "/tmp/config",
                "--setenv", "XDG_DATA_HOME", "/tmp/data", "--setenv", "XDG_CACHE_HOME", "/tmp/cache",
                "--setenv", "XDG_RUNTIME_DIR", "/tmp/runtime", "--setenv", "TMPDIR", "/tmp",
                "--setenv", "PATH", c["toolPath"], "--setenv", "RAYON_NUM_THREADS", "3",
                "--setenv", "OMP_NUM_THREADS", "3"]
        for root in self.read_roots:
            if root.exists():
                no_links(root)
                args += ["--ro-bind", str(root), str(root)]
        self.write_root.mkdir(parents=True, exist_ok=True, mode=0o700)
        no_links(self.write_root)
        args += ["--bind", str(self.write_root), str(self.write_root), "--remount-ro", "/", "--chdir", str(cwd or self.write_root)]
        return [*args, *argv]
