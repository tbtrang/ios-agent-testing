#!/usr/bin/env python3
"""Đẩy kết quả test (report.md của skill ios-app-tester) lên BrowserStack Test Management.

Dùng:
  python3 -I bs_push.py check
  python3 -I bs_push.py projects
  python3 -I bs_push.py push <REPORT_DIR> --project PR-12 [--folder TEN] [--run-name TEN]
                              [--attach] [--dry-run] [--force]

Tài khoản đọc từ biến môi trường BROWSERSTACK_USERNAME / BROWSERSTACK_ACCESS_KEY,
hoặc từ file ~/.browserstack/credentials (dòng KEY=VALUE). Không bao giờ in access key.
Chỉ dùng thư viện chuẩn Python 3.9 (có sẵn trên macOS khi đã cài Xcode).
"""
import argparse
import base64
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

API = os.environ.get("BS_API_BASE", "https://test-management.browserstack.com").rstrip("/")
CRED_FILE = os.path.expanduser("~/.browserstack/credentials")
STATUS_MAP = {"PASS": "passed", "FAIL": "failed", "BLOCKED": "blocked", "SKIP": "skipped", "SKIPPED": "skipped"}


def die(msg, code=1):
    print(msg, file=sys.stderr)
    sys.exit(code)


# ---------- tài khoản ----------
def load_creds():
    user = os.environ.get("BROWSERSTACK_USERNAME", "").strip()
    key = os.environ.get("BROWSERSTACK_ACCESS_KEY", "").strip()
    if (not user or not key) and os.path.isfile(CRED_FILE):
        with open(CRED_FILE, encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                v = v.strip().strip('"').strip("'")
                if k.strip() == "BROWSERSTACK_USERNAME" and not user:
                    user = v
                elif k.strip() == "BROWSERSTACK_ACCESS_KEY" and not key:
                    key = v
    if not user or not key:
        die("CẦN LÀM: chưa có tài khoản BrowserStack. Chạy init-credentials.sh rồi tự điền "
            "BROWSERSTACK_USERNAME và BROWSERSTACK_ACCESS_KEY vào " + CRED_FILE, 2)
    return user, key


# ---------- HTTP ----------
class Api:
    def __init__(self, user, key):
        self.user, self.key = user, key
        self.auth = "Basic " + base64.b64encode((user + ":" + key).encode()).decode()

    def call(self, method, path, body=None, query=None):
        url = API + path
        if query:
            url += "?" + urllib.parse.urlencode(query)
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method)
        req.add_header("Authorization", self.auth)
        req.add_header("Accept", "application/json")
        if data is not None:
            req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                txt = r.read().decode("utf-8", "replace")
                return r.status, (json.loads(txt) if txt.strip() else {})
        except urllib.error.HTTPError as e:
            txt = e.read().decode("utf-8", "replace")
            try:
                return e.code, json.loads(txt)
            except ValueError:
                return e.code, {"raw": txt[:500]}
        except urllib.error.URLError as e:
            die("LỖI mạng khi gọi BrowserStack: %s" % e.reason)

    def ok(self, method, path, body=None, query=None, what=""):
        code, js = self.call(method, path, body, query)
        if code == 401:
            die("LỖI 401: sai username hoặc access key BrowserStack (kiểm tra " + CRED_FILE + ")", 2)
        if code >= 300 or (isinstance(js, dict) and js.get("success") is False):
            die("LỖI %s khi %s: %s" % (code, what or path, json.dumps(js, ensure_ascii=False)[:600]))
        return js

    def paged(self, path, key, query=None):
        out, page = [], 1
        while True:
            q = dict(query or {})
            q.update({"p": page, "page_size": 100})
            js = self.ok("GET", path, query=q, what="đọc " + key)
            out.extend(js.get(key) or [])
            info = js.get("info") or {}
            if not info.get("next"):
                return out
            page += 1

    def post_result_multipart(self, path, payload, files):
        """Gửi 1 kết quả kèm file đính kèm bằng curl (multipart)."""
        # Phần payload phải có type application/json -> ghi ra file tạm rồi gửi bằng -F "payload=<file;type=..."
        cmd = ["curl", "-sS", "-o", "-", "-w", "\n%{http_code}", "-X", "POST", API + path,
               "-H", "Authorization: " + self.auth]
        tmp = os.path.join(os.path.dirname(files[0]), ".bs_payload.json")
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(payload, f)
        cmd += ["-F", "payload=<" + tmp + ";type=application/json"]
        for fp in files:
            name = os.path.basename(fp)
            cmd += ["-F", "%s=@%s" % (name, fp)]
        try:
            res = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        finally:
            try:
                os.remove(tmp)
            except OSError:
                pass
        body, _, code = res.stdout.rpartition("\n")
        try:
            code = int(code)
        except ValueError:
            code = 0
        try:
            js = json.loads(body) if body.strip() else {}
        except ValueError:
            js = {"raw": body[:500]}
        return code, js


