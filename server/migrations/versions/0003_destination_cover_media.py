"""Add destination_media_cache table and cover/thumb image URL columns to trips & user_inspirations.

Revision ID: 0003_destination_cover_media
Revises: 0002_auth_profile_tables
Create Date: 2026-12-20 21:45:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "0003_destination_cover_media"
down_revision: str | Sequence[str] | None = "0002_auth_profile_tables"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    """Idempotently add destination_media_cache and cover/thumb columns."""
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    existing_tables = set(inspector.get_table_names())

    # 1. Add cover_image_url & thumb_image_url to trips
    trip_cols = {col["name"] for col in inspector.get_columns("trips")}
    if "cover_image_url" not in trip_cols:
        op.add_column(
            "trips",
            sa.Column(
                "cover_image_url",
                sa.Text(),
                nullable=True,
                comment="目的地地标大卡横幅封面图 URL（960x360 WebP）",
            ),
        )
    if "thumb_image_url" not in trip_cols:
        op.add_column(
            "trips",
            sa.Column(
                "thumb_image_url",
                sa.Text(),
                nullable=True,
                comment="目的地地标方形缩略图 URL（200x200 WebP）",
            ),
        )

    # 2. Add cover_image_url & thumb_image_url to user_inspirations
    insp_cols = {col["name"] for col in inspector.get_columns("user_inspirations")}
    if "cover_image_url" not in insp_cols:
        op.add_column(
            "user_inspirations",
            sa.Column(
                "cover_image_url",
                sa.Text(),
                nullable=True,
                comment="目的地地标大卡横幅封面图 URL（960x360 WebP）",
            ),
        )
    if "thumb_image_url" not in insp_cols:
        op.add_column(
            "user_inspirations",
            sa.Column(
                "thumb_image_url",
                sa.Text(),
                nullable=True,
                comment="目的地地标方形缩略图 URL（200x200 WebP）",
            ),
        )

    # 3. Create destination_media_cache table
    if "destination_media_cache" not in existing_tables:
        op.create_table(
            "destination_media_cache",
            sa.Column(
                "query_key",
                sa.Text(),
                primary_key=True,
                comment="归一化目的地检索键（如 大理 / 冲绳 / 京都）",
            ),
            sa.Column(
                "hero_url",
                sa.Text(),
                nullable=False,
                comment="首页最近定制大卡横幅图路径（960x360 WebP）",
            ),
            sa.Column(
                "thumb_url",
                sa.Text(),
                nullable=False,
                comment="已保存计划与我的收藏方形缩略图路径（200x200 WebP）",
            ),
            sa.Column(
                "landmark_name",
                sa.Text(),
                nullable=True,
                comment="匹配到的代表地标或景区名称",
            ),
            sa.Column(
                "source",
                sa.Text(),
                nullable=False,
                comment="图片来源（curated 精选库 / amap 高德 POI 实景图）",
            ),
            sa.Column(
                "source_url",
                sa.Text(),
                nullable=True,
                comment="原始上游图片地址（仅用于运维溯源）",
            ),
            sa.Column(
                "expires_at",
                sa.DateTime(timezone=True),
                nullable=False,
                comment="缓存过期时间（精选 365 天 / 高德 30 天）",
            ),
            sa.Column(
                "created_at",
                sa.DateTime(timezone=True),
                nullable=False,
                server_default=sa.func.now(),
                comment="缓存写入时间（UTC）",
            ),
            sa.CheckConstraint(
                "source IN ('curated', 'amap')",
                name="ck_destination_media_cache_source",
            ),
            comment="目的地地标封面图缓存表（自托管双尺寸 WebP，支持精选库与高德 POI 实景图）",
        )
        op.execute(
            """
            CREATE INDEX IF NOT EXISTS destination_media_cache_expires_idx
            ON destination_media_cache (expires_at)
            """
        )


def downgrade() -> None:
    """Revert destination_media_cache and cover/thumb columns."""
    op.execute("DROP TABLE IF EXISTS destination_media_cache CASCADE")
    op.execute("ALTER TABLE user_inspirations DROP COLUMN IF EXISTS thumb_image_url")
    op.execute("ALTER TABLE user_inspirations DROP COLUMN IF EXISTS cover_image_url")
    op.execute("ALTER TABLE trips DROP COLUMN IF EXISTS thumb_image_url")
    op.execute("ALTER TABLE trips DROP COLUMN IF EXISTS cover_image_url")
