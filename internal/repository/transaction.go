package repository

import (
	"context"
	"fmt"
	"strings"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pratyush0325/expense-tracker/internal/model"
)

type TransactionRepo struct {
	pool *pgxpool.Pool
}

func NewTransactionRepo(pool *pgxpool.Pool) *TransactionRepo {
	return &TransactionRepo{pool: pool}
}

func (r *TransactionRepo) Create(ctx context.Context, t *model.Transaction) error {
	err := r.pool.QueryRow(ctx,
		`INSERT INTO transactions (user_id, amount, merchant, category, payment_method, timestamp, group_id, is_verified, source, raw_input)
		 VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
		 RETURNING id, created_at`,
		t.UserID, t.Amount, t.Merchant, t.Category, t.PaymentMethod, t.Timestamp, t.GroupID, t.IsVerified, t.Source, t.RawInput,
	).Scan(&t.ID, &t.CreatedAt)
	if err != nil {
		return fmt.Errorf("create transaction: %w", err)
	}
	return nil
}

func (r *TransactionRepo) GetByID(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*model.Transaction, error) {
	t := &model.Transaction{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, user_id, amount, merchant, category, payment_method, timestamp, group_id, is_verified, source, raw_input, created_at
		 FROM transactions WHERE id = $1 AND user_id = $2`, id, userID,
	).Scan(&t.ID, &t.UserID, &t.Amount, &t.Merchant, &t.Category, &t.PaymentMethod, &t.Timestamp, &t.GroupID, &t.IsVerified, &t.Source, &t.RawInput, &t.CreatedAt)
	if err != nil {
		return nil, fmt.Errorf("get transaction: %w", err)
	}
	return t, nil
}

type ListFilter struct {
	Category *string
	Source   *string
	Limit    int
	Offset   int
}

func (r *TransactionRepo) ListByUser(ctx context.Context, userID uuid.UUID, f ListFilter) ([]model.Transaction, error) {
	var conditions []string
	var args []any
	argIdx := 1

	conditions = append(conditions, fmt.Sprintf("user_id = $%d", argIdx))
	args = append(args, userID)
	argIdx++

	if f.Category != nil {
		conditions = append(conditions, fmt.Sprintf("category = $%d", argIdx))
		args = append(args, *f.Category)
		argIdx++
	}

	if f.Source != nil {
		conditions = append(conditions, fmt.Sprintf("source = $%d", argIdx))
		args = append(args, *f.Source)
		argIdx++
	}

	if f.Limit == 0 {
		f.Limit = 50
	}

	query := fmt.Sprintf(
		`SELECT id, user_id, amount, merchant, category, payment_method, timestamp, group_id, is_verified, source, raw_input, created_at
		 FROM transactions WHERE %s ORDER BY timestamp DESC LIMIT $%d OFFSET $%d`,
		strings.Join(conditions, " AND "), argIdx, argIdx+1,
	)
	args = append(args, f.Limit, f.Offset)

	rows, err := r.pool.Query(ctx, query, args...)
	if err != nil {
		return nil, fmt.Errorf("list transactions: %w", err)
	}
	defer rows.Close()

	var txns []model.Transaction
	for rows.Next() {
		var t model.Transaction
		if err := rows.Scan(&t.ID, &t.UserID, &t.Amount, &t.Merchant, &t.Category, &t.PaymentMethod, &t.Timestamp, &t.GroupID, &t.IsVerified, &t.Source, &t.RawInput, &t.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan transaction: %w", err)
		}
		txns = append(txns, t)
	}

	return txns, nil
}

func (r *TransactionRepo) Update(ctx context.Context, t *model.Transaction) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE transactions SET amount=$1, merchant=$2, category=$3, payment_method=$4, timestamp=$5, group_id=$6, is_verified=$7, source=$8
		 WHERE id=$9 AND user_id=$10`,
		t.Amount, t.Merchant, t.Category, t.PaymentMethod, t.Timestamp, t.GroupID, t.IsVerified, t.Source, t.ID, t.UserID,
	)
	if err != nil {
		return fmt.Errorf("update transaction: %w", err)
	}
	return nil
}

func (r *TransactionRepo) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	_, err := r.pool.Exec(ctx, `DELETE FROM transactions WHERE id = $1 AND user_id = $2`, id, userID)
	if err != nil {
		return fmt.Errorf("delete transaction: %w", err)
	}
	return nil
}

func (r *TransactionRepo) DeleteAll(ctx context.Context, userID uuid.UUID) (int64, error) {
	result, err := r.pool.Exec(ctx, `DELETE FROM transactions WHERE user_id = $1`, userID)
	if err != nil {
		return 0, fmt.Errorf("delete all transactions: %w", err)
	}
	return result.RowsAffected(), nil
}

func (r *TransactionRepo) ListUngrouped(ctx context.Context, userID uuid.UUID, limit int) ([]model.Transaction, error) {
	if limit <= 0 {
		limit = 200
	}

	rows, err := r.pool.Query(ctx,
		`SELECT id, user_id, amount, merchant, category, payment_method, timestamp, group_id, is_verified, source, raw_input, created_at
		 FROM transactions WHERE user_id = $1 AND group_id IS NULL ORDER BY timestamp DESC LIMIT $2`,
		userID, limit,
	)
	if err != nil {
		return nil, fmt.Errorf("list ungrouped transactions: %w", err)
	}
	defer rows.Close()

	var txns []model.Transaction
	for rows.Next() {
		var t model.Transaction
		if err := rows.Scan(&t.ID, &t.UserID, &t.Amount, &t.Merchant, &t.Category, &t.PaymentMethod, &t.Timestamp, &t.GroupID, &t.IsVerified, &t.Source, &t.RawInput, &t.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan transaction: %w", err)
		}
		txns = append(txns, t)
	}

	return txns, nil
}

func (r *TransactionRepo) AssignGroupBatch(ctx context.Context, userID uuid.UUID, groupID uuid.UUID, txnIDs []uuid.UUID) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE transactions SET group_id = $1 WHERE user_id = $2 AND id = ANY($3)`,
		groupID, userID, txnIDs,
	)
	if err != nil {
		return fmt.Errorf("batch assign group: %w", err)
	}
	return nil
}
