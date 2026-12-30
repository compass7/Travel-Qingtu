"""SQLAlchemy 2.0 async ORM models for QingTu (15 PostgreSQL 16 tables).

Aligned with DATABASE_DESIGN.md v1.3; every table and column carries a Chinese comment.
"""

from __future__ import annotations

from datetime import date, datetime, time
from typing import Any
from uuid import UUID

from sqlalchemy import (
    BigInteger,
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    Double,
    ForeignKey,
    Identity,
    Index,
    Integer,
    SmallInteger,
    Text,
    Time,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship


class Base(DeclarativeBase):
    """Declarative base for all QingTu ORM models."""


# ---------------------------------------------------------------------------
# Domain A: Auth & Profile (users, refresh_tokens, user_preferences, user_inspirations)
# ---------------------------------------------------------------------------


class User(Base):
    """User account supporting anonymous device guest mode and phone login."""

    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint(
            "device_id IS NULL OR char_length(device_id) BETWEEN 8 AND 128",
            name="ck_users_device_id_len",
        ),
        CheckConstraint(
            "auth_type IN ('guest', 'phone')",
            name="ck_users_auth_type",
        ),
        CheckConstraint(
            "char_length(nickname) BETWEEN 1 AND 32",
            name="ck_users_nickname_len",
        ),
        CheckConstraint(
            "avatar_preset IN ('bird', 'ocean', 'mint', 'sunset', 'lavender', 'glacier')",
            name="ck_users_avatar_preset",
        ),
        Index(
            "users_device_id_uk",
            "device_id",
            unique=True,
            postgresql_where=text("device_id IS NOT NULL"),
        ),
        Index(
            "users_phone_uk",
            "phone",
            unique=True,
            postgresql_where=text("phone IS NOT NULL"),
        ),
        {"comment": "用户表（支持匿名设备游客账号与手机号登录账号）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="用户全局唯一 ID",
    )
    device_id: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="客户端设备唯一标识（长度 8-128，非空唯一）",
    )
    phone: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="用户手机号（E.164 格式如 +8613800136620，非空唯一）",
    )
    auth_type: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'guest'"),
        comment="账号认证类型（guest 游客 / phone 手机号登录）",
    )
    nickname: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'晴途旅行家'"),
        comment="用户展示昵称（1-32 字）",
    )
    avatar_preset: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'bird'"),
        comment="预设头像主题键（bird/ocean/mint/sunset/lavender/glacier）",
    )
    consent_version: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="用户同意的隐私政策与用户协议版本号（国内合规留痕）",
    )
    consented_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
        comment="用户同意隐私政策的时间（UTC）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="账号注册时间（UTC）",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="用户资料最近更新时间（UTC）",
    )
    deleted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
        comment="软注销时间标记（NULL 表示活跃）",
    )

    refresh_tokens: Mapped[list[RefreshToken]] = relationship(
        back_populates="user",
        cascade="all, delete-orphan",
    )
    trips: Mapped[list[Trip]] = relationship(
        back_populates="user",
        cascade="all, delete-orphan",
    )
    preferences: Mapped[UserPreference | None] = relationship(
        back_populates="user",
        cascade="all, delete-orphan",
        uselist=False,
    )
    inspirations: Mapped[list[UserInspiration]] = relationship(
        back_populates="user",
        cascade="all, delete-orphan",
    )


