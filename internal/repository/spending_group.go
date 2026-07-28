package repository

import (
	"context"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pratyush0325/expense-tracker/internal/model"
)

type SpendingGroupRepo struct {
	pool *pgxpool.Pool
}

func NewSpendingGroupRepo(pool *pgxpool.Pool) *SpendingGroupRepo {
	return &SpendingGroupRepo{pool: pool}
}

func (r *SpendingGroupRepo) Create(ctx context.Context, g *model.SpendingGroup) error {
	err := r.pool.QueryRow(ctx,
		`INSERT INTO spending_groups (user_id, group_name, purpose)
		 VALUES ($1, $2, $3)
		 RETURNING id, total_amount, created_at`,
		g.UserID, g.GroupName, g.Purpose,
	).Scan(&g.ID, &g.TotalAmount, &g.CreatedAt)
	if err != nil {
		return fmt.Errorf("create spending group: %w", err)
	}
	return nil
}

func (r *SpendingGroupRepo) GetByID(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*model.SpendingGroup, error) {
	g := &model.SpendingGroup{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, user_id, group_name, purpose, total_amount, created_at
		 FROM spending_groups WHERE id = $1 AND user_id = $2`, id, userID,
	).Scan(&g.ID, &g.UserID, &g.GroupName, &g.Purpose, &g.TotalAmount, &g.CreatedAt)
	if err != nil {
		return nil, fmt.Errorf("get spending group: %w", err)
	}
	return g, nil
}

func (r *SpendingGroupRepo) ListByUser(ctx context.Context, userID uuid.UUID) ([]model.SpendingGroup, error) {
	rows, err := r.pool.Query(ctx,
		`SELECT id, user_id, group_name, purpose, total_amount, created_at
		 FROM spending_groups WHERE user_id = $1 ORDER BY created_at DESC`, userID,
	)
	if err != nil {
		return nil, fmt.Errorf("list spending groups: %w", err)
	}
	defer rows.Close()

	var groups []model.SpendingGroup
	for rows.Next() {
		var g model.SpendingGroup
		if err := rows.Scan(&g.ID, &g.UserID, &g.GroupName, &g.Purpose, &g.TotalAmount, &g.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan spending group: %w", err)
		}
		groups = append(groups, g)
	}
	return groups, nil
}

func (r *SpendingGroupRepo) Update(ctx context.Context, g *model.SpendingGroup) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE spending_groups SET group_name=$1, purpose=$2 WHERE id=$3 AND user_id=$4`,
		g.GroupName, g.Purpose, g.ID, g.UserID,
	)
	if err != nil {
		return fmt.Errorf("update spending group: %w", err)
	}
	return nil
}

func (r *SpendingGroupRepo) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	_, err := r.pool.Exec(ctx, `DELETE FROM spending_groups WHERE id = $1 AND user_id = $2`, id, userID)
	if err != nil {
		return fmt.Errorf("delete spending group: %w", err)
	}
	return nil
}

func (r *SpendingGroupRepo) RecalcTotal(ctx context.Context, groupID uuid.UUID) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE spending_groups SET total_amount = COALESCE(
			(SELECT SUM(amount) FROM transactions WHERE group_id = $1), 0
		) WHERE id = $1`, groupID,
	)
	if err != nil {
		return fmt.Errorf("recalc group total: %w", err)
	}
	return nil
}
