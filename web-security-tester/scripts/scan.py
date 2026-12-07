#!/usr/bin/env python3
"""Kiểm tra bảo mật THỤ ĐỘNG một trang web: chỉ gửi các request mà trình duyệt bình thường cũng gửi.

Dùng: python3 -I scan.py <url> <report_dir> [--headers-file <file>]
  --headers-file: header của trang lấy từ Chrome (mỗi dòng "tên: giá trị"), dùng khi trang chặn script
                  (ví dụ trả 403 do chống bot) để vẫn chấm được TC-SEC03-08.

Không gửi payload tấn công, không dò thư mục, không quét cổng, không đăng nhập.
Tổng cộng khoảng 10-15 request. Không in giá trị cookie (chỉ tên và thuộc tính).
Kết quả: <report_dir>/scan.json (máy đọc) và tóm tắt in ra màn hình.
"""
import http.client
import json
import os
import re
import shutil
import socket
import ssl
import subprocess
import sys
import time
import uuid
from datetime import datetime, timezone
from urllib.parse import urljoin, urlsplit

VERIFY = True  # đặt False khi chứng chỉ trang lỗi, để vẫn đọc được header
UA = "Mozilla/5.0 (compatible; web-security-tester/1.0; passive check)"
TIMEOUT = 15
MAX_BODY = 300_000
REQUESTS = []  # nhật ký request đã gửi (để ghi vào report, chứng minh chỉ kiểm tra thụ động)


def fetch(url, method="GET", headers=None, read_body=True, verify=None):
    """Một request, KHÔNG tự theo redirect. Trả về dict hoặc {'error': ...}."""
    verify = VERIFY if verify is None else verify
    u = urlsplit(url)
    path = (u.path or "/") + ("?" + u.query if u.query else "")
    h = {"User-Agent": UA, "Accept": "text/html,application/xhtml+xml,*/*;q=0.8", "Accept-Language": "en,vi;q=0.8"}
    h.update(headers or {})
    REQUESTS.append("%s %s%s%s" % (method, url, "  [Origin: %s]" % h["Origin"] if "Origin" in h else "",
                                   "" if verify else "  [bỏ qua kiểm tra chứng chỉ]"))
    try:
        if u.scheme == "https":
            conn = http.client.HTTPSConnection(u.hostname, u.port or 443, timeout=TIMEOUT,
                                               context=ssl.create_default_context() if verify
                                               else ssl._create_unverified_context())
        else:
            conn = http.client.HTTPConnection(u.hostname, u.port or 80, timeout=TIMEOUT)
        conn.request(method, path, headers=h)
        r = conn.getresponse()
        body = r.read(MAX_BODY) if read_body else b""
        res = {"url": url, "status": r.status, "headers": [(k.lower(), v) for k, v in r.getheaders()],
               "body": body.decode("utf-8", "replace")}
        conn.close()
        return res
    except ssl.SSLCertVerificationError as e:
        return {"url": url, "error": "%s: %s" % (type(e).__name__, e)}
    except ssl.SSLError as e:
        # Python có sẵn trên macOS (LibreSSL 2.8) không hỗ trợ TLS 1.3: thử lại bằng curl của hệ thống
        if u.scheme == "https" and shutil.which("curl"):
            REQUESTS[-1] += "  [Python không bắt tay TLS được, gửi lại bằng curl]"
            return curl_fetch(url, method, h, verify, read_body)
        return {"url": url, "error": "%s: %s" % (type(e).__name__, e)}
    except Exception as e:  # noqa: BLE001 - ghi lại mọi lỗi mạng/TLS
        return {"url": url, "error": "%s: %s" % (type(e).__name__, e)}


