"""Test hàm calc_interest của chatbot.

Tác giả: Nguyễn Hồng Nhung
"""

import pytest

from chatbot.tools import calc_interest


def test_calc_interest_6_months():
    result = calc_interest(100_000_000, 6.0, 6)
    assert result["interest"] == 3_000_000
    assert result["total"] == 103_000_000


def test_calc_interest_rejects_invalid_input():
    with pytest.raises(ValueError):
        calc_interest(0, 5.0, 6)
