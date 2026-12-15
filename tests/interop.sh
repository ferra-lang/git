#!/bin/sh
# Interoperability gate: ferra-git <-> host git CLI, plus
# clone/fetch/push against a local git http-backend fixture.
# Usage: FERRA=/path/to/ferra sh tests/interop.sh
set -eu
FERRA="${FERRA:-ferra}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
"$FERRA" build >/dev/null
FG="$ROOT/target/ferra-git"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"; kill %1 2>/dev/null || true' EXIT

echo "== ferra-git creates, host git reads =="
mkdir -p "$WORK/a/sub"
cd "$WORK/a"
"$FG" init . >/dev/null
"$FG" config user.name "Test User"
"$FG" config user.email test@example.com
echo "hello world" > hello.txt
echo nested > sub/nested.txt
printf 'target/\n*.log\n' > .gitignore
echo x > debug.log
"$FG" add .
"$FG" commit -m "initial commit" >/dev/null
echo second >> hello.txt
"$FG" add hello.txt
"$FG" commit -m "second commit" >/dev/null
"$FG" branch feature
"$FG" checkout feature >/dev/null
echo feat > feat.txt
"$FG" add feat.txt
"$FG" commit -m "feature work" >/dev/null
"$FG" checkout main >/dev/null
test ! -e feat.txt
git fsck --strict
test "$(git log --oneline --all | wc -l)" = "3"
test -z "$(git status --porcelain)"
echo "ok: host git log/fsck/status clean"

echo "== host git packs, ferra-git reads =="
mkdir "$WORK/b"
cd "$WORK/b"
git init -q -b main .
git config user.email a@b.c
git config user.name Host
echo one > a.txt
git add .
git commit -qm "host one"
echo three >> a.txt
git commit -qam "host two"
git gc -q --aggressive --prune=now
test "$("$FG" log --oneline | wc -l)" = "2"
"$FG" status | grep -q "working tree clean"
echo "ok: packed repo readable"

echo "== clone/fetch/push over smart HTTP =="
mkdir "$WORK/serve"
git clone -q --bare "$WORK/b" "$WORK/serve/repo.git"
cat > "$WORK/fixture.py" <<'PYEOF'
import http.server, subprocess, os, sys
from urllib.parse import urlsplit
ROOT = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def _run(self, body=b""):
        u = urlsplit(self.path)
        env = dict(os.environ, GIT_PROJECT_ROOT=ROOT, GIT_HTTP_EXPORT_ALL="1",
                   PATH_INFO=u.path, QUERY_STRING=u.query,
                   REQUEST_METHOD=self.command, REMOTE_USER="ferra",
                   CONTENT_TYPE=self.headers.get("Content-Type", ""),
                   CONTENT_LENGTH=str(len(body)))
        p = subprocess.run(["git", "http-backend"], input=body,
                           capture_output=True, env=env)
        head, _, payload = p.stdout.partition(b"\r\n\r\n")
        if not payload:
            head, _, payload = p.stdout.partition(b"\n\n")
        status, headers = 200, []
        for line in head.replace(b"\r\n", b"\n").split(b"\n"):
            if b":" in line:
                k, v = line.split(b":", 1)
                if k.lower() == b"status":
                    status = int(v.split()[0])
                else:
                    headers.append((k.decode(), v.strip().decode()))
        self.send_response(status)
        for k, v in headers:
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)
    def do_GET(self):
        self._run()
    def do_POST(self):
        self._run(self.rfile.read(int(self.headers.get("Content-Length", 0))))
    def log_message(self, *a):
        pass
http.server.HTTPServer(("127.0.0.1", 18765), H).serve_forever()
PYEOF
python3 "$WORK/fixture.py" "$WORK/serve" >/dev/null 2>&1 </dev/null &
sleep 1
cd "$WORK"
"$FG" clone http://127.0.0.1:18765/repo.git clone >/dev/null 2>&1
cd clone
test "$("$FG" log --oneline | wc -l)" = "2"
git fsck --strict
"$FG" config user.name Clone
"$FG" config user.email c@d.e
echo cloned > new.txt
"$FG" add new.txt
"$FG" commit -m "from ferra clone" >/dev/null
"$FG" push >/dev/null
test "$(git -C "$WORK/serve/repo.git" log --oneline | wc -l)" = "3"
"$FG" fetch >/dev/null
"$FG" push | grep -q "Everything up-to-date"
echo "ok: clone/fetch/push"
echo "ALL INTEROP CHECKS PASSED"
