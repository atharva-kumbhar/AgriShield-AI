"""Start local-only API and prebuilt web preview; no public deployment."""
from pathlib import Path
import json, os, socket, subprocess, sys, time, urllib.request
root = Path(__file__).resolve().parent
if not (root / 'mobile/build/web/index.html').is_file():
    raise SystemExit('Web bundle missing. Build it using README.md first.')
for port in (8100, 8180):
    with socket.socket() as probe:
        try:
            probe.bind(('127.0.0.1', port))
        except OSError:
            raise SystemExit(f'Port {port} is occupied. Existing processes were left untouched.')
subprocess.run([sys.executable, '-m', 'app.services.catalogue', '--seed'], cwd=root / 'backend', check=True)
logs = root / 'logs'
logs.mkdir(exist_ok=True)
processes = []
commands = [
    ([sys.executable, '-m', 'uvicorn', 'app.main:app', '--host', '127.0.0.1', '--port', '8100'], root / 'backend', 'api'),
    ([sys.executable, '-m', 'http.server', '8180', '--bind', '127.0.0.1', '--directory', str(root / 'mobile/build/web')], root, 'web'),
]
for command, cwd, label in commands:
    with (logs / f'{label}.log').open('a', encoding='utf-8') as output:
        proc = subprocess.Popen(command, cwd=cwd, stdout=output, stderr=subprocess.STDOUT,
                                creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0), env={**os.environ, 'ALLOWED_ORIGINS':'http://localhost:8180,http://127.0.0.1:8180'})
    processes.append({'service': label, 'pid': proc.pid})
(logs / 'preview-processes.json').write_text(json.dumps(processes, indent=2))
for url in ('http://localhost:8100/api/v1/health', 'http://localhost:8180'):
    for attempt in range(20):
        try:
            with urllib.request.urlopen(url, timeout=2) as response:
                if response.status == 200: break
        except Exception:
            if attempt == 19: raise SystemExit(f'Preview did not become ready: {url}. See logs.')
            time.sleep(0.5)
print('Open http://localhost:8180 — local development preview only.')
print('API: http://localhost:8100/api/v1/health')
print('Process IDs saved in logs/preview-processes.json.')