def curl_fetch(url, method, h, verify, read_body=True):
    cmd = ["curl", "-sS", "-i", "--max-time", str(TIMEOUT), "-X", method]
    for k, v in h.items():
        cmd += ["-H", "%s: %s" % (k, v)]
    if not verify:
        cmd.append("-k")
    cmd += ["--", url]
    try:
        out = subprocess.run(cmd, capture_output=True, timeout=TIMEOUT + 5)
    except (OSError, subprocess.TimeoutExpired) as e:
        return {"url": url, "error": "curl: %s" % e}
    if out.returncode != 0:
        return {"url": url, "error": "curl: %s" % out.stderr.decode("utf-8", "replace").strip()}
    raw = out.stdout
    sep = raw.find(b"\r\n\r\n")
    head, body = (raw[:sep], raw[sep + 4:]) if sep >= 0 else (raw, b"")
    lines = head.decode("iso-8859-1").split("\r\n")
    m = re.match(r"HTTP/[\d.]+\s+(\d{3})", lines[0])
    if not m:
        return {"url": url, "error": "curl: không đọc được phản hồi"}
    headers = [(k.strip().lower(), v.strip()) for k, v in (ln.split(":", 1) for ln in lines[1:] if ":" in ln)]
    return {"url": url, "status": int(m.group(1)), "headers": headers, "via_curl": True,
            "body": body[:MAX_BODY].decode("utf-8", "replace") if read_body else ""}


def openssl_cert(host, port):
    """Dự phòng khi Python không bắt tay được (server chỉ nhận TLS 1.3): dùng openssl của hệ thống."""
    if not shutil.which("openssl"):
        return None
    REQUESTS.append("TLS handshake %s:%s (openssl s_client, TLS 1.3)" % (host, port))
    try:
        sc = subprocess.run(["openssl", "s_client", "-connect", "%s:%s" % (host, port), "-servername", host,
                             "-tls1_3", "-showcerts"], input=b"", capture_output=True, timeout=TIMEOUT + 5)
        text = sc.stdout.decode("utf-8", "replace")
        pem = re.search(r"-----BEGIN CERTIFICATE-----.+?-----END CERTIFICATE-----", text, re.S)
        if not pem:
            return None
        x = subprocess.run(["openssl", "x509", "-noout", "-enddate", "-issuer"], input=pem.group(0).encode(),
                           capture_output=True, timeout=10).stdout.decode()
    except (OSError, subprocess.TimeoutExpired):
        return None
    end = re.search(r"notAfter=(.+)", x)
    org = re.search(r"O\s*=\s*([^,/\n]+)", x) or re.search(r"CN\s*=\s*([^,/\n]+)", x)
    verify = re.search(r"Verify return code:\s*(\d+)\s*\(([^)]*)\)", text)
    proto = re.search(r"Protocol\s*:\s*(\S+)", text)
    return {"notAfter": end.group(1).strip() if end else None, "issuer": org.group(1).strip() if org else None,
            "verify_code": int(verify.group(1)) if verify else None, "verify_msg": verify.group(2) if verify else "",
            "protocol": proto.group(1) if proto else None}


def hget(res, name):
    vals = [v for k, v in res.get("headers", []) if k == name]
    return vals[-1] if vals else None


def hall(res, name):
    return [v for k, v in res.get("headers", []) if k == name]


def follow(url, max_hops=8, verify=None):
    chain = []
    cur = url
    for _ in range(max_hops):
        r = fetch(cur, verify=verify)
        chain.append(r)
        if "error" in r or r["status"] not in (301, 302, 303, 307, 308):
            break
        loc = hget(r, "location")
        if not loc:
            break
        cur = urljoin(cur, loc)
    return chain


def check(cid, name, status="PASS", severity=None, findings=None, evidence=None):
    return {"id": cid, "name": name, "status": status, "severity": severity,
            "findings": findings or [], "evidence": evidence or {}}


SEV_ORDER = ["Trivial", "Minor", "Major", "Critical"]


def worst(a, b):
    if a is None:
        return b
    if b is None:
        return a
    return a if SEV_ORDER.index(a) >= SEV_ORDER.index(b) else b


