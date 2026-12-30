"""Add phone auth fields to users and create user_preferences + user_inspirations tables.

Revision ID: 0002_auth_profile_tables
Revises: 0001_initial_schema
Create Date: 2026-12-19 11:40:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0002_auth_profile_tables"
down_revision: str | Sequence[str] | None = "0001_initial_schema"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    """Idempotently evolve users table and create user_preferences & user_inspirations."""
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    existing_tables = set(inspector.get_table_names())
    user_cols = {col["name"] for col in inspector.get_columns("users")}

    # 1. Relax device_id to nullable with partial unique index for phone-first & merged accounts
    op.execute("ALTER TABLE users ALTER COLUMN device_id DROP NOT NULL")
    op.execute("ALTER TABLE users DROP CONSTRAINT IF EXISTS users_device_id_key")
    op.execute("ALTER TABLE users DROP CONSTRAINT IF EXISTS ck_users_device_id_len")
    op.execute(
        """
        ALTER TABLE users
        ADD CONSTRAINT ck_users_device_id_len
        CHECK (device_id IS NULL OR char_length(device_id) BETWEEN 8 AND 128)
        """
    )
    op.execute(
        """
        CREATE UNIQUE INDEX IF NOT EXISTS users_device_id_uk
        ON users (device_id)
        WHERE device_id IS NOT NULL
        """
    )

    # 2. Add auth_type, nickname, avatar_preset, updated_at columns to users
    if "auth_type" not in user_cols:
        op.add_column(
            "users",
            sa.Column(
                "auth_type",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'guest'"),
                comment="账号认证类型（guest 游客 / phone 手机号登录）",
            ),
        )
        op.execute(
            """
            ALTER TABLE users
            ADD CONSTRAINT ck_users_auth_type
            CHECK (auth_type IN ('guest', 'phone'))
            """
        )

    if "nickname" not in user_cols:
        op.add_column(
            "users",
            sa.Column(
                "nickname",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'晴途旅行家'"),
                comment="用户展示昵称（1-32 字）",
            ),
        )
        op.execute(
            """
            ALTER TABLE users
            ADD CONSTRAINT ck_users_nickname_len
            CHECK (char_length(nickname) BETWEEN 1 AND 32)
            """
        )

    if "avatar_preset" not in user_cols:
        op.add_column(
            "users",
            sa.Column(
                "avatar_preset",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'bird'"),
                comment="预设头像主题键（bird/ocean/mint/sunset/lavender/glacier）",
            ),
        )
        op.execute(
            """
            ALTER TABLE users
            ADD CONSTRAINT ck_users_avatar_preset
            CHECK (avatar_preset IN ('bird', 'ocean', 'mint', 'sunset', 'lavender', 'glacier'))
            """
        )

    if "updated_at" not in user_cols:
        op.add_column(
            "users",
            sa.Column(
                "updated_at",
                sa.DateTime(timezone=True),
                nullable=False,
                server_default=sa.func.now(),
                comment="用户资料最近更新时间（UTC）",
            ),
        )

    op.execute("DROP TRIGGER IF EXISTS trg_users_updated_at ON users")
    op.execute(
        """
        CREATE TRIGGER trg_users_updated_at
        BEFORE UPDATE ON users
        FOR EACH ROW EXECUTE FUNCTION set_updated_at();
        """
    )

    # 3. Create user_preferences table (1:1 with users)
    if "user_preferences" not in existing_tables:
        op.create_table(
            "user_preferences",
            sa.Column(
                "user_id",
                postgresql.UUID(as_uuid=True),
                sa.ForeignKey("users.id", ondelete="CASCADE"),
                primary_key=True,
                comment="所属用户 ID（1:1 主键兼外键）",
            ),
            sa.Column(
                "default_rhythm",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'松弛慢游'"),
                comment="默认行程节奏（松弛慢游/张弛有度/高效打卡）",
            ),
            sa.Column(
                "default_habits",
                postgresql.ARRAY(sa.Text()),
                nullable=False,
                server_default=sa.text(
                    "ARRAY['不早起（10点后出发）','顺路少折返','避开网红排队']::text[]"
                ),
                comment="当前启用的常驻出行习惯标签数组",
            ),
            sa.Column(
                "custom_habits",
                postgresql.ARRAY(sa.Text()),
                nullable=False,
                server_default=sa.text("'{}'::text[]"),
                comment="用户自行新增的自定义习惯标签数组",
            ),
            sa.Column(
                "home_city",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'上海'"),
                comment="常驻出发城市名称",
            ),
            sa.Column(
                "budget_tier",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'舒适品质'"),
                comment="常用预算档位（轻巧经济/舒适品质/精致轻奢/奢享定制）",
            ),
            sa.Column(
                "updated_at",
                sa.DateTime(timezone=True),
                nullable=False,
                server_default=sa.func.now(),
                comment="偏好最近更新时间（UTC）",
            ),
            sa.CheckConstraint(
                "default_rhythm IN ('松弛慢游', '张弛有度', '高效打卡')",
                name="ck_user_preferences_rhythm",
            ),
            sa.CheckConstraint(
                "char_length(home_city) BETWEEN 1 AND 32",
                name="ck_user_preferences_home_city_len",
            ),
            sa.CheckConstraint(
                "budget_tier IN ('轻巧经济', '舒适品质', '精致轻奢', '奢享定制')",
                name="ck_user_preferences_budget_tier",
            ),
            comment="用户常驻出行偏好表（与用户 1:1 关联，新建行程自动带入）",
        )

    op.execute("DROP TRIGGER IF EXISTS trg_user_preferences_updated_at ON user_preferences")
    op.execute(
        """
        CREATE TRIGGER trg_user_preferences_updated_at
        BEFORE UPDATE ON user_preferences
        FOR EACH ROW EXECUTE FUNCTION set_updated_at();
        """
    )

    # 4. Create user_inspirations table (N:1 with users)
    if "user_inspirations" not in existing_tables:
        op.create_table(
            "user_inspirations",
            sa.Column(
                "id",
                postgresql.UUID(as_uuid=True),
                primary_key=True,
                server_default=sa.text("gen_random_uuid()"),
                comment="收藏灵感唯一 ID",
            ),
            sa.Column(
                "user_id",
                postgresql.UUID(as_uuid=True),
                sa.ForeignKey("users.id", ondelete="CASCADE"),
                nullable=False,
                comment="所属用户 ID",
            ),
            sa.Column(
                "template_key",
                sa.Text(),
                nullable=True,
                comment="灵感模板键或来源行程键（非空时按用户去重）",
            ),
            sa.Column(
                "destination",
                sa.Text(),
                nullable=False,
                comment="目的地名称（如 日本 · 冲绳）",
            ),
            sa.Column(
                "days_count",
                sa.SmallInteger(),
                nullable=False,
                comment="行程天数（1-10 天）",
            ),
            sa.Column(
                "budget",
                sa.Integer(),
                nullable=False,
                server_default=sa.text("0"),
                comment="预估预算（整数人民币元）",
            ),
            sa.Column(
                "companions",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'情侣双人'"),
                comment="同行人类型",
            ),
            sa.Column(
                "rhythm",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'松弛慢游'"),
                comment="推荐出行节奏",
            ),
            sa.Column(
                "art_key",
                sa.Text(),
                nullable=False,
                server_default=sa.text("'custom'"),
                comment="封面视觉插画键",
            ),
            sa.Column(
                "tagline",
                sa.Text(),
                nullable=False,
                server_default=sa.text("''"),
                comment="路线一句话亮点介绍",
            ),
            sa.Column(
                "styles",
                postgresql.ARRAY(sa.Text()),
                nullable=False,
                server_default=sa.text("'{}'::text[]"),
                comment="风格兴趣标签数组",
            ),
            sa.Column(
                "created_at",
                sa.DateTime(timezone=True),
                nullable=False,
                server_default=sa.func.now(),
                comment="收藏创建时间（UTC）",
            ),
            sa.CheckConstraint("days_count BETWEEN 1 AND 10", name="ck_user_inspirations_days"),
            sa.CheckConstraint("budget >= 0", name="ck_user_inspirations_budget"),
            comment="用户收藏的旅行灵感路线表（支持一键套用与从行程详情收藏）",
        )
        op.execute(
            """
            CREATE INDEX IF NOT EXISTS user_inspirations_user_created_idx
            ON user_inspirations (user_id, created_at DESC)
            """
        )
        op.execute(
            """
            CREATE UNIQUE INDEX IF NOT EXISTS user_inspirations_user_template_uk
            ON user_inspirations (user_id, template_key)
            WHERE template_key IS NOT NULL
            """
        )


def downgrade() -> None:
    """Revert user_inspirations, user_preferences, and new users columns."""
    op.execute("DROP TABLE IF EXISTS user_inspirations CASCADE")
    op.execute("DROP TRIGGER IF EXISTS trg_user_preferences_updated_at ON user_preferences")
    op.execute("DROP TABLE IF EXISTS user_preferences CASCADE")
    op.execute("DROP TRIGGER IF EXISTS trg_users_updated_at ON users")
    op.execute("ALTER TABLE users DROP CONSTRAINT IF EXISTS ck_users_avatar_preset")
    op.execute("ALTER TABLE users DROP CONSTRAINT IF EXISTS ck_users_nickname_len")
    op.execute("ALTER TABLE users DROP CONSTRAINT IF EXISTS ck_users_auth_type")
    op.execute("ALTER TABLE users DROP COLUMN IF EXISTS updated_at")
    op.execute("ALTER TABLE users DROP COLUMN IF EXISTS avatar_preset")
    op.execute("ALTER TABLE users DROP COLUMN IF EXISTS nickname")
    op.execute("ALTER TABLE users DROP COLUMN IF EXISTS auth_type")
    op.execute("DROP INDEX IF EXISTS users_device_id_uk")