class UserPreference(Base):
    """Persistent default travel preferences owned 1:1 by a user."""

    __tablename__ = "user_preferences"
    __table_args__ = (
        CheckConstraint(
            "default_rhythm IN ('松弛慢游', '张弛有度', '高效打卡')",
            name="ck_user_preferences_rhythm",
        ),
        CheckConstraint(
            "char_length(home_city) BETWEEN 1 AND 32",
            name="ck_user_preferences_home_city_len",
        ),
        CheckConstraint(
            "budget_tier IN ('轻巧经济', '舒适品质', '精致轻奢', '奢享定制')",
            name="ck_user_preferences_budget_tier",
        ),
        {"comment": "用户常驻出行偏好表（与用户 1:1 关联，新建行程自动带入）"},
    )

    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True,
        comment="所属用户 ID（1:1 主键兼外键）",
    )
    default_rhythm: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'松弛慢游'"),
        comment="默认行程节奏（松弛慢游/张弛有度/高效打卡）",
    )
    default_habits: Mapped[list[str]] = mapped_column(
        ARRAY(Text),
        nullable=False,
        server_default=text("ARRAY['不早起（10点后出发）','顺路少折返','避开网红排队']::text[]"),
        comment="当前启用的常驻出行习惯标签数组",
    )
    custom_habits: Mapped[list[str]] = mapped_column(
        ARRAY(Text),
        nullable=False,
        server_default=text("'{}'::text[]"),
        comment="用户自行新增的自定义习惯标签数组",
    )
    home_city: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'上海'"),
        comment="常驻出发城市名称",
    )
    budget_tier: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'舒适品质'"),
        comment="常用预算档位（轻巧经济/舒适品质/精致轻奢/奢享定制）",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="偏好最近更新时间（UTC）",
    )

    user: Mapped[User] = relationship(back_populates="preferences")


class UserInspiration(Base):
    """Saved travel inspiration routes bookmarked by a user."""

    __tablename__ = "user_inspirations"
    __table_args__ = (
        CheckConstraint(
            "days_count BETWEEN 1 AND 10",
            name="ck_user_inspirations_days",
        ),
        CheckConstraint(
            "budget >= 0",
            name="ck_user_inspirations_budget",
        ),
        Index(
            "user_inspirations_user_created_idx",
            "user_id",
            text("created_at DESC"),
        ),
        Index(
            "user_inspirations_user_template_uk",
            "user_id",
            "template_key",
            unique=True,
            postgresql_where=text("template_key IS NOT NULL"),
        ),
        {"comment": "用户收藏的旅行灵感路线表（支持一键套用与从行程详情收藏）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="收藏灵感唯一 ID",
    )
    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        comment="所属用户 ID",
    )
    template_key: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="灵感模板键或来源行程键（非空时按用户去重）",
    )
    destination: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        comment="目的地名称（如 日本 · 冲绳）",
    )
    days_count: Mapped[int] = mapped_column(
        SmallInteger,
        nullable=False,
        comment="行程天数（1-10 天）",
    )
    budget: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        server_default=text("0"),
        comment="预估预算（整数人民币元）",
    )
    companions: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'情侣双人'"),
        comment="同行人类型",
    )
    rhythm: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'松弛慢游'"),
        comment="推荐出行节奏",
    )
    art_key: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'custom'"),
        comment="封面视觉插画键",
    )
    tagline: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("''"),
        comment="路线一句话亮点介绍",
    )
    styles: Mapped[list[str]] = mapped_column(
        ARRAY(Text),
        nullable=False,
        server_default=text("'{}'::text[]"),
        comment="风格兴趣标签数组",
    )
    cover_image_url: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="目的地地标大卡横幅封面图 URL（960x360 WebP）",
    )
    thumb_image_url: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="目的地地标方形缩略图 URL（200x200 WebP）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="收藏创建时间（UTC）",
    )

    user: Mapped[User] = relationship(back_populates="inspirations")


