"""Chạy các kiểm tra tĩnh của CineBooking Pro bằng Python 3."""
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
CHECKS = (
    'verify_v31_1_lint_purity.py',
    'verify_v31_2_rc_determinism.py',
    'verify_v31_ticket_wallet.py',
    'verify_v37_payment_gateway.py',
    'verify_v38_refund_automation.py',
    'verify_v39_seat_map_ux.py',
    'verify_v40_loyalty_membership.py',
    'verify_v42_1_analytics_export.py',
    'verify_v42_financial_ledger.py',
    'verify_v43_staff_operations.py',
    'verify_v48_concession_inventory_2.py',
    'verify_v49_smart_showtime_planning_2.py',
    'verify_v52_pwa_mobile_3.py',
    'verify_v56_customer_value_rfm.py',
    'verify_v66_booking_consistency_seat_locking.py',
    'verify_v67_payment_resilience_reconciliation.py',
    'verify_v68_security_identity_5.py',
    'verify_v76_recommendation_5.py',
    'verify_v77_crm_automation_5.py',
    'verify_v78_ux_accessibility_pwa_5.py',
)

def main():
    print("CineBooking Pro V78 | Static checks | No Docker or database access")
    passed, total, failed = 0, 0, []
    for name in CHECKS:
        try:
            result = subprocess.run(
                [sys.executable, "-I", "-B", "-X", "utf8", str(ROOT / "tools" / name)],
                cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
                errors="replace", timeout=40,
            )
        except (OSError, subprocess.TimeoutExpired) as exc:
            print("ERROR", name, str(exc))
            failed.append(name)
            continue
        counts = re.findall(r"(\d+)/(\d+) checks passed", result.stdout, re.I)
        good, count = map(int, counts[-1]) if counts else (0, 0)
        passed += good
        total += count
        ok = result.returncode == 0 and count > 0 and good == count
        print("OK" if ok else "FAIL", name, f"({good}/{count})")
        if not ok:
            failed.append(name)
            print((result.stdout + result.stderr)[-1600:])
    print(f"Groups: {len(CHECKS)-len(failed)}/{len(CHECKS)} | Checks: {passed}/{total}")
    return 1 if failed else 0

if __name__ == "__main__":
    sys.exit(main())