# ---------- đọc report ----------
def parse_report(report_dir):
    path = os.path.join(report_dir, "report.md")
    if not os.path.isfile(path):
        die("LỖI: không thấy " + path)
    text = open(path, encoding="utf-8").read()
    m = re.search(r"^#\s*Test Report:\s*(.+)$", text, re.M)
    meta = {"app": m.group(1).strip() if m else os.path.basename(os.path.dirname(report_dir.rstrip("/")))}
    for key, label in (("time", "Thời gian"), ("device", "Thiết bị"), ("env", "Môi trường"), ("build", "Bản build"),
                       ("source", "Nguồn")):
        mm = re.search(r"^-\s*" + label + r":\s*(.+)$", text, re.M)
        meta[key] = mm.group(1).strip() if mm else ""
    # report cũ của ios-app-tester không có dòng "- Nguồn:"
    if not re.match(r"^[a-z0-9-]+$", meta["source"]):
        meta["source"] = "ios-app-tester"
    results = []
    for line in text.splitlines():
        if not line.strip().startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 3 or not re.match(r"^TC-\w+", cells[0]):
            continue
        status = cells[2].upper()
        shots = []
        if len(cells) > 4:
            for s in re.split(r"[,\s]+", cells[4]):
                s = s.strip("`")
                if s and s != "-" and os.path.isfile(os.path.join(report_dir, s)):
                    shots.append(os.path.join(report_dir, s))
        results.append({"tc": cells[0], "name": cells[1], "status": status,
                        "note": cells[3] if len(cells) > 3 else "", "shots": shots})
    if not results:
        die("LỖI: report.md không có dòng kết quả nào dạng | TC-xxx | Tên | PASS/FAIL/BLOCKED | ...")
    bugs = {}
    bpath = os.path.join(report_dir, "bugs.md")
    if os.path.isfile(bpath):
        for sec in re.split(r"(?m)^###\s+", open(bpath, encoding="utf-8").read())[1:]:
            title = sec.splitlines()[0].strip()
            mm = re.search(r"Test case:\s*(TC-\w+)", sec)
            if mm:
                bugs.setdefault(mm.group(1), []).append(title)
    return meta, results, bugs


def parse_test_case_file(report_dir, tc):
    """Tìm file test case gốc: <WS>/apps/<app>/test-cases/<TC>-*.md (report ở <WS>/reports/<app>/<ts>)."""
    rd = os.path.abspath(report_dir)
    app_dir = os.path.basename(os.path.dirname(rd))
    ws = os.path.dirname(os.path.dirname(os.path.dirname(rd)))
    tdir = os.path.join(ws, "apps", app_dir, "test-cases")
    if not os.path.isdir(tdir):
        return {}
    for fn in sorted(os.listdir(tdir)):
        if fn.startswith(tc + "-") or fn == tc + ".md":
            text = open(os.path.join(tdir, fn), encoding="utf-8").read()
            info = {"steps": []}
            mm = re.search(r"Mức ưu tiên:\s*(\w+)", text)
            if mm and mm.group(1).capitalize() in ("Low", "Medium", "High", "Critical"):
                info["priority"] = mm.group(1).capitalize()
            mm = re.search(r"Điều kiện trước:\s*(.+)", text)
            if mm:
                info["preconditions"] = mm.group(1).strip()
            for line in text.splitlines():
                c = [x.strip() for x in line.strip().strip("|").split("|")]
                if len(c) >= 3 and re.match(r"^\d+$", c[0]):
                    info["steps"].append({"step": c[1], "result": c[2]})
            return info
    return {}