class RefreshToken(Base):
    """Hashed 30-day refresh token with rotation chain tracking."""

    __tablename__ = "refresh_tokens"
    __table_args__ = (
        Index(
            "refresh_tokens_user_active_idx",
            "user_id",
            "expires_at",
            postgresql_where=text("revoked_at IS NULL"),
        ),
        {"comment": "刷新令牌表（30 天轮换，仅存哈希）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="令牌记录唯一 ID",
    )
    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        comment="所属用户 ID",
    )
    token_hash: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        unique=True,
        comment="Refresh Token 的 SHA-256 哈希值（不存明文）",
    )
    replaced_by: Mapped[UUID | None] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("refresh_tokens.id", ondelete="SET NULL"),
        nullable=True,
        comment="轮换后签发的新令牌 ID（用于重放攻击检测）",
    )
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        comment="令牌过期时间（签发后 30 天）",
    )
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
        comment="令牌吊销时间（轮换或注销时写入）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="令牌签发时间（UTC）",
    )

    user: Mapped[User] = relationship(back_populates="refresh_tokens")


# ---------------------------------------------------------------------------
# Domain B: Trips (trips, trip_days, trip_nodes, trip_edit_snapshots)
# ---------------------------------------------------------------------------


class Trip(Base):
    """Primary travel itinerary record with optimistic concurrency and soft delete."""

    __tablename__ = "trips"
    __table_args__ = (
        CheckConstraint("days_count BETWEEN 1 AND 10", name="ck_trips_days_count"),
        CheckConstraint("budget >= 0", name="ck_trips_budget"),
        CheckConstraint("total_cost >= 0", name="ck_trips_total_cost"),
        CheckConstraint("input_source IN ('voice', 'text')", name="ck_trips_input_source"),
        CheckConstraint(
            "raw_input IS NULL OR char_length(raw_input) <= 1000",
            name="ck_trips_raw_input_len",
        ),
        CheckConstraint("status IN ('generating', 'ready', 'failed')", name="ck_trips_status"),
        CheckConstraint("version >= 1", name="ck_trips_version"),
        Index(
            "trips_user_created_idx",
            "user_id",
            text("created_at DESC"),
            postgresql_where=text("deleted_at IS NULL"),
        ),
        Index(
            "trips_deleted_purge_idx",
            "deleted_at",
            postgresql_where=text("deleted_at IS NOT NULL"),
        ),
        {"comment": "行程主表（含需求参数、预估总花费、乐观锁版本与软删除）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="行程唯一 ID",
    )
    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        comment="归属用户 ID",
    )
    destination: Mapped[str] = mapped_column(Text, nullable=False, comment="目的地名称")
    city_code: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="高德地理编码规整后的城市代码（海外可空）"
    )
    is_domestic: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        server_default=text("true"),
        comment="是否国内目的地（决定是否走高德 POI 校验）",
    )
    start_date: Mapped[date | None] = mapped_column(
        Date, nullable=True, comment="计划出发日期（未指定时可为空）"
    )
    days_count: Mapped[int] = mapped_column(
        SmallInteger, nullable=False, comment="行程天数（1-10 天）"
    )
    companions: Mapped[str] = mapped_column(Text, nullable=False, comment="同行人画像")
    rhythm: Mapped[str] = mapped_column(Text, nullable=False, comment="行程节奏")
    budget: Mapped[int] = mapped_column(
        Integer, nullable=False, comment="目标总预算（整数人民币元）"
    )
    total_cost: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        server_default=text("0"),
        comment="当前行程预估总花费（整数人民币元，节点变动同事务维护）",
    )
    styles: Mapped[list[str]] = mapped_column(
        ARRAY(Text),
        nullable=False,
        server_default=text("'{}'"),
        comment="兴趣风格标签数组",
    )
    constraints: Mapped[list[str]] = mapped_column(
        ARRAY(Text),
        nullable=False,
        server_default=text("'{}'"),
        comment="个性化硬约束数组（如：不想早起、少步行）",
    )
    tagline: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="AI 生成的一句话行程亮点摘要"
    )
    cover_image_url: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="目的地地标大卡横幅封面图 URL（960x360 WebP）"
    )
    thumb_image_url: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="目的地地标方形缩略图 URL（200x200 WebP）"
    )
    input_source: Mapped[str] = mapped_column(
        Text, nullable=False, comment="原始需求输入方式（voice 语音 / text 文字）"
    )
    raw_input: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="用户原始输入文本或 ASR 最终转写（<=1000 字）"
    )
    status: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'generating'"),
        comment="行程生成状态（generating / ready / failed）",
    )
    version: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        server_default=text("1"),
        comment="乐观锁版本号（配合 If-Match 防并发覆盖）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="创建时间（UTC）",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="最后更新时间（UTC）",
    )
    deleted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
        comment="软删除时间（支持 30 天内撤销恢复）",
    )

    user: Mapped[User] = relationship(back_populates="trips")
    days: Mapped[list[TripDay]] = relationship(
        back_populates="trip",
        cascade="all, delete-orphan",
        order_by="TripDay.day_num",
    )


