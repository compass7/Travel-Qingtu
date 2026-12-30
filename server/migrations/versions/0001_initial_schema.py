"""Initial QingTu PostgreSQL 16 schema (12 tables with Chinese comments).

Revision ID: 0001_initial_schema
Revises:
Create Date: 2026-12-16 20:48:00
"""

from __future__ import annotations

from collections.abc import Sequence

from alembic import op

from app.db.models import Base

revision: str = "0001_initial_schema"
down_revision: str | Sequence[str] | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    """Create pgcrypto extension, 12 tables with comments/indexes, and updated_at triggers."""
    op.execute("CREATE EXTENSION IF NOT EXISTS pgcrypto")
    op.execute(
        """
        CREATE OR REPLACE FUNCTION set_updated_at()
        RETURNS TRIGGER AS $$
        BEGIN
          NEW.updated_at = now();
          RETURN NEW;
        END;
        $$ LANGUAGE plpgsql;
        """
    )
    bind = op.get_bind()
    Base.metadata.create_all(bind=bind)

    for table_name in (
        "trips",
        "trip_days",
        "trip_nodes",
        "generation_jobs",
        "usage_counters",
    ):
        op.execute(
            f"""
            CREATE TRIGGER trg_{table_name}_updated_at
            BEFORE UPDATE ON {table_name}
            FOR EACH ROW EXECUTE FUNCTION set_updated_at();
            """
        )


def downgrade() -> None:
    """Drop all 12 tables and trigger helper function."""
    for table_name in (
        "usage_counters",
        "generation_jobs",
        "trip_nodes",
        "trip_days",
        "trips",
    ):
        op.execute(f"DROP TRIGGER IF EXISTS trg_{table_name}_updated_at ON {table_name}")

    bind = op.get_bind()
    Base.metadata.drop_all(bind=bind)
    op.execute("DROP FUNCTION IF EXISTS set_updated_at()")
