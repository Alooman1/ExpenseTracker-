package repository

import (
	"context"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pratyush0325/expense-tracker/internal/model"
)

type NudgeRepo struct {
	pool *pgxpool.Pool
}

func NewNudgeRepo(pool *pgxpool.Pool) *NudgeRepo {
	return &NudgeRepo{pool: pool}
}

func (r *NudgeRepo) Create(ctx context.Context, n *model.Nudge) error {
	err := r.pool.QueryRow(ctx,
		`INSERT INTO nudges (user_id, type, message)
		 VALUES ($1, $2, $3)
		 RETURNING id, created_at`,
		n.UserID, n.Type, n.Message,
	).Scan(&n.ID, &n.CreatedAt)
	if err != nil {
		return fmt.Errorf("create nudge: %w", err)
	}
	return nil
}

func (r *NudgeRepo) ListByUser(ctx context.Context, userID uuid.UUID, limit int) ([]model.Nudge, error) {
	if limit <= 0 {
		limit = 20
	}
	rows, err := r.pool.Query(ctx,
		`SELECT id, user_id, type, message, acknowledged_at, created_at
		 FROM nudges WHERE user_id = $1 ORDER BY created_at DESC LIMIT $2`, userID, limit,
	)
	if err != nil {
		return nil, fmt.Errorf("list nudges: %w", err)
	}
	defer rows.Close()

	var nudges []model.Nudge
	for rows.Next() {
		var n model.Nudge
		if err := rows.Scan(&n.ID, &n.UserID, &n.Type, &n.Message, &n.AcknowledgedAt, &n.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan nudge: %w", err)
		}
		nudges = append(nudges, n)
	}
	return nudges, nil
}

func (r *NudgeRepo) Acknowledge(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE nudges SET acknowledged_at = $1 WHERE id = $2 AND user_id = $3`,
		time.Now(), id, userID,
	)
	if err != nil {
		return fmt.Errorf("acknowledge nudge: %w", err)
	}
	return nil
}

func (r *NudgeRepo) ExistsThisMonth(ctx context.Context, userID uuid.UUID, nudgeType string) (bool, error) {
	var exists bool
	err := r.pool.QueryRow(ctx,
		`SELECT EXISTS(SELECT 1 FROM nudges WHERE user_id = $1 AND type = $2 AND created_at >= date_trunc('month', now()) AND acknowledged_at IS NULL)`,
		userID, nudgeType,
	).Scan(&exists)
	if err != nil {
		return false, fmt.Errorf("check nudge exists: %w", err)
	}
	return exists, nil
}

func (r *NudgeRepo) GetMonthlySpend(ctx context.Context, userID uuid.UUID) (float64, error) {
	var total float64
	err := r.pool.QueryRow(ctx,
		`SELECT COALESCE(SUM(amount), 0) FROM transactions
		 WHERE user_id = $1 AND timestamp >= date_trunc('month', now())`, userID,
	).Scan(&total)
	if err != nil {
		return 0, fmt.Errorf("get monthly spend: %w", err)
	}
	return total, nil
}

func (r *NudgeRepo) GetCategorySpend(ctx context.Context, userID uuid.UUID, category string) (float64, error) {
	var total float64
	err := r.pool.QueryRow(ctx,
		`SELECT COALESCE(SUM(amount), 0) FROM transactions
		 WHERE user_id = $1 AND category = $2 AND timestamp >= date_trunc('month', now())`,
		userID, category,
	).Scan(&total)
	if err != nil {
		return 0, fmt.Errorf("get category spend: %w", err)
	}
	return total, nil
}
