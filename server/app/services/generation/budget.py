"""Budget aggregation and category breakdown helpers (integer CNY yuan)."""

from __future__ import annotations

from collections.abc import Iterable
from dataclasses import dataclass

from app.domain.models import NodeCategory


@dataclass(frozen=True, slots=True)
class BudgetSummary:
    """Category-level and total cost summary in integer CNY yuan."""

    sight: int
    food: int
    transit: int
    stay: int
    total_cost: int
    target_budget: int
    balance: int


def compute_budget_summary(
    items: Iterable[tuple[NodeCategory, int]],
    *,
    target_budget: int,
) -> BudgetSummary:
    """Sum integer CNY node costs by category and compute balance against target budget."""
    totals: dict[NodeCategory, int] = {
        NodeCategory.SIGHT: 0,
        NodeCategory.FOOD: 0,
        NodeCategory.TRANSIT: 0,
        NodeCategory.STAY: 0,
    }
    for category, cost in items:
        totals[category] = totals.get(category, 0) + max(0, cost)

    total_cost = sum(totals.values())
    return BudgetSummary(
        sight=totals[NodeCategory.SIGHT],
        food=totals[NodeCategory.FOOD],
        transit=totals[NodeCategory.TRANSIT],
        stay=totals[NodeCategory.STAY],
        total_cost=total_cost,
        target_budget=target_budget,
        balance=target_budget - total_cost,
    )