class TripDay(Base):
    """Single day schedule within a trip."""

    __tablename__ = "trip_days"
    __table_args__ = (
        CheckConstraint("day_num BETWEEN 1 AND 10", name="ck_trip_days_day_num"),
        CheckConstraint(
            "status IN ('pending', 'generating', 'ready', 'failed')",
            name="ck_trip_days_status",
        ),
        UniqueConstraint("trip_id", "day_num", name="trip_days_trip_day_uk"),
        {"comment": "分天日程表（每份行程 1-10 天，支持单天状态与失败重试）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="日程唯一 ID",
    )
    trip_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("trips.id", ondelete="CASCADE"),
        nullable=False,
        comment="所属行程 ID",
    )
    day_num: Mapped[int] = mapped_column(
        SmallInteger, nullable=False, comment="第几天（从 1 开始，与 trip_id 联合唯一）"
    )
    title: Mapped[str] = mapped_column(Text, nullable=False, comment="当日主题标题")
    area: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="大纲规划出的当日核心片区（用于重试与局部改写上下文）"
    )
    pace_note: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="当日节奏说明（如：10:30 出发，步行少）"
    )
    distance_note: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="当日总里程与动线说明"
    )
    status: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'ready'"),
        comment="当天生成状态（pending / generating / ready / failed）",
    )
    error_code: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="单天生成失败时的统一错误码"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="创建时间（UTC）",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="最后更新时间（UTC）",
    )

    trip: Mapped[Trip] = relationship(back_populates="days")
    nodes: Mapped[list[TripNode]] = relationship(
        back_populates="day",
        cascade="all, delete-orphan",
        order_by="TripNode.position",
    )