# ---------- BrowserStack ----------
def find_or_create_folder(api, project, name, dry):
    for f in api.paged("/api/v2/projects/%s/folders" % project, "folders"):
        if (f.get("name") or "").strip().lower() == name.strip().lower():
            return f["id"]
    if dry:
        print("[dry-run] sẽ tạo folder '%s'" % name)
        return "NEW-FOLDER"
    js = api.ok("POST", "/api/v2/projects/%s/folders" % project,
                {"folder": {"name": name, "description": "Tạo bởi skill browserstack-test-report"}},
                what="tạo folder")
    print("Đã tạo folder '%s' (id %s)" % (name, js["folder"]["id"]))
    return js["folder"]["id"]


def map_test_cases(api, project, folder_id, results, report_dir, dry, source="ios-app-tester"):
    existing = {}
    if folder_id != "NEW-FOLDER":
        for tc in api.paged("/api/v2/projects/%s/test-cases" % project, "test_cases",
                            {"folder_id": folder_id}):
            m = re.match(r"^(TC-\w+)\b", (tc.get("title") or "").strip())
            if m and m.group(1) not in existing:
                existing[m.group(1)] = tc["identifier"]
    mapping = {}
    for r in results:
        if r["tc"] in existing:
            mapping[r["tc"]] = existing[r["tc"]]
            continue
        title = "%s: %s" % (r["tc"], r["name"])
        if dry:
            print("[dry-run] sẽ tạo test case '%s'" % title)
            mapping[r["tc"]] = "NEW-" + r["tc"]
            continue
        info = parse_test_case_file(report_dir, r["tc"])
        body = {"name": title, "case_type": "Functional", "tags": [source]}
        if info.get("priority"):
            body["priority"] = info["priority"]
        if info.get("preconditions"):
            body["preconditions"] = info["preconditions"]
        if info.get("steps"):
            body["test_case_steps"] = info["steps"]
        js = api.ok("POST", "/api/v2/projects/%s/folders/%s/test-cases" % (project, folder_id),
                    {"test_case": body}, what="tạo test case " + r["tc"])
        tcobj = (js.get("data") or js).get("test_case") or {}
        mapping[r["tc"]] = tcobj.get("identifier")
        print("Đã tạo test case %s -> %s" % (r["tc"], mapping[r["tc"]]))
    return mapping


def add_result(api, project, run_id, case_id, r, bugs, attach):
    status = STATUS_MAP.get(r["status"], "skipped")
    desc = r["note"]
    if bugs.get(r["tc"]):
        desc += "\nBug: " + "; ".join(bugs[r["tc"]])
    path = "/api/v2/projects/%s/test-runs/%s/results" % (project, run_id)

    def send(st, d):
        payload = {"test_result": {"status": st, "description": d}, "test_case_id": case_id}
        if attach and r["shots"]:
            files = r["shots"][:10]
            payload["attachments"] = [os.path.basename(f) for f in files]
            return api.post_result_multipart(path, payload, files)
        return api.call("POST", path, payload)

    code, js = send(status, desc)
    if (code >= 300 or js.get("success") is False) and status not in ("passed", "failed"):
        # Trạng thái 'blocked' có thể không được bật trong project -> gửi 'skipped' và ghi rõ
        code, js = send("skipped", "[%s] %s" % (r["status"], desc))
        status = "skipped (gốc: %s)" % r["status"]
    if code == 401:
        die("LỖI 401: sai username hoặc access key", 2)
    if code >= 300 or js.get("success") is False:
        print("  LỖI %s: %s -> %s" % (r["tc"], code, json.dumps(js, ensure_ascii=False)[:300]))
        return False
    errs = js.get("attachment_errors") or []
    print("  %s (%s) -> %s%s" % (r["tc"], case_id, status,
                                 ", lỗi đính kèm: %s" % errs if errs else ""))
    return True


# ---------- lệnh ----------
def cmd_check(api):
    js = api.ok("GET", "/api/v2/projects", what="đọc danh sách project")
    print("BS_OK user=%s" % api.user)
    for p in js.get("projects") or []:
        print("  %s  %s" % (p.get("identifier"), p.get("name")))


