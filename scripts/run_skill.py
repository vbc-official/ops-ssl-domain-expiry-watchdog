#!/usr/bin/env python3
"""Python runner and input validator for ops-ssl-domain-expiry-watchdog."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "444",
  "slug": "ops-ssl-domain-expiry-watchdog",
  "title": "Thiết lập giám sát tự động ngày hết hạn chứng chỉ SSL và tên miền",
  "description": "Xây dựng cơ chế theo dõi tự động thời hạn chứng chỉ SSL/TLS của mọi tên miền/API và ngày hết hạn đăng ký tên miền (WHOIS/RDAP), gửi cảnh báo sớm trước 30, 14, 7 và 3 ngày về Zalo/Telegram/Email để không bao giờ sập web vì quên gia hạn.",
  "category": "Hạ tầng Cloud, VPS, DevOps & SecOps",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh sách Tên miền & Endpoint HTTPS",
      "detail": "Tất cả domain/subdomain đang phục vụ khách hàng (web, API, webhook, mail, CDN)."
    },
    {
      "field": "Ngưỡng cảnh báo đa cấp",
      "detail": "Mốc cảnh báo SSL (ví dụ 20 ngày, 7 ngày, 3 ngày) và mốc cảnh báo tên miền (60 ngày, 30 ngày, 7 ngày)."
    },
    {
      "field": "Kênh nhận cảnh báo",
      "detail": "Telegram, Zalo, Slack hoặc Email của bộ phận IT và Kế toán (đối với gia hạn tên miền)."
    },
    {
      "field": "Thông tin nhà đăng ký tên miền",
      "detail": "Nơi quản lý từng tên miền để kịp thời xử lý thanh toán khi có cảnh báo."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm kê toàn bộ tên miền và chứng chỉ SSL đang vận hành",
      "actions": [
        "Lập danh sách tập trung (CSV/YAML) toàn bộ tên miền công ty đang sở hữu và các subdomain đang mở HTTPS.",
        "Ghi rõ cơ chế cấp SSL từng nơi (Certbot, Caddy, Cloudflare Universal/Origin SSL, Load Balancer) và nhà đăng ký tên miền."
      ]
    },
    {
      "stepTitle": "Thiết lập giám sát hạn chứng chỉ SSL tự động",
      "actions": [
        "Bật tùy chọn Certificate Expiry Notification trên Uptime Kuma (hoặc dùng Prometheus Blackbox Exporter với metric probe_ssl_earliest_cert_expiry).",
        "Đặt ngưỡng cảnh báo sớm ở mức 20 ngày (vì Let's Encrypt tự gia hạn ở mốc 30 ngày; nếu còn dưới 20 ngày chứng tỏ cron/timer gia hạn đã bị lỗi)."
      ]
    },
    {
      "stepTitle": "Thiết lập Watchdog kiểm tra hạn tên miền (RDAP/WHOIS)",
      "actions": [
        "Triển khai script kiểm tra định kỳ hàng tuần (hoặc exporter) truy vấn RDAP/WHOIS cho từng tên miền gốc để lấy ngày Registry Expiry Date.",
        "Gửi cảnh báo tự động trước 60, 30, 14 và 7 ngày tới cả nhóm Kỹ thuật và bộ phận Hành chính/Kế toán phụ trách thanh toán."
      ]
    },
    {
      "stepTitle": "Kiểm tra quy trình tự động gia hạn SSL tại nguồn",
      "actions": [
        "Xác nhận systemd timer certbot.timer đang active và chạy thử certbot renew --dry-run thành công.",
        "Đảm bảo các quy tắc Cloudflare WAF hoặc Redirect không chặn đường dẫn /.well-known/acme-challenge/ nếu dùng HTTP-01 challenge."
      ]
    },
    {
      "stepTitle": "Kiểm thử cảnh báo và quy trình xử lý khi có báo động",
      "actions": [
        "Kiểm thử script Watchdog bằng cách đặt ngưỡng thử nghiệm cao hơn hạn thực tế để xác nhận tin nhắn cảnh báo gửi về đúng kênh.",
        "Gắn kèm hướng dẫn xử lý nhanh (Runbook) ngay trong thông báo cảnh báo để người trực biết cần kiểm tra gì."
      ]
    }
  ],
  "rules": [
    "Quy tắc Mốc 20 ngày cho Let's Encrypt: Chứng chỉ Let's Encrypt có hạn 90 ngày và tự gia hạn khi còn 30 ngày. Nếu hệ thống giám sát thấy còn < 20 ngày, chắc chắn cơ chế tự gia hạn đang hỏng.",
    "Luôn kiểm tra chứng chỉ thực tế qua kết nối TLS tới cổng 443 (kể cả chuỗi chứng chỉ trung gian - Intermediate CA), không chỉ xem file trên đĩa.",
    "Theo dõi tên miền phải gửi tới cả người giữ thẻ/kế toán, không chỉ gửi cho lập trình viên."
  ],
  "pitfalls": [
    "Chỉ dựa vào email thông báo hết hạn của nhà đăng ký tên miền hoặc Let's Encrypt nhưng email đó đăng ký bằng hộp thư nhân viên cũ đã nghỉ việc.",
    "Certbot gia hạn thành công file mới trên đĩa nhưng quên hook reload Nginx/HAProxy khiến web vẫn phục vụ chứng chỉ cũ đã hết hạn.",
    "Quên theo dõi chứng chỉ của các subdomain ít dùng như webhook, mail, staging hoặc API đối tác."
  ],
  "checklist": [
    "Danh mục kiểm kê 100% tên miền và endpoint HTTPS của doanh nghiệp.",
    "Hệ thống giám sát hạn SSL (Uptime Kuma / Blackbox Exporter) đặt ngưỡng cảnh báo < 20 ngày.",
    "Watchdog kiểm tra hạn tên miền (RDAP/WHOIS) chạy định kỳ hàng tuần và cảnh báo đa mốc.",
    "Đã xác minh certbot.timer / Caddy auto-renew và hook reload dịch vụ web hoạt động."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
