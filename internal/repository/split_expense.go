package repository

import (
	"context"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pratyush0325/expense-tracker/internal/model"
)

type SplitExpenseRepo struct {
	pool *pgxpool.Pool
}

func NewSplitExpenseRepo(pool *pgxpool.Pool) *SplitExpenseRepo {
	return &SplitExpenseRepo{pool: pool}
}

func (r *SplitExpenseRepo) Create(ctx context.Context, s *model.SplitExpense) error {
	err := r.pool.QueryRow(ctx,
		`INSERT INTO split_expenses (transaction_id, participant_name, participant_contact, amount, status, share_token)
		 VALUES ($1, $2, $3, $4, $5, $6)
		 RETURNING id, created_at`,
		s.TransactionID, s.ParticipantName, s.ParticipantContact, s.Amount, s.Status, s.ShareToken,
	).Scan(&s.ID, &s.CreatedAt)
	if err != nil {
		return fmt.Errorf("create split expense: %w", err)
	}
	return nil
}

func (r *SplitExpenseRepo) ListByTransaction(ctx context.Context, transactionID uuid.UUID) ([]model.SplitExpense, error) {
	rows, err := r.pool.Query(ctx,
		`SELECT id, transaction_id, participant_name, participant_contact, amount, status, share_token, settled_at, created_at
		 FROM split_expenses WHERE transaction_id = $1 ORDER BY created_at`, transactionID,
	)
	if err != nil {
		return nil, fmt.Errorf("list split expenses: %w", err)
	}
	defer rows.Close()

	var splits []model.SplitExpense
	for rows.Next() {
		var s model.SplitExpense
		if err := rows.Scan(&s.ID, &s.TransactionID, &s.ParticipantName, &s.ParticipantContact, &s.Amount, &s.Status, &s.ShareToken, &s.SettledAt, &s.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan split expense: %w", err)
		}
		splits = append(splits, s)
	}
	return splits, nil
}

func (r *SplitExpenseRepo) GetByShareToken(ctx context.Context, token string) (*model.SplitExpense, error) {
	s := &model.SplitExpense{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, transaction_id, participant_name, participant_contact, amount, status, share_token, settled_at, created_at
		 FROM split_expenses WHERE share_token = $1`, token,
	).Scan(&s.ID, &s.TransactionID, &s.ParticipantName, &s.ParticipantContact, &s.Amount, &s.Status, &s.ShareToken, &s.SettledAt, &s.CreatedAt)
	if err != nil {
		return nil, fmt.Errorf("get by share token: %w", err)
	}
	return s, nil
}

func (r *SplitExpenseRepo) GetByID(ctx context.Context, id uuid.UUID) (*model.SplitExpense, error) {
	s := &model.SplitExpense{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, transaction_id, participant_name, participant_contact, amount, status, share_token, settled_at, created_at
		 FROM split_expenses WHERE id = $1`, id,
	).Scan(&s.ID, &s.TransactionID, &s.ParticipantName, &s.ParticipantContact, &s.Amount, &s.Status, &s.ShareToken, &s.SettledAt, &s.CreatedAt)
	if err != nil {
		return nil, fmt.Errorf("get split expense: %w", err)
	}
	return s, nil
}

func (r *SplitExpenseRepo) Settle(ctx context.Context, id uuid.UUID) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE split_expenses SET status = 'SETTLED', settled_at = $1 WHERE id = $2`,
		time.Now(), id,
	)
	if err != nil {
		return fmt.Errorf("settle split expense: %w", err)
	}
	return nil
}

func (r *SplitExpenseRepo) GetPendingByUser(ctx context.Context, userID uuid.UUID) ([]model.SplitExpense, error) {
	rows, err := r.pool.Query(ctx,
		`SELECT se.id, se.transaction_id, se.participant_name, se.participant_contact, se.amount, se.status, se.share_token, se.settled_at, se.created_at
		 FROM split_expenses se
		 JOIN transactions t ON t.id = se.transaction_id
		 WHERE t.user_id = $1 AND se.status = 'PENDING'
		 ORDER BY se.created_at DESC`, userID,
	)
	if err != nil {
		return nil, fmt.Errorf("get pending splits: %w", err)
	}
	defer rows.Close()

	var splits []model.SplitExpense
	for rows.Next() {
		var s model.SplitExpense
		if err := rows.Scan(&s.ID, &s.TransactionID, &s.ParticipantName, &s.ParticipantContact, &s.Amount, &s.Status, &s.ShareToken, &s.SettledAt, &s.CreatedAt); err != nil {
			return nil, fmt.Errorf("scan pending split: %w", err)
		}
		splits = append(splits, s)
	}
	return splits, nil
}