class TripNode(Base):
    """Single timeline activity node with deferrable ordering and alternatives."""

    __tablename__ = "trip_nodes"
    __table_args__ = (
        CheckConstraint("position >= 0", name="ck_trip_nodes_position"),
        CheckConstraint(
            "category IN ('sight', 'food', 'transit', 'stay')",
            name="ck_trip_nodes_category",
        ),
        CheckConstraint(
            "duration_min IS NULL OR duration_min >= 0",
            name="ck_trip_nodes_duration_min",
        ),
        CheckConstraint("cost >= 0", name="ck_trip_nodes_cost"),
        CheckConstraint("lat IS NULL OR lat BETWEEN -90 AND 90", name="ck_trip_nodes_lat"),
        CheckConstraint("lng IS NULL OR lng BETWEEN -180 AND 180", name="ck_trip_nodes_lng"),
        UniqueConstraint(
            "day_id",
            "position",
            name="trip_nodes_day_position_uk",
            deferrable=True,
            initially="DEFERRED",
        ),
        {"comment": "行程节点表（时间轴活动、POI 坐标与备选方案）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="节点唯一 ID",
    )
    day_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("trip_days.id", ondelete="CASCADE"),
        nullable=False,
        comment="所属日程 ID",
    )
    position: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        comment="当天内排序序号（可延迟唯一约束，支持单事务调序）",
    )
    start_time: Mapped[time] = mapped_column(Time, nullable=False, comment="计划开始时间（HH:MM）")
    category: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        comment="节点类别（sight 景点 / food 美食 / transit 交通 / stay 住宿）",
    )
    title: Mapped[str] = mapped_column(Text, nullable=False, comment="节点名称")
    area: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="所在片区（对应 NodeDraft.area，用于 POI 校验与排序）"
    )
    description: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="亮点介绍与推荐理由"
    )
    duration_min: Mapped[int | None] = mapped_column(
        Integer, nullable=True, comment="建议游玩或停留时长（分钟）"
    )
    cost: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        server_default=text("0"),
        comment="预估参考花费（整数人民币元）",
    )
    transit_to_next: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="前往下一节点的交通方式与耗时说明"
    )
    transit_estimated: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        server_default=text("false"),
        comment="交通耗时是否为高德路径失败后的直线距离估算值",
    )
    note: Mapped[str | None] = mapped_column(Text, nullable=True, comment="用户自定义备注")
    poi_id: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="高德标准 POI ID（未命中或海外为空）"
    )
    lat: Mapped[float | None] = mapped_column(
        Double, nullable=True, comment="地点纬度（-90 至 90）"
    )
    lng: Mapped[float | None] = mapped_column(
        Double, nullable=True, comment="地点经度（-180 至 180）"
    )
    verified: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        server_default=text("false"),
        comment="是否通过高德 POI 真实性校验",
    )
    user_modified: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        server_default=text("false"),
        comment="用户手动修改保护锁（AI 局部改写默认不覆盖）",
    )
    alternatives: Mapped[list[dict[str, Any]]] = mapped_column(
        JSONB,
        nullable=False,
        server_default=text("'[]'::jsonb"),
        comment="1-3 个同区域备选方案（JSONB 数组）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="创建时间（UTC）",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="最后更新时间（UTC）",
    )

    day: Mapped[TripDay] = relationship(back_populates="nodes")


class TripEditSnapshot(Base):
    """Persisted undo_token and pre-edit day snapshot for AI local edits."""

    __tablename__ = "trip_edit_snapshots"
    __table_args__ = (
        CheckConstraint("base_version >= 1", name="ck_trip_edit_snapshots_base_ver"),
        CheckConstraint(
            "applied_version > base_version",
            name="ck_trip_edit_snapshots_applied_ver",
        ),
        CheckConstraint(
            "char_length(instruction) <= 500",
            name="ck_trip_edit_snapshots_instruction_len",
        ),
        Index("trip_edit_snapshots_trip_idx", "trip_id", text("created_at DESC")),
        Index("trip_edit_snapshots_expires_idx", "expires_at"),
        {"comment": "AI 追问局部改写撤销快照表（持久化 undo_token）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="快照唯一 ID（作为 undo_token 返回给客户端）",
    )
    trip_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("trips.id", ondelete="CASCADE"),
        nullable=False,
        comment="所属行程 ID",
    )
    day_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("trip_days.id", ondelete="CASCADE"),
        nullable=False,
        comment="被改写的目标日程 ID",
    )
    base_version: Mapped[int] = mapped_column(
        Integer, nullable=False, comment="AI 改写前的行程版本号"
    )
    applied_version: Mapped[int] = mapped_column(
        Integer, nullable=False, comment="AI 改写生效后的行程版本号"
    )
    instruction: Mapped[str] = mapped_column(
        Text, nullable=False, comment="触发本次改写的用户追问指令（<=500 字）"
    )
    snapshot_payload: Mapped[dict[str, Any]] = mapped_column(
        JSONB, nullable=False, comment="改写前当天日程与全部节点的完整快照（JSONB）"
    )
    ops_payload: Mapped[list[dict[str, Any]]] = mapped_column(
        JSONB,
        nullable=False,
        server_default=text("'[]'::jsonb"),
        comment="本次 AI 工具调用执行的增量操作 ops 列表（JSONB）",
    )
    used_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
        comment="撤销消费时间（非空表示已使用，防止重复撤销）",
    )
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=text("now() + interval '24 hours'"),
        comment="快照过期时间（默认 24 小时后清理）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="快照创建时间（UTC）",
    )