def add(c, sev, text):
    """Ghi một phát hiện. Từ Minor trở lên thì check FAIL; Trivial chỉ là ghi chú."""
    c["findings"].append("[%s] %s" % (sev, text))
    c["severity"] = worst(c["severity"], sev)
    if sev != "Trivial":
        c["status"] = "FAIL"


# ---------------------------------------------------------------- các nhóm kiểm tra
def check_https(host, port_suffix, final):
    c = check("TC-SEC01", "HTTPS và chuyển hướng HTTP -> HTTPS")
    chain = follow("http://%s%s/" % (host, port_suffix))
    hops = [("%s -> %s" % (r.get("status", "lỗi"), hget(r, "location") or "")) if "error" not in r
            else r["error"] for r in chain]
    c["evidence"]["http_chain"] = hops
    first = chain[0]
    if not final or not final.startswith("https://"):
        add(c, "Critical", "Trang chính không chạy trên HTTPS (URL cuối: %s)" % final)
    if "error" in first:
        c["evidence"]["note"] = "Cổng 80 (HTTP) không phản hồi: không phục vụ nội dung qua HTTP (chấp nhận được)."
    else:
        last = chain[-1]
        last_url = last.get("url", "")
        if first["status"] in (301, 302, 303, 307, 308):
            if not urljoin(first["url"], hget(first, "location") or "").startswith("https://") and \
                    not last_url.startswith("https://"):
                add(c, "Major", "HTTP chuyển hướng nhưng không sang HTTPS")
            elif first["status"] in (302, 303, 307):
                add(c, "Trivial", "Chuyển hướng HTTP -> HTTPS dùng mã tạm thời %s (nên dùng 301/308)" % first["status"])
        elif first["status"] < 400:
            add(c, "Major", "http://%s/ trả về nội dung (HTTP %s) mà không chuyển sang HTTPS" % (host, first["status"]))
    return c


def tls_probe(host, port, version):
    """True = server chấp nhận, False = từ chối, None = máy này không thử được (thư viện SSL không hỗ trợ)."""
    try:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        ctx.minimum_version = version
        ctx.maximum_version = version
        try:
            ctx.set_ciphers("ALL:@SECLEVEL=0")
        except ssl.SSLError:
            pass
    except (ValueError, ssl.SSLError, AttributeError):
        return None
    REQUESTS.append("TLS handshake %s:%s (%s)" % (host, port, version.name))
    try:
        with socket.create_connection((host, port), timeout=TIMEOUT) as s:
            with ctx.wrap_socket(s, server_hostname=host):
                return True
    except ssl.SSLError as e:
        msg = str(e).upper()
        # Lỗi phía máy chạy test (thư viện SSL không cho dùng giao thức/cipher cũ), không phải server từ chối
        # (UNSUPPORTED_PROTOCOL / WRONG_SSL_VERSION / ALERT_PROTOCOL_VERSION = server từ chối -> False)
        client_side = ("NO_PROTOCOLS_AVAILABLE" in msg or "NO_CIPHERS_AVAILABLE" in msg
                       or "NO CIPHERS AVAILABLE" in msg)
        if client_side:
            return None
        return False
    except (OSError, socket.timeout):
        return False


