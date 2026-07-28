package repository

import (
	"context"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type PasswordResetRepo struct {
	pool *pgxpool.Pool
}

func NewPasswordResetRepo(pool *pgxpool.Pool) *PasswordResetRepo {
	return &PasswordResetRepo{pool: pool}
}

// Create stores a new reset code (hashed) and invalidates any prior unused codes
// for the same user so only the latest one is valid.
func (r *PasswordResetRepo) Create(ctx context.Context, userID uuid.UUID, codeHash string, expiresAt time.Time) error {
	tx, err := r.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin reset code tx: %w", err)
	}
	defer tx.Rollback(ctx)

	if _, err := tx.Exec(ctx,
		`UPDATE password_reset_codes SET used_at = now()
		 WHERE user_id = $1 AND used_at IS NULL`, userID,
	); err != nil {
		return fmt.Errorf("invalidate old reset codes: %w", err)
	}

	if _, err := tx.Exec(ctx,
		`INSERT INTO password_reset_codes (user_id, code_hash, expires_at)
		 VALUES ($1, $2, $3)`, userID, codeHash, expiresAt,
	); err != nil {
		return fmt.Errorf("insert reset code: %w", err)
	}

	return tx.Commit(ctx)
}

// GetActive returns the hash of the latest unused, unexpired code for a user.
func (r *PasswordResetRepo) GetActive(ctx context.Context, userID uuid.UUID) (id uuid.UUID, codeHash string, err error) {
	err = r.pool.QueryRow(ctx,
		`SELECT id, code_hash FROM password_reset_codes
		 WHERE user_id = $1 AND used_at IS NULL AND expires_at > now()
		 ORDER BY created_at DESC LIMIT 1`, userID,
	).Scan(&id, &codeHash)
	if err != nil {
		if err == pgx.ErrNoRows {
			return uuid.Nil, "", err
		}
		return uuid.Nil, "", fmt.Errorf("get active reset code: %w", err)
	}
	return id, codeHash, nil
}

func (r *PasswordResetRepo) MarkUsed(ctx context.Context, id uuid.UUID) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE password_reset_codes SET used_at = now() WHERE id = $1`, id)
	if err != nil {
		return fmt.Errorf("mark reset code used: %w", err)
	}
	return nil
}
