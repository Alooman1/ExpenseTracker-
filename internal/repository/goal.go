package repository

import (
	"context"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pratyush0325/expense-tracker/internal/model"
)

type GoalRepo struct {
	pool *pgxpool.Pool
}

func NewGoalRepo(pool *pgxpool.Pool) *GoalRepo {
	return &GoalRepo{pool: pool}
}

func (r *GoalRepo) Create(ctx context.Context, g *model.Goal) error {
	err := r.pool.QueryRow(ctx,
		`INSERT INTO goals (user_id, label, target_amount, current_amount, deadline, status)
		 VALUES ($1, $2, $3, $4, $5, $6)
		 RETURNING id, created_at`,
		g.UserID, g.Label, g.TargetAmount, g.CurrentAmount, g.Deadline, g.Status,
	).Scan(&g.ID, &g.CreatedAt)
	if err != nil {
		return fmt.Errorf("create goal: %w", err)
	}
	return nil
}

func (r *GoalRepo) GetByID(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*model.Goal, error) {
	g := &model.Goal{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, user_id, label, target_amount, current_amount, deadline, status, created_at
		 FROM goals WHERE id = $1 AND user_id = $2`, id, userID,
	).Scan(&g.ID, &g.UserID, &g.Label, &g.TargetAmount, &g.CurrentAmount, &g.Deadline, &g.Status, &g.CreatedAt)
	if err != nil {
		return nil, fmt.Errorf("get goal: %w", err)
	}
	return g, nil
}

func (r *GoalRepo) ListByUser(ctx context.Context, userID uuid.UUID, status *string) ([]model.Goal, error) {
	query := `SELECT id, user_id, label, target_amount, current_amount, deadline, status, created_at
		 FROM goals WHERE user_id = $1`
	var args []any
	args = append(args, userID)

	if status != nil {
		query += " AND status = $2"
		args = append(args, *status)
	}
	query += " ORDER BY created_at DESC"

	rows, err := r.pool.Query(ctx, query, args...)
	if err != nil {
		return nil, fmt.Errorf("list goals: %w", err)
	}
	defer rows.Close()

	var goals []model.Goal
	for rows.Next() {
		var g model.Goal
		if err := rows.Scan(&g.ID, &g.UserID, &g.Label, &g.TargetAmount, &g.CurrentAmount, &g.Deadline, &g.Status, &g.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan goal: %w", err)
		}
		goals = append(goals, g)
	}
	return goals, nil
}

func (r *GoalRepo) Update(ctx context.Context, g *model.Goal) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE goals SET label=$1, target_amount=$2, current_amount=$3, deadline=$4, status=$5
		 WHERE id=$6 AND user_id=$7`,
		g.Label, g.TargetAmount, g.CurrentAmount, g.Deadline, g.Status, g.ID, g.UserID,
	)
	if err != nil {
		return fmt.Errorf("update goal: %w", err)
	}
	return nil
}

func (r *GoalRepo) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	_, err := r.pool.Exec(ctx, `DELETE FROM goals WHERE id = $1 AND user_id = $2`, id, userID)
	if err != nil {
		return fmt.Errorf("delete goal: %w", err)
	}
	return nil
}