def check_tls(host, port):
    c = check("TC-SEC02", "Chứng chỉ TLS và phiên bản giao thức")
    REQUESTS.append("TLS handshake %s:%s (mặc định, kiểm tra chứng chỉ)" % (host, port))
    try:
        ctx = ssl.create_default_context()
        with socket.create_connection((host, port), timeout=TIMEOUT) as s:
            with ctx.wrap_socket(s, server_hostname=host) as ss:
                cert = ss.getpeercert()
                c["evidence"]["negotiated"] = "%s, %s" % (ss.version(), ss.cipher()[0])
        exp = datetime.strptime(cert["notAfter"], "%b %d %H:%M:%S %Y %Z").replace(tzinfo=timezone.utc)
        days = (exp - datetime.now(timezone.utc)).days
        issuer = dict(x[0] for x in cert.get("issuer", []))
        c["evidence"]["cert"] = {"het_han": exp.strftime("%Y-%m-%d"), "con_lai_ngay": days,
                                 "to_chuc_cap": issuer.get("organizationName") or issuer.get("commonName")}
        if days < 0:
            add(c, "Critical", "Chứng chỉ đã hết hạn")
        elif days < 14:
            add(c, "Major", "Chứng chỉ hết hạn sau %d ngày" % days)
        elif days < 30:
            add(c, "Minor", "Chứng chỉ hết hạn sau %d ngày" % days)
    except ssl.SSLCertVerificationError as e:
        add(c, "Critical", "Chứng chỉ không hợp lệ: %s" % e.verify_message)
    except Exception as e:  # noqa: BLE001
        info = openssl_cert(host, port) if not ssl.HAS_TLSv1_3 else None
        if not info or not info["notAfter"]:
            c["status"] = "BLOCKED"
            c["findings"].append("Không bắt tay TLS được: %s" % e)
            return c
        c["evidence"]["negotiated"] = "%s (đọc bằng openssl vì Python của máy test không hỗ trợ TLS 1.3)" % info["protocol"]
        exp = datetime.strptime(re.sub(r"\s+", " ", info["notAfter"]), "%b %d %H:%M:%S %Y %Z").replace(tzinfo=timezone.utc)
        days = (exp - datetime.now(timezone.utc)).days
        c["evidence"]["cert"] = {"het_han": exp.strftime("%Y-%m-%d"), "con_lai_ngay": days, "to_chuc_cap": info["issuer"]}
        if info["verify_code"] not in (0, None):
            add(c, "Critical", "Chứng chỉ không hợp lệ: %s" % info["verify_msg"])
        if days < 0:
            add(c, "Critical", "Chứng chỉ đã hết hạn")
        elif days < 14:
            add(c, "Major", "Chứng chỉ hết hạn sau %d ngày" % days)
        elif days < 30:
            add(c, "Minor", "Chứng chỉ hết hạn sau %d ngày" % days)

    probes = {}
    for name, ver in (("TLS 1.0", "TLSv1"), ("TLS 1.1", "TLSv1_1"), ("TLS 1.2", "TLSv1_2"), ("TLS 1.3", "TLSv1_3")):
        v = getattr(ssl.TLSVersion, ver, None)
        if name == "TLS 1.3" and not ssl.HAS_TLSv1_3:
            probes[name] = True if "TLSv1.3" in c["evidence"].get("negotiated", "") else None
            continue
        probes[name] = tls_probe(host, port, v) if v is not None else None
    c["evidence"]["giao_thuc"] = {k: {True: "chấp nhận", False: "từ chối", None: "máy này không thử được"}[v]
                                  for k, v in probes.items()}
    for old in ("TLS 1.0", "TLS 1.1"):
        if probes[old]:
            add(c, "Major", "Server còn chấp nhận %s (đã lỗi thời, nên tắt)" % old)
    if probes["TLS 1.2"] is False and probes["TLS 1.3"] is False:
        add(c, "Major", "Server không chấp nhận TLS 1.2 và TLS 1.3")
    if None in (probes["TLS 1.0"], probes["TLS 1.1"]):
        c["findings"].append("Ghi chú: thư viện SSL của máy chạy test không thử được TLS 1.0/1.1; "
                             "dùng https://www.ssllabs.com/ssltest/ để kiểm tra chắc chắn.")
    return c


def parse_directives(value):
    d = {}
    for part in (value or "").split(";"):
        part = part.strip()
        if part:
            bits = part.split(None, 1)
            d[bits[0].lower()] = bits[1] if len(bits) > 1 else ""
    return d


