package model

import (
	"time"

	"github.com/google/uuid"
)

type User struct {
	ID                 uuid.UUID         `json:"id" db:"id"`
	Name               string            `json:"name" db:"name"`
	Email              string            `json:"email" db:"email"`
	PasswordHash       *string           `json:"-" db:"password_hash"`
	GoogleID           *string           `json:"-" db:"google_id"`
	MonthlyIncome      *float64          `json:"monthly_income,omitempty" db:"monthly_income"`
	PreferenceSettings map[string]any    `json:"preference_settings" db:"preference_settings"`
	CreatedAt          time.Time         `json:"created_at" db:"created_at"`
	UpdatedAt          time.Time         `json:"updated_at" db:"updated_at"`
}

type Transaction struct {
	ID            uuid.UUID  `json:"id" db:"id"`
	UserID        uuid.UUID  `json:"user_id" db:"user_id"`
	Amount        float64    `json:"amount" db:"amount"`
	Merchant      *string    `json:"merchant,omitempty" db:"merchant"`
	Category      *string    `json:"category,omitempty" db:"category"`
	PaymentMethod *string    `json:"payment_method,omitempty" db:"payment_method"`
	Timestamp     time.Time  `json:"timestamp" db:"timestamp"`
	GroupID       *uuid.UUID `json:"group_id,omitempty" db:"group_id"`
	IsVerified    bool       `json:"is_verified" db:"is_verified"`
	Source        string     `json:"source" db:"source"`
	RawInput      *string    `json:"raw_input,omitempty" db:"raw_input"`
	CreatedAt     time.Time  `json:"created_at" db:"created_at"`
}

type SpendingGroup struct {
	ID          uuid.UUID `json:"id" db:"id"`
	UserID      uuid.UUID `json:"user_id" db:"user_id"`
	GroupName   string    `json:"group_name" db:"group_name"`
	Purpose     *string   `json:"purpose,omitempty" db:"purpose"`
	TotalAmount float64   `json:"total_amount" db:"total_amount"`
	CreatedAt   time.Time `json:"created_at" db:"created_at"`
}

type Goal struct {
	ID            uuid.UUID  `json:"id" db:"id"`
	UserID        uuid.UUID  `json:"user_id" db:"user_id"`
	Label         string     `json:"label" db:"label"`
	TargetAmount  float64    `json:"target_amount" db:"target_amount"`
	CurrentAmount float64    `json:"current_amount" db:"current_amount"`
	Deadline      *time.Time `json:"deadline,omitempty" db:"deadline"`
	Status        string     `json:"status" db:"status"`
	CreatedAt     time.Time  `json:"created_at" db:"created_at"`
}

type Nudge struct {
	ID             uuid.UUID  `json:"id" db:"id"`
	UserID         uuid.UUID  `json:"user_id" db:"user_id"`
	Type           string     `json:"type" db:"type"`
	Message        string     `json:"message" db:"message"`
	AcknowledgedAt *time.Time `json:"acknowledged_at,omitempty" db:"acknowledged_at"`
	CreatedAt      time.Time  `json:"created_at" db:"created_at"`
}

type SplitExpense struct {
	ID                 uuid.UUID  `json:"id" db:"id"`
	TransactionID      uuid.UUID  `json:"transaction_id" db:"transaction_id"`
	ParticipantName    string     `json:"participant_name" db:"participant_name"`
	ParticipantContact *string    `json:"participant_contact,omitempty" db:"participant_contact"`
	Amount             float64    `json:"amount" db:"amount"`
	Status             string     `json:"status" db:"status"`
	ShareToken         *string    `json:"share_token,omitempty" db:"share_token"`
	SettledAt          *time.Time `json:"settled_at,omitempty" db:"settled_at"`
	CreatedAt          time.Time  `json:"created_at" db:"created_at"`
}