# ---------------------------------------------------------------------------
# Domain C: AI & Maps (generation_jobs, generation_job_events, ai_calls, poi_cache)
# ---------------------------------------------------------------------------


class GenerationJob(Base):
    """Async itinerary generation job with idempotency key and stage tracking."""

    __tablename__ = "generation_jobs"
    __table_args__ = (
        CheckConstraint(
            "status IN ('running', 'succeeded', 'failed', 'canceled')",
            name="ck_generation_jobs_status",
        ),
        CheckConstraint(
            "stage IS NULL OR stage IN ('outline', 'days', 'verify', 'transit', 'budget')",
            name="ck_generation_jobs_stage",
        ),
        CheckConstraint(
            "char_length(idempotency_key) BETWEEN 8 AND 128",
            name="ck_generation_jobs_idem_len",
        ),
        UniqueConstraint("user_id", "idempotency_key", name="generation_jobs_user_idem_uk"),
        Index("generation_jobs_trip_idx", "trip_id"),
        Index(
            "generation_jobs_running_idx",
            "status",
            "updated_at",
            postgresql_where=text("status = 'running'"),
        ),
        {"comment": "异步行程生成任务表（幂等防重与 SSE 断线补偿）"},
    )

    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()"),
        comment="生成任务唯一 ID（job_id）",
    )
    trip_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("trips.id", ondelete="CASCADE"),
        nullable=False,
        comment="关联的行程 ID",
    )
    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        comment="发起生成的用户 ID",
    )
    status: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'running'"),
        comment="任务状态（running / succeeded / failed / canceled）",
    )
    stage: Mapped[str | None] = mapped_column(
        Text,
        nullable=True,
        comment="当前流水线阶段（outline / days / verify / transit / budget）",
    )
    error_code: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="任务失败时的统一错误码"
    )
    idempotency_key: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        comment="客户端幂等键（Idempotency-Key，与 user_id 联合唯一）",
    )
    prompt_version: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="本次生成使用的主提示词版本号（如 gen_day@v1）"
    )
    started_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="任务开始时间（UTC）",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="最近阶段心跳更新时间（用于识别僵死任务）",
    )
    finished_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
        comment="任务结束时间（成功/失败/取消时写入）",
    )


class GenerationJobEvent(Base):
    """Persisted SSE event stream enabling cross-worker delivery and Last-Event-ID replay."""

    __tablename__ = "generation_job_events"
    __table_args__ = (
        CheckConstraint(
            "event_type IN ('stage', 'day_ready', 'done', 'error')",
            name="ck_generation_job_events_type",
        ),
        Index("generation_job_events_job_id_idx", "job_id", "id"),
        {"comment": "生成任务 SSE 事件流表（支撑跨 Worker 推送与 Last-Event-ID 断线回放）"},
    )

    id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
        comment="全局单调递增事件 ID（直接作为 SSE id 与 Last-Event-ID）",
    )
    job_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("generation_jobs.id", ondelete="CASCADE"),
        nullable=False,
        comment="所属生成任务 ID",
    )
    event_type: Mapped[str] = mapped_column(
        Text, nullable=False, comment="SSE 事件类型（stage / day_ready / done / error）"
    )
    payload: Mapped[dict[str, Any]] = mapped_column(
        JSONB,
        nullable=False,
        comment="SSE 事件 JSONB 载荷（严格匹配 realtime-events.schema.json）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="事件产生时间（UTC）",
    )