def check_hsts(res):
    c = check("TC-SEC03", "HSTS (Strict-Transport-Security)")
    v = hget(res, "strict-transport-security")
    c["evidence"]["header"] = v
    if not v:
        add(c, "Minor", "Thiếu header Strict-Transport-Security")
        return c
    m = re.search(r"max-age\s*=\s*\"?(\d+)", v, re.I)
    age = int(m.group(1)) if m else 0
    if age < 15552000:
        add(c, "Minor", "max-age=%d giây, thấp hơn khuyến nghị 15552000 (180 ngày)" % age)
    if "includesubdomains" not in v.lower():
        add(c, "Trivial", "Không có includeSubDomains")
    return c


def check_csp(res):
    c = check("TC-SEC04", "Content-Security-Policy")
    v = hget(res, "content-security-policy")
    ro = hget(res, "content-security-policy-report-only")
    c["evidence"]["header"] = v
    if ro:
        c["evidence"]["report_only"] = ro
    if not v:
        if ro:
            add(c, "Minor", "Chỉ có CSP ở chế độ Report-Only (không chặn gì)")
        else:
            add(c, "Minor", "Thiếu header Content-Security-Policy (giảm khả năng chống XSS)")
        return c
    d = parse_directives(v)
    script = d.get("script-src", d.get("default-src"))
    if script is None:
        add(c, "Minor", "CSP không giới hạn script-src / default-src")
    else:
        if "'unsafe-inline'" in script and "'nonce-" not in script and "'strict-dynamic'" not in script \
                and "sha256-" not in script:
            add(c, "Minor", "script-src cho phép 'unsafe-inline'")
        if "'unsafe-eval'" in script:
            add(c, "Trivial", "script-src cho phép 'unsafe-eval'")
        if re.search(r"(^|\s)(\*|https?:|data:)(\s|$)", script):
            add(c, "Minor", "script-src quá rộng (*, https: hoặc data:)")
    if "object-src" not in d and "'none'" not in d.get("default-src", ""):
        add(c, "Trivial", "Không đặt object-src 'none'")
    return c


def check_clickjacking(res):
    c = check("TC-SEC05", "Chống clickjacking (X-Frame-Options / frame-ancestors)")
    xfo = hget(res, "x-frame-options")
    fa = parse_directives(hget(res, "content-security-policy")).get("frame-ancestors")
    c["evidence"] = {"x-frame-options": xfo, "frame-ancestors": fa}
    if not xfo and fa is None:
        add(c, "Minor", "Không có X-Frame-Options hay CSP frame-ancestors: trang có thể bị nhúng vào iframe của site khác")
    elif xfo and xfo.strip().upper() not in ("DENY", "SAMEORIGIN") and fa is None:
        add(c, "Minor", "X-Frame-Options có giá trị không hợp lệ: %s" % xfo)
    return c


def check_misc_headers(res):
    c = check("TC-SEC06", "Header bảo mật khác (nosniff, Referrer-Policy, Permissions-Policy)")
    xcto = hget(res, "x-content-type-options")
    rp = hget(res, "referrer-policy")
    pp = hget(res, "permissions-policy")
    c["evidence"] = {"x-content-type-options": xcto, "referrer-policy": rp, "permissions-policy": pp}
    if (xcto or "").strip().lower() != "nosniff":
        add(c, "Minor", "Thiếu X-Content-Type-Options: nosniff")
    if not rp:
        add(c, "Trivial", "Thiếu Referrer-Policy (trình duyệt mặc định strict-origin-when-cross-origin)")
    elif rp.strip().lower() in ("unsafe-url", "no-referrer-when-downgrade"):
        add(c, "Minor", "Referrer-Policy '%s' có thể làm lộ đường dẫn đầy đủ cho site khác" % rp)
    if not pp:
        add(c, "Trivial", "Thiếu Permissions-Policy")
    return c


SESSION_RE = re.compile(r"sess|sid|auth|token|jwt|login|remember|csrf|xsrf", re.I)


