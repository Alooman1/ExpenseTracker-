package repository

import (
	"context"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pratyush0325/expense-tracker/internal/model"
)

type UserRepo struct {
	pool *pgxpool.Pool
}

func NewUserRepo(pool *pgxpool.Pool) *UserRepo {
	return &UserRepo{pool: pool}
}

func (r *UserRepo) Create(ctx context.Context, u *model.User) error {
	err := r.pool.QueryRow(ctx,
		`INSERT INTO users (name, email, password_hash, google_id, monthly_income, preference_settings)
		 VALUES ($1, $2, $3, $4, $5, $6)
		 RETURNING id, created_at, updated_at`,
		u.Name, u.Email, u.PasswordHash, u.GoogleID, u.MonthlyIncome, u.PreferenceSettings,
	).Scan(&u.ID, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		return fmt.Errorf("create user: %w", err)
	}
	return nil
}

func (r *UserRepo) GetByID(ctx context.Context, id uuid.UUID) (*model.User, error) {
	u := &model.User{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, name, email, password_hash, google_id, monthly_income, preference_settings, created_at, updated_at
		 FROM users WHERE id = $1`, id,
	).Scan(&u.ID, &u.Name, &u.Email, &u.PasswordHash, &u.GoogleID, &u.MonthlyIncome, &u.PreferenceSettings, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		return nil, fmt.Errorf("get user by id: %w", err)
	}
	return u, nil
}

func (r *UserRepo) GetByEmail(ctx context.Context, email string) (*model.User, error) {
	u := &model.User{}
	err := r.pool.QueryRow(ctx,
		`SELECT id, name, email, password_hash, google_id, monthly_income, preference_settings, created_at, updated_at
		 FROM users WHERE email = $1`, email,
	).Scan(&u.ID, &u.Name, &u.Email, &u.PasswordHash, &u.GoogleID, &u.MonthlyIncome, &u.PreferenceSettings, &u.CreatedAt, &u.UpdatedAt)
	if err != nil {
		return nil, fmt.Errorf("get user by email: %w", err)
	}
	return u, nil
}

func (r *UserRepo) LinkGoogleID(ctx context.Context, id uuid.UUID, googleID string) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE users SET google_id = $1, updated_at = now() WHERE id = $2`,
		googleID, id,
	)
	if err != nil {
		return fmt.Errorf("link google id: %w", err)
	}
	return nil
}

func (r *UserRepo) UpdatePassword(ctx context.Context, id uuid.UUID, passwordHash string) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE users SET password_hash = $1, updated_at = now() WHERE id = $2`,
		passwordHash, id,
	)
	if err != nil {
		return fmt.Errorf("update password: %w", err)
	}
	return nil
}

func (r *UserRepo) UpdateIncome(ctx context.Context, id uuid.UUID, income float64) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE users SET monthly_income = $1, updated_at = now() WHERE id = $2`,
		income, id,
	)
	if err != nil {
		return fmt.Errorf("update income: %w", err)
	}
	return nil
}

func (r *UserRepo) UpdatePreferences(ctx context.Context, id uuid.UUID, prefs map[string]any) error {
	_, err := r.pool.Exec(ctx,
		`UPDATE users SET preference_settings = preference_settings || $1::jsonb, updated_at = now() WHERE id = $2`,
		prefs, id,
	)
	if err != nil {
		return fmt.Errorf("update preferences: %w", err)
	}
	return nil
}