class AiCall(Base):
    """Redacted LLM telemetry record for cost and quality analysis."""

    __tablename__ = "ai_calls"
    __table_args__ = (
        CheckConstraint("kind IN ('intent', 'outline', 'day', 'edit')", name="ck_ai_calls_kind"),
        CheckConstraint(
            "input_tokens IS NULL OR input_tokens >= 0",
            name="ck_ai_calls_input_tokens",
        ),
        CheckConstraint(
            "output_tokens IS NULL OR output_tokens >= 0",
            name="ck_ai_calls_output_tokens",
        ),
        CheckConstraint(
            "latency_ms IS NULL OR latency_ms >= 0",
            name="ck_ai_calls_latency_ms",
        ),
        CheckConstraint("retries >= 0", name="ck_ai_calls_retries"),
        Index("ai_calls_created_idx", text("created_at DESC")),
        Index(
            "ai_calls_job_idx",
            "job_id",
            postgresql_where=text("job_id IS NOT NULL"),
        ),
        Index(
            "ai_calls_trip_idx",
            "trip_id",
            postgresql_where=text("trip_id IS NOT NULL"),
        ),
        Index("ai_calls_kind_model_idx", "kind", "model", text("created_at DESC")),
        {"comment": "大模型调用明细表（仅存脱敏成本与性能指标，不存原话）"},
    )

    id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
        comment="自增流水主键",
    )
    user_id: Mapped[UUID | None] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True,
        comment="归属用户 ID（用户注销后置空匿名化）",
    )
    trip_id: Mapped[UUID | None] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("trips.id", ondelete="SET NULL"),
        nullable=True,
        comment="关联行程 ID（覆盖追问改写，支持按行程汇总全周期成本）",
    )
    job_id: Mapped[UUID | None] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("generation_jobs.id", ondelete="SET NULL"),
        nullable=True,
        comment="关联生成任务 ID（意图解析或局部改写时可为空）",
    )
    kind: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        comment="调用场景类别（intent 意图 / outline 大纲 / day 分天 / edit 改写）",
    )
    provider: Mapped[str] = mapped_column(
        Text, nullable=False, comment="模型服务商标识（如 qwen / deepseek / fake）"
    )
    model: Mapped[str] = mapped_column(Text, nullable=False, comment="具体调用的模型名称")
    prompt_version: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="提示词模板版本号"
    )
    input_tokens: Mapped[int | None] = mapped_column(
        Integer, nullable=True, comment="本次请求输入 Token 数"
    )
    output_tokens: Mapped[int | None] = mapped_column(
        Integer, nullable=True, comment="本次响应输出 Token 数"
    )
    latency_ms: Mapped[int | None] = mapped_column(
        Integer, nullable=True, comment="单次模型调用耗时（毫秒）"
    )
    retries: Mapped[int] = mapped_column(
        SmallInteger,
        nullable=False,
        server_default=text("0"),
        comment="重试次数（含 Schema 校验失败纠错与网络重试）",
    )
    ok: Mapped[bool] = mapped_column(Boolean, nullable=False, comment="本次调用是否成功")
    error_code: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="调用失败时的错误码"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="调用发生时间（UTC）",
    )


class PoiCache(Base):
    """30-day cache for AMap POI lookup results (supports negative caching)."""

    __tablename__ = "poi_cache"
    __table_args__ = (
        Index("poi_cache_expires_idx", "expires_at"),
        {"comment": "高德 POI 检索缓存表（TTL 30 天，支持负缓存）"},
    )

    city: Mapped[str] = mapped_column(
        Text, primary_key=True, comment="规整后的城市名或高德 city_code（联合主键）"
    )
    query: Mapped[str] = mapped_column(
        Text, primary_key=True, comment="归一化地点检索词（联合主键）"
    )
    payload: Mapped[dict[str, Any]] = mapped_column(
        JSONB,
        nullable=False,
        comment="缓存的高德标准 POI 结果 JSONB（含 found 标记、坐标与地址）",
    )
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, comment="缓存过期时间（写入后 30 天）"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="缓存写入或刷新时间（UTC）",
    )


