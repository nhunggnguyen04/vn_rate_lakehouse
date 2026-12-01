"""Các tool của chatbot: get_best_rates, get_fx_and_gold, calc_interest, run_sql.

Tác giả: Nguyễn Hồng Nhung
Tuần thực hiện: 6 (xem docs/PROJECT_PLAN.md).
"""

def calc_interest(principal: float, rate_pct: float, months: int) -> dict:
    """Tiền lãi đơn, lĩnh cuối kỳ: principal × rate_pct/100 × months/12.

    LLM không tự tính toán; luôn gọi hàm này.
    """
    if principal <= 0 or months <= 0 or rate_pct < 0:
        raise ValueError("principal, months phải > 0 và rate_pct >= 0")
    interest = round(principal * rate_pct / 100 * months / 12)
    return {"principal": principal, "rate_pct": rate_pct, "months": months,
            "interest": interest, "total": principal + interest}


# TODO tuần 6: get_best_rates, get_fx_and_gold, run_sql
