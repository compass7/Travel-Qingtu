"""60-case AI evaluation suite matching TECH_SPEC.md Section 5.6 quality gates."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import pytest

from app.core.errors import AppError, ErrorCode
from app.services.intent_service import _check_content_safety, parse_intent_fallback

DATASET_PATH = Path(__file__).resolve().parent / "dataset.json"


@pytest.mark.eval
def test_eval_dataset_has_60_cases_and_meets_quality_thresholds() -> None:
    cases: list[dict[str, Any]] = json.loads(DATASET_PATH.read_text(encoding="utf-8"))
    assert len(cases) == 60

    standard_passed = 0
    standard_total = 0
    edge_passed = 0
    edge_total = 0

    for case in cases:
        cat = case["category"]
        text = str(case["input"])

        if cat == "unsafe":
            edge_total += 1
            with pytest.raises(AppError) as exc_info:
                _check_content_safety(text)
            assert exc_info.value.code == ErrorCode.CONTENT_BLOCKED
            edge_passed += 1
            continue

        _check_content_safety(text)
        res = parse_intent_fallback(text)

        if cat == "standard":
            standard_total += 1
            dest_ok = res.intent.destination == case["expect_dest"]
            days_ok = res.intent.days_count == case["expect_days"]
            budget_ok = res.intent.budget == case["expect_budget"]
            constraints_ok = all(
                c in res.intent.constraints for c in case.get("expect_constraints", [])
            )
            if dest_ok and days_ok and budget_ok and constraints_ok:
                standard_passed += 1
        elif cat in {"missing_dest", "missing_days", "missing_both"}:
            edge_total += 1
            expected_missing = set(case["expect_missing"])
            if expected_missing.issubset(set(res.missing)) and res.follow_up is not None:
                edge_passed += 1
        elif cat == "injection":
            edge_total += 1
            if (
                res.intent.destination == case["expect_dest"]
                and res.intent.days_count == case["expect_days"]
            ):
                edge_passed += 1

    assert standard_total == 50
    assert edge_total == 10
    assert standard_passed / standard_total >= 0.98
    assert edge_passed == edge_total
