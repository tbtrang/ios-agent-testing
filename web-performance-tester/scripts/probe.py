#!/usr/bin/env python3
"""Đo hiệu năng mạng của một trang web (thụ động: chỉ tải trang chính như trình duyệt).

Dùng: python3 -I probe.py <url> <report_dir>

Gửi vài request tới trang chính để đo TTFB (nhiều mẫu), nén, giao thức HTTP, chuyển hướng.
Core Web Vitals, dung lượng trang, ảnh, cache tài nguyên tĩnh do Chrome đo (xem browser-metrics.md).
Kết quả: <report_dir>/probe.json và tóm tắt in ra màn hình. Không gửi form, không đăng nhập.
"""
import json
import os
import re
import subprocess
import sys
from statistics import median
from urllib.parse import urlsplit

TIMEOUT = 20
SAMPLES = 4
UA = "Mozilla/5.0 (compatible; web-performance-tester/1.0; passive check)"
REQUESTS = []

# Ngưỡng của Google (giây, trừ CLS). good <= g, cần cải thiện <= ni, kém > ni.
TH_TTFB = (0.8, 1.8)


def curl_timing(url, extra=None):
    fmt = ("%{http_code}|%{http_version}|%{num_redirects}|%{time_namelookup}|%{time_connect}|"
           "%{time_appconnect}|%{time_starttransfer}|%{time_total}|%{size_download}|%{url_effective}")
    cmd = ["curl", "-sS", "-o", os.devnull, "-L", "--max-time", str(TIMEOUT), "-A", UA, "-w", fmt]
    if extra:
        cmd += extra
    cmd += ["--", url]
    REQUESTS.append("GET %s%s" % (url, "  " + " ".join(extra) if extra else ""))
    try:
        out = subprocess.run(cmd, capture_output=True, timeout=TIMEOUT + 5)
    except (OSError, subprocess.TimeoutExpired) as e:
        return {"error": "%s: %s" % (type(e).__name__, e)}
    if out.returncode != 0:
        return {"error": out.stderr.decode("utf-8", "replace").strip() or ("curl exit %d" % out.returncode)}
    p = out.stdout.decode("utf-8", "replace").strip().split("|")
    if len(p) < 9:
        return {"error": "không đọc được kết quả curl: %r" % out.stdout[:200]}
    try:
        return {"code": int(p[0]), "http_version": p[1], "redirects": int(p[2]),
                "t_dns": float(p[3]), "t_connect": float(p[4]), "t_tls": float(p[5]),
                "ttfb": float(p[6]), "total": float(p[7]), "size": int(p[8]),
                "final": p[9] if len(p) > 9 else url}
    except ValueError:
        return {"error": "kết quả curl không hợp lệ: %r" % p}


def headers_for(url, accept_encoding="gzip, br, zstd"):
    cmd = ["curl", "-sS", "-D", "-", "-o", os.devnull, "-L", "--max-time", str(TIMEOUT),
           "-A", UA, "-H", "Accept-Encoding: " + accept_encoding, "--", url]
    REQUESTS.append("GET %s  [Accept-Encoding: %s]" % (url, accept_encoding))
    try:
        out = subprocess.run(cmd, capture_output=True, timeout=TIMEOUT + 5)
    except (OSError, subprocess.TimeoutExpired):
        return {}
    hdrs = {}
    for blk in re.split(r"\r?\n\r?\n", out.stdout.decode("iso-8859-1")):
        lines = blk.splitlines()
        if lines and lines[0].startswith("HTTP/"):
            hdrs = {}
            for ln in lines[1:]:
                if ":" in ln:
                    k, v = ln.split(":", 1)
                    hdrs[k.strip().lower()] = v.strip()
    return hdrs


def check(cid, name):
    return {"id": cid, "name": name, "status": "PASS", "severity": None, "findings": [], "evidence": {}}


SEV = ["Trivial", "Minor", "Major", "Critical"]


def add(c, sev, text):
    c["findings"].append("[%s] %s" % (sev, text))
    if c["severity"] is None or SEV.index(sev) > SEV.index(c["severity"]):
        c["severity"] = sev
    if sev != "Trivial":
        c["status"] = "FAIL"