def check_cookies(responses, https):
    c = check("TC-SEC07", "Thuộc tính cookie (Secure, HttpOnly, SameSite)")
    seen = {}
    for r in responses:
        for sc in hall(r, "set-cookie"):
            name = sc.split("=", 1)[0].strip()
            attrs = [a.strip().lower() for a in sc.split(";")[1:]]
            flags = {"secure": "secure" in attrs, "httponly": "httponly" in attrs,
                     "samesite": next((a.split("=", 1)[1] for a in attrs if a.startswith("samesite=")), None)}
            seen[name] = flags
    c["evidence"]["cookies"] = {n: f for n, f in seen.items()}  # chỉ tên + cờ, không có giá trị
    if not seen:
        c["evidence"]["note"] = "Server không đặt cookie nào qua header khi tải trang (cookie do JavaScript đặt được kiểm tra ở phần trình duyệt)."
    for n, f in seen.items():
        sensitive = bool(SESSION_RE.search(n))
        if https and not f["secure"]:
            add(c, "Major" if sensitive else "Minor", "Cookie '%s' thiếu cờ Secure" % n)
        if sensitive and not f["httponly"] and not re.search(r"csrf|xsrf", n, re.I):
            add(c, "Major", "Cookie '%s' (có vẻ là phiên đăng nhập) thiếu HttpOnly" % n)
        if f["samesite"] is None:
            add(c, "Trivial", "Cookie '%s' không khai báo SameSite" % n)
        elif f["samesite"] == "none" and not f["secure"]:
            add(c, "Minor", "Cookie '%s' SameSite=None nhưng không Secure" % n)
    return c


VERSION_HEADERS = ("server", "x-powered-by", "x-aspnet-version", "x-aspnetmvc-version", "x-generator", "via")
LEAK_PATTERNS = [
    (r"Traceback \(most recent call last\)", "Python traceback"),
    (r"\bat [\w.$]+\([\w]+\.java:\d+\)", "Java stack trace"),
    (r"Whitelabel Error Page", "Spring Boot error page"),
    (r"Werkzeug Debugger|DEBUG = True|You're seeing this error because you have <code>DEBUG = True", "Debug mode"),
    (r"Fatal error:.*? in /[\w/.-]+\.php on line \d+", "PHP error lộ đường dẫn"),
    (r"System\.\w+Exception|Server Error in '/' Application", ".NET exception"),
    (r"SQLSTATE\[|ORA-\d{5}|You have an error in your SQL syntax", "Lỗi cơ sở dữ liệu"),
]


def check_disclosure(res, base):
    c = check("TC-SEC08", "Lộ thông tin phiên bản / lỗi chi tiết")
    hv = {h: hget(res, h) for h in VERSION_HEADERS if hget(res, h)}
    c["evidence"]["headers"] = hv
    for h, v in hv.items():
        if h == "via":
            continue
        if re.search(r"\d+\.\d+", v):
            add(c, "Minor", "Header %s lộ phiên bản: %s" % (h, v))
        elif h != "server":
            add(c, "Trivial", "Header %s lộ công nghệ dùng: %s (nên tắt)" % (h, v))
    probe = urljoin(base, "/%s-khong-ton-tai" % uuid.uuid4().hex[:12])
    r = fetch(probe)
    if "error" in r:
        c["evidence"]["trang_404"] = r["error"]
    else:
        c["evidence"]["trang_404"] = "HTTP %s" % r["status"]
        for pat, label in LEAK_PATTERNS:
            if re.search(pat, r["body"], re.I | re.S):
                add(c, "Major", "Trang lỗi (%s) hiện %s" % (probe, label))
        if r["status"] == 200:
            add(c, "Trivial", "Đường dẫn không tồn tại trả về HTTP 200 (soft 404)")
    return c