def cmd_push(api, a):
    rd = os.path.abspath(os.path.expanduser(a.report_dir))
    marker = os.path.join(rd, "browserstack.json")
    if os.path.isfile(marker) and not a.force and not a.dry_run:
        old = json.load(open(marker, encoding="utf-8"))
        die("ĐÃ PUSH trước đó: test run %s (project %s). Thêm --force nếu muốn tạo run mới."
            % (old.get("test_run"), old.get("project")), 3)
    meta, results, bugs = parse_report(rd)
    folder = a.folder or meta["app"]
    fallback_device = "web" if meta["source"] == "web-app-tester" else "iOS"
    run_name = a.run_name or "%s | %s | %s" % (meta["app"], os.path.basename(rd), meta["device"] or fallback_device)
    print("Report: %s | %d test case | project %s | folder '%s'" % (meta["app"], len(results), a.project, folder))
    for r in results:
        print("  %s %s: %s%s" % (r["tc"], r["name"], r["status"],
                                 " (+%d ảnh)" % len(r["shots"]) if a.attach and r["shots"] else ""))

    api.ok("GET", "/api/v2/projects/%s" % a.project, what="kiểm tra project " + a.project)
    folder_id = find_or_create_folder(api, a.project, folder, a.dry_run)
    mapping = map_test_cases(api, a.project, folder_id, results, rd, a.dry_run, meta["source"])
    if a.dry_run:
        print("[dry-run] sẽ tạo test run '%s' với %d test case và gửi kết quả. Chưa gửi gì." % (run_name, len(results)))
        print("DRY_RUN_OK")
        return
    desc = "Thiết bị: %s\nMôi trường: %s\nBản build: %s\nThời gian: %s\nNguồn: %s (%s)" % (
        meta["device"], meta["env"], meta["build"], meta["time"], meta["source"], os.path.basename(rd))
    js = api.ok("POST", "/api/v2/projects/%s/test-runs" % a.project,
                {"test_run": {"name": run_name, "description": desc, "run_state": "in_progress",
                              "tags": [meta["source"]], "test_cases": list(mapping.values())}},
                what="tạo test run")
    run = js.get("testrun") or js.get("test_run") or {}
    run_id = run.get("identifier")
    if not run_id:
        die("LỖI: tạo test run nhưng không nhận được identifier: %s" % json.dumps(js)[:400])
    print("Đã tạo test run %s: %s" % (run_id, run_name))
    ok = 0
    for r in results:
        ok += add_result(api, a.project, run_id, mapping[r["tc"]], r, bugs, a.attach)
    with open(marker, "w", encoding="utf-8") as f:
        json.dump({"project": a.project, "test_run": run_id, "folder_id": folder_id,
                   "test_cases": mapping, "results_sent": ok}, f, indent=2)
    print("PUSH_OK project=%s test_run=%s ket_qua=%d/%d" % (a.project, run_id, ok, len(results)))
    print("Xem tại: https://test-management.browserstack.com/ -> project %s -> Test Runs -> %s" % (a.project, run_id))
    if ok < len(results):
        sys.exit(4)


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    sub.add_parser("projects")
    ps = sub.add_parser("push")
    ps.add_argument("report_dir")
    ps.add_argument("--project", required=True, help="Mã project, ví dụ PR-12")
    ps.add_argument("--folder", help="Tên folder chứa test case (mặc định = tên app)")
    ps.add_argument("--run-name")
    ps.add_argument("--attach", action="store_true", help="Đính kèm screenshot (mặc định KHÔNG)")
    ps.add_argument("--dry-run", action="store_true", help="Chỉ đọc, không tạo gì trên BrowserStack")
    ps.add_argument("--force", action="store_true", help="Cho phép push lại report đã push")
    a = p.parse_args()
    if a.cmd == "push" and not re.match(r"^PR-\d+$", a.project):
        die("LỖI: --project phải có dạng PR-<số> (xem bằng lệnh: projects)")
    api = Api(*load_creds())
    if a.cmd in ("check", "projects"):
        cmd_check(api)
    else:
        cmd_push(api, a)


if __name__ == "__main__":
    main()