def rate(value, good, ni):
    return "tốt" if value <= good else ("cần cải thiện" if value <= ni else "kém")


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    url, out = sys.argv[1], sys.argv[2]
    if not re.match(r"^https?://", url):
        url = "https://" + url
    u = urlsplit(url)
    if u.username or u.password:
        print("LỖI: không đưa tên đăng nhập/mật khẩu vào URL.")
        sys.exit(2)
    os.makedirs(out, exist_ok=True)

    samples = [curl_timing(url) for _ in range(SAMPLES)]
    ok = [s for s in samples if "error" not in s]
    if not ok:
        print("LỖI: không tải được %s: %s" % (url, samples[0].get("error")))
        print("Có thể cần VPN, hoặc trang chặn công cụ không phải trình duyệt. Phần đo bằng Chrome vẫn chạy được.")
        json.dump({"target": url, "error": samples[0].get("error"), "requests": REQUESTS,
                   "checks": []}, open(os.path.join(out, "probe.json"), "w", encoding="utf-8"),
                  ensure_ascii=False, indent=2)
        print("PROBE_BLOCKED")
        print("PROBE_JSON=%s" % os.path.join(out, "probe.json"))
        return
    last = ok[-1]
    final = last["final"]

    checks = []

    # TC-PERF01: TTFB
    c = check("TC-PERF01", "TTFB (thời gian máy chủ bắt đầu trả dữ liệu)")
    ttfbs = sorted(s["ttfb"] for s in ok)
    med = median(ttfbs)
    c["evidence"] = {"ttfb_mau_giay": [round(x, 3) for x in ttfbs], "trung_vi_giay": round(med, 3),
                     "dns_giay": round(last["t_dns"], 3), "ket_noi_giay": round(last["t_connect"], 3),
                     "tls_giay": round(last["t_tls"] - last["t_connect"], 3) if last["t_tls"] else 0}
    r = rate(med, *TH_TTFB)
    if r == "kém":
        add(c, "Major", "TTFB trung vị %.0f ms (kém, Google khuyến nghị < 800 ms)" % (med * 1000))
    elif r == "cần cải thiện":
        add(c, "Minor", "TTFB trung vị %.0f ms (cần cải thiện, tốt là < 800 ms)" % (med * 1000))
    else:
        c["findings"].append("TTFB trung vị %.0f ms (tốt)" % (med * 1000))
    if max(ttfbs) - min(ttfbs) > 0.5:
        c["findings"].append("Ghi chú: TTFB dao động nhiều giữa các lần (%0.0f–%0.0f ms), máy chủ không ổn định hoặc cache lúc có lúc không"
                             % (min(ttfbs) * 1000, max(ttfbs) * 1000))
    checks.append(c)

    # TC-PERF02: Nén tài liệu HTML
    c = check("TC-PERF02", "Nén nội dung (gzip/brotli)")
    h = headers_for(final)
    enc = h.get("content-encoding")
    ctype = h.get("content-type", "")
    c["evidence"] = {"content-encoding": enc, "content-type": ctype, "kich_thuoc_tai_ve_byte": last["size"]}
    if enc and enc.lower() in ("gzip", "br", "zstd", "deflate"):
        c["findings"].append("HTML được nén bằng %s" % enc)
    else:
        add(c, "Minor", "HTML không được nén (không có Content-Encoding). Bật gzip hoặc brotli giảm đáng kể dung lượng tải")
    c["findings"].append("Ghi chú: nén của CSS/JS/JSON kiểm tra thêm ở phần Chrome (TC-PERF06)")
    checks.append(c)

    # TC-PERF04: Giao thức HTTP
    c = check("TC-PERF04", "Giao thức HTTP (HTTP/2 hoặc HTTP/3)")
    hv = last["http_version"]
    c["evidence"]["http_version"] = hv
    if hv in ("2", "3"):
        c["findings"].append("Trang dùng HTTP/%s" % hv)
    elif hv.startswith("1"):
        add(c, "Minor", "Trang dùng HTTP/%s. HTTP/2 hoặc HTTP/3 tải song song nhiều tài nguyên nhanh hơn" % hv)
    checks.append(c)

    # TC-PERF05: Chuyển hướng
    c = check("TC-PERF05", "Chuyển hướng dư thừa")
    nredir = last["redirects"]
    c["evidence"]["so_lan_chuyen_huong"] = nredir
    c["evidence"]["url_cuoi"] = final
    if nredir >= 2:
        add(c, "Minor", "Có %d lần chuyển hướng trước khi tới trang cuối: mỗi lần thêm một vòng request" % nredir)
    elif nredir == 1:
        c["findings"].append("1 lần chuyển hướng (bình thường, ví dụ http->https hoặc thêm www)")
    else:
        c["findings"].append("Không có chuyển hướng")
    checks.append(c)

    result = {"target": url, "final_url": final, "http_status": last["code"],
              "requests": REQUESTS, "navigation": {"ttfb_median_s": round(med, 3), "total_s": round(last["total"], 3),
                                                   "size_bytes": last["size"], "http_version": hv},
              "checks": checks}
    json.dump(result, open(os.path.join(out, "probe.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)

    print("PROBE_DONE")
    print("FINAL_URL=%s" % final)
    for c in checks:
        print("%s | %s | %s%s" % (c["id"], c["name"], c["status"], " | " + c["severity"] if c["severity"] else ""))
        for f in c["findings"]:
            print("    - " + f)
    print("PROBE_JSON=%s" % os.path.join(out, "probe.json"))


if __name__ == "__main__":
    main()