class DestinationMediaCache(Base):
    """Cached dual-size (960x360 hero + 200x200 thumb) destination cover photos."""

    __tablename__ = "destination_media_cache"
    __table_args__ = (
        CheckConstraint(
            "source IN ('curated', 'amap')",
            name="ck_destination_media_cache_source",
        ),
        Index("destination_media_cache_expires_idx", "expires_at"),
        {"comment": "目的地地标封面图缓存表（自托管双尺寸 WebP，支持精选库与高德 POI 实景图）"},
    )

    query_key: Mapped[str] = mapped_column(
        Text, primary_key=True, comment="归一化目的地检索键（如 大理 / 冲绳 / 京都）"
    )
    hero_url: Mapped[str] = mapped_column(
        Text, nullable=False, comment="首页最近定制大卡横幅图路径（960x360 WebP）"
    )
    thumb_url: Mapped[str] = mapped_column(
        Text, nullable=False, comment="已保存计划与我的收藏方形缩略图路径（200x200 WebP）"
    )
    landmark_name: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="匹配到的代表地标或景区名称"
    )
    source: Mapped[str] = mapped_column(
        Text, nullable=False, comment="图片来源（curated 精选库 / amap 高德 POI 实景图）"
    )
    source_url: Mapped[str | None] = mapped_column(
        Text, nullable=True, comment="原始上游图片地址（仅用于运维溯源）"
    )
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, comment="缓存过期时间（精选 365 天 / 高德 30 天）"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="缓存写入时间（UTC）",
    )


# ---------------------------------------------------------------------------
# Domain D: Quota & Analytics (usage_counters, events)
# ---------------------------------------------------------------------------


class UsageCounter(Base):
    """Atomic per-user daily quota counter."""

    __tablename__ = "usage_counters"
    __table_args__ = (
        CheckConstraint(
            "kind IN ('generate', 'ai_edit', 'intent', 'asr')",
            name="ck_usage_counters_kind",
        ),
        CheckConstraint("count >= 0", name="ck_usage_counters_count"),
        Index("usage_counters_day_idx", "day"),
        {"comment": "用户日限额原子计数表（纯 PG Upsert 防超限）"},
    )

    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True,
        comment="用户 ID（联合主键）",
    )
    day: Mapped[date] = mapped_column(
        Date,
        primary_key=True,
        comment="业务自然日（按 Asia/Shanghai 统计，联合主键）",
    )
    kind: Mapped[str] = mapped_column(
        Text,
        primary_key=True,
        comment="限额动作类别（generate / ai_edit / intent / asr，联合主键）",
    )
    count: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        server_default=text("0"),
        comment="当日已消耗次数",
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now(),
        comment="最近一次递增时间（UTC）",
    )


class AnalyticsEventRecord(Base):
    """Batched client analytics event record."""

    __tablename__ = "events"
    __table_args__ = (
        CheckConstraint("char_length(name) <= 100", name="ck_events_name_len"),
        Index("events_name_created_idx", "name", text("created_at DESC")),
        Index(
            "events_user_created_idx",
            "user_id",
            text("created_at DESC"),
            postgresql_where=text("user_id IS NOT NULL"),
        ),
        {"comment": "产品行为埋点事件表（支持批量上报与留存分析）"},
    )

    id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
        comment="自增流水主键",
    )
    user_id: Mapped[UUID | None] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True,
        comment="用户 ID（账号注销后置空匿名化）",
    )
    name: Mapped[str] = mapped_column(
        Text, nullable=False, comment="埋点事件名称（<=100 字，如 trip_reopen）"
    )
    props: Mapped[dict[str, Any]] = mapped_column(
        JSONB,
        nullable=False,
        server_default=text("'{}'::jsonb"),
        comment="事件附加属性 JSONB（严禁含用户原话与令牌）",
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        comment="服务端入库时间（UTC）",
    )
