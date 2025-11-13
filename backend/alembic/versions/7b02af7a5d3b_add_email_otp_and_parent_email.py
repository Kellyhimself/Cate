"""add email otp table and parent email updates

Revision ID: 7b02af7a5d3b
Revises: 351a3cf00f7c
Create Date: 2025-11-12 21:15:00.000000
"""
from __future__ import annotations

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = "7b02af7a5d3b"
down_revision = "351a3cf00f7c"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("parent", sa.Column("email", sa.String(length=255), nullable=True))
    op.alter_column(
        "parent",
        "phone_number",
        existing_type=sa.String(length=20),
        nullable=True,
    )
    op.create_index(op.f("ix_parent_email"), "parent", ["email"], unique=False)
    op.create_unique_constraint("uq_parent_email", "parent", ["email"])

    op.create_table(
        "email_otps",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("email", sa.String(length=255), nullable=False),
        sa.Column("code_hash", sa.String(length=128), nullable=False),
        sa.Column("salt", sa.String(length=32), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "consumed",
            sa.Boolean(),
            nullable=False,
            server_default=sa.false(),
        ),
        sa.Column(
            "attempts",
            sa.Integer(),
            nullable=False,
            server_default="0",
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP"),
        ),
        sa.Column("consumed_at", sa.DateTime(timezone=True), nullable=True),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_email_otps_email"), "email_otps", ["email"], unique=False)


def downgrade() -> None:
    op.drop_index(op.f("ix_email_otps_email"), table_name="email_otps")
    op.drop_table("email_otps")

    op.drop_constraint("uq_parent_email", "parent", type_="unique")
    op.drop_index(op.f("ix_parent_email"), table_name="parent")
    op.alter_column(
        "parent",
        "phone_number",
        existing_type=sa.String(length=20),
        nullable=False,
    )
    op.drop_column("parent", "email")

