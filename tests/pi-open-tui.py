"""Installed Pi TUI smoke: display, extension command, resize, exit; no model requests.
Run in a sandbox with an empty HOME. Use only a local slash command.
"""
import fcntl
import json
import os
from pathlib import Path
import pty
import re
import select
import signal
import struct
import subprocess
import sys
import termios
import time

pi, *packages = sys.argv[1:]
assert packages, 'provide the Open TUI package'
agent = Path(os.environ['HOME']) / '.pi/agent'
agent.mkdir(parents=True, exist_ok=True)
assert not (agent / 'settings.json').exists(), 'use an empty fixture home'
(agent / 'settings.json').write_text(json.dumps({
    'packages': packages,
    'enableAnalytics': False,
    'enableInstallTelemetry': False,
    # Model a returning user so the first-run animation cannot consume the keys under test.
    'radiusIntroShown': True,
}))
master, slave = pty.openpty()
buffer = bytearray()

def size(columns):
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH', 40, columns, 0, 0))

def expect(text):
    deadline = time.monotonic() + 16
    while time.monotonic() < deadline:
        if text in re.sub(rb'\x1b\[[0-?]*[ -/]*[@-~]', b'', buffer):
            return
        if select.select([master], [], [], 0.1)[0]:
            block = os.read(master, 32768)
            if not block:
                break
            buffer.extend(block)
            assert len(buffer) < 4_000_000, 'unbounded terminal output'
    raise AssertionError(f'no {text!r} in the fixture terminal: {bytes(buffer[-750:])!r}')

size(110)
with subprocess.Popen([pi + '/bin/pi', '--offline', '--no-session', '--approve', '--model', 'openai/gpt-6.1-sol'],
                      stdin=slave, stdout=slave, stderr=slave, start_new_session=True) as process:
    try:
        expect(b"Let's build something great")
        if any('rpiv-todo' in Path(p).name for p in packages):
            os.write(master, b'/todos\r')
            expect(b'No todos yet.')
            print('PASS /todos in Open TUI without an i18n or workflow dependency')
        os.write(master, b'/open-tui\r')
        expect(b'Open TUI Settings')
        size(64)
        os.kill(process.pid, signal.SIGWINCH)
        os.write(master, b'\x1b')
        time.sleep(0.25)
        os.write(master, b'\x04')
        process.wait(timeout=12)
        assert process.returncode == 0
        assert json.loads((agent / 'open-tui.json').read_text())['enabled'] is True
    finally:
        if process.poll() is None:
            process.kill()
        os.close(slave)
        os.close(master)
print('PASS packaged Open TUI header, /open-tui settings, resize and normal exit; no prompt or credentials')