def check_cors(final):
    c = check("TC-SEC09", "CORS")
    origin = "https://cors-check.invalid"
    r = fetch(final, headers={"Origin": origin})
    if "error" in r:
        c["status"] = "BLOCKED"
        c["findings"].append(r["error"])
        return c
    acao = hget(r, "access-control-allow-origin")
    acac = (hget(r, "access-control-allow-credentials") or "").lower() == "true"
    c["evidence"] = {"access-control-allow-origin": acao, "access-control-allow-credentials": acac}
    if acao == origin and acac:
        add(c, "Major", "Server phản chiếu Origin bất kỳ kèm Allow-Credentials: true (site lạ có thể đọc dữ liệu đăng nhập)")
    elif acao == origin:
        add(c, "Minor", "Server phản chiếu Origin bất kỳ trong Access-Control-Allow-Origin")
    elif acao == "*" and acac:
        add(c, "Minor", "Access-Control-Allow-Origin: * cùng Allow-Credentials: true (cấu hình sai)")
    elif acao == "null":
        add(c, "Minor", "Access-Control-Allow-Origin: null")
    return c


def check_security_txt(base):
    c = check("TC-SEC10", "security.txt (kênh báo lỗi bảo mật)")
    r = fetch(urljoin(base, "/.well-known/security.txt"))
    ok = "error" not in r and r["status"] == 200 and re.search(r"^\s*Contact:", r["body"], re.I | re.M)
    c["evidence"]["status"] = r.get("status", r.get("error"))
    if "error" in r:
        c["status"] = "BLOCKED"
        c["findings"].append("Không tải được security.txt: %s" % r["error"])
        return c
    if not ok:
        add(c, "Trivial", "Không có /.well-known/security.txt hợp lệ (RFC 9116)")
    else:
        m = re.search(r"^\s*Expires:\s*(\S+)", r["body"], re.I | re.M)
        if m:
            try:
                exp = datetime.fromisoformat(m.group(1).replace("Z", "+00:00"))
                if exp < datetime.now(timezone.utc):
                    add(c, "Trivial", "security.txt đã hết hạn (Expires: %s)" % m.group(1))
            except ValueError:
                pass
    return c


def main():
    args = sys.argv[1:]
    headers_file = None
    if "--headers-file" in args:
        i = args.index("--headers-file")
        headers_file = args[i + 1] if i + 1 < len(args) else None
        del args[i:i + 2]
    if len(args) != 2 or ("--headers-file" in sys.argv and not headers_file):
        print(__doc__)
        sys.exit(2)
    url, out = args
    if not re.match(r"^https?://", url):
        url = "https://" + url
    u = urlsplit(url)
    if u.username or u.password:
        print("LỖI: không đưa tên đăng nhập/mật khẩu vào URL.")
        sys.exit(2)
    host = u.hostname
    os.makedirs(out, exist_ok=True)
    started = time.time()

    chain = follow(url)
    main_res = chain[-1]
    cert_error = None
    if "SSLCertVerificationError" in main_res.get("error", "") \
            or "CERTIFICATE_VERIFY_FAILED" in main_res.get("error", ""):
        # Chứng chỉ lỗi đã được ghi ở TC-SEC02; vẫn đọc header để kiểm tra các mục còn lại
        global VERIFY
        cert_error = main_res["error"]
        VERIFY = False
        chain = follow(url)
        main_res = chain[-1]
    blocked_note = None
    if headers_file:
        hdrs = []
        for line in open(headers_file, encoding="utf-8"):
            if ":" in line and not line.startswith(":"):
                k, v = line.split(":", 1)
                hdrs.append((k.strip().lower(), v.strip()))
        final_guess = main_res.get("url", url) if "error" not in main_res else url
        main_res = {"url": final_guess, "status": 200, "headers": hdrs, "body": "", "from_browser": True}
        chain = [main_res]
        blocked_note = "Ghi chú: header lấy từ Chrome (--headers-file) vì trang chặn script"
    elif "error" not in main_res and main_res["status"] in (403, 429, 503) and (
            hget(main_res, "cf-ray") or hget(main_res, "cf-mitigated") or hget(main_res, "x-amzn-waf-action")
            or re.search(r"Just a moment|Attention Required|captcha|Access denied|Request blocked",
                         main_res["body"], re.I)):
        blocked_note = ("Ghi chú: trang chặn script (HTTP %s, có vẻ do chống bot). Header trang chặn có thể khác "
                        "trang thật: lấy header bằng Chrome rồi chạy lại với --headers-file" % main_res["status"])
        print("CẢNH BÁO: " + blocked_note[9:])
    if "error" in main_res:
        print("LỖI: không tải được %s: %s" % (url, main_res["error"]))
        print("Có thể cần VPN, hoặc trang chặn công cụ không phải trình duyệt. Phần kiểm tra bằng Chrome vẫn chạy được.")
        final = url
    else:
        final = main_res["url"]
    fu = urlsplit(final)
    https = fu.scheme == "https"
    port_suffix = ":%d" % u.port if u.port and u.port not in (80, 443) else ""

    checks = [check_https(host, port_suffix if u.scheme == "http" else "", final)]
    if https:
        checks.append(check_tls(fu.hostname, fu.port or 443))
    else:
        checks.append(check("TC-SEC02", "Chứng chỉ TLS và phiên bản giao thức", "BLOCKED", None,
                            ["Không áp dụng: trang không dùng HTTPS (đã tính lỗi ở TC-SEC01)"]))
    if "error" in main_res:
        for cid, name in (("TC-SEC03", "HSTS (Strict-Transport-Security)"), ("TC-SEC04", "Content-Security-Policy"),
                          ("TC-SEC05", "Chống clickjacking (X-Frame-Options / frame-ancestors)"),
                          ("TC-SEC06", "Header bảo mật khác (nosniff, Referrer-Policy, Permissions-Policy)"),
                          ("TC-SEC07", "Thuộc tính cookie (Secure, HttpOnly, SameSite)"),
                          ("TC-SEC08", "Lộ thông tin phiên bản / lỗi chi tiết"), ("TC-SEC09", "CORS")):
            checks.append(check(cid, name, "BLOCKED", None, ["Không tải được trang bằng script: " + main_res["error"]]))
    else:
        checks += [check_hsts(main_res) if https else check("TC-SEC03", "HSTS (Strict-Transport-Security)", "BLOCKED",
                                                             None, ["Không áp dụng: trang không dùng HTTPS (đã tính lỗi ở TC-SEC01)"]),
                   check_csp(main_res), check_clickjacking(main_res), check_misc_headers(main_res),
                   check_cookies(chain, https), check_disclosure(main_res, final), check_cors(final)]
    checks.append(check_security_txt(final))

    if blocked_note:
        for c in checks[2:9]:
            c["findings"].append(blocked_note)
    if cert_error:
        for c in checks[2:]:
            c["findings"].append("Ghi chú: header đọc khi bỏ qua kiểm tra chứng chỉ (chứng chỉ lỗi, xem TC-SEC02)")
    result = {"target": url, "final_url": final, "http_status": main_res.get("status"), "cert_error": cert_error,
              "blocked_note": blocked_note, "headers_from_browser": bool(headers_file),
              "scanned_at": datetime.now().astimezone().strftime("%Y-%m-%d %H:%M:%S %z"),
              "duration_s": round(time.time() - started, 1), "requests": REQUESTS,
              "response_headers": [(k, v) for k, v in main_res.get("headers", []) if k != "set-cookie"],
              "checks": checks}
    with open(os.path.join(out, "scan.json"), "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=2)

    print("SCAN_DONE")
    print("FINAL_URL=%s" % final)
    print("REQUESTS=%d" % len(REQUESTS))
    for c in checks:
        print("%s | %s | %s%s" % (c["id"], c["name"], c["status"], " | " + c["severity"] if c["severity"] else ""))
        for f in c["findings"]:
            print("    - " + f)
    print("SCAN_JSON=%s" % os.path.join(out, "scan.json"))


if __name__ == "__main__":
    main()
