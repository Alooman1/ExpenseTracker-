package service

import (
	"context"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/model"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

type NudgeService struct {
	nudges *repository.NudgeRepo
	users  *repository.UserRepo
}

func NewNudgeService(nudges *repository.NudgeRepo, users *repository.UserRepo) *NudgeService {
	return &NudgeService{nudges: nudges, users: users}
}

type NudgeCheckResult struct {
	Triggered bool         `json:"triggered"`
	Nudge     *model.Nudge `json:"nudge,omitempty"`
}

func (s *NudgeService) CheckLateNight(ctx context.Context, userID uuid.UUID, txnTime time.Time) (*NudgeCheckResult, error) {
	hour := txnTime.Hour()
	if hour >= 23 || hour < 5 {
		n := &model.Nudge{
			UserID:  userID,
			Type:    "late_night",
			Message: fmt.Sprintf("Late-night purchase detected at %s. Sleep on it — you might not need this tomorrow.", txnTime.Format("3:04 PM")),
		}
		if err := s.nudges.Create(ctx, n); err != nil {
			return nil, err
		}
		return &NudgeCheckResult{Triggered: true, Nudge: n}, nil
	}
	return &NudgeCheckResult{Triggered: false}, nil
}

func (s *NudgeService) alreadyNudged(ctx context.Context, userID uuid.UUID, nudgeType string) bool {
	exists, _ := s.nudges.ExistsThisMonth(ctx, userID, nudgeType)
	return exists
}

func (s *NudgeService) CheckOverspend(ctx context.Context, userID uuid.UUID) (*NudgeCheckResult, error) {
	if s.alreadyNudged(ctx, userID, "overspend") {
		return &NudgeCheckResult{Triggered: false}, nil
	}

	user, err := s.users.GetByID(ctx, userID)
	if err != nil || user.MonthlyIncome == nil || *user.MonthlyIncome <= 0 {
		return &NudgeCheckResult{Triggered: false}, nil
	}

	monthlySpend, err := s.nudges.GetMonthlySpend(ctx, userID)
	if err != nil {
		return nil, err
	}

	now := time.Now()
	daysInMonth := float64(daysIn(now.Month(), now.Year()))
	dayOfMonth := float64(now.Day())
	expectedSpendRate := dayOfMonth / daysInMonth
	actualSpendRate := monthlySpend / *user.MonthlyIncome

	if actualSpendRate > expectedSpendRate+0.1 {
		pct := int(actualSpendRate * 100)
		n := &model.Nudge{
			UserID:  userID,
			Type:    "overspend",
			Message: fmt.Sprintf("You've spent %d%% of your income but the month is only %.0f%% through. Consider slowing down.", pct, expectedSpendRate*100),
		}
		if err := s.nudges.Create(ctx, n); err != nil {
			return nil, err
		}
		return &NudgeCheckResult{Triggered: true, Nudge: n}, nil
	}
	return &NudgeCheckResult{Triggered: false}, nil
}

func (s *NudgeService) CheckCategorySpike(ctx context.Context, userID uuid.UUID, category string, amount float64) (*NudgeCheckResult, error) {
	if s.alreadyNudged(ctx, userID, "category_spike") {
		return &NudgeCheckResult{Triggered: false}, nil
	}

	catSpend, err := s.nudges.GetCategorySpend(ctx, userID, category)
	if err != nil {
		return nil, err
	}

	user, err := s.users.GetByID(ctx, userID)
	if err != nil || user.MonthlyIncome == nil || *user.MonthlyIncome <= 0 {
		return &NudgeCheckResult{Triggered: false}, nil
	}

	threshold := *user.MonthlyIncome * 0.3
	if catSpend+amount > threshold {
		n := &model.Nudge{
			UserID:  userID,
			Type:    "category_spike",
			Message: fmt.Sprintf("Your '%s' spending is over 30%% of your income this month (₹%.0f). Worth reviewing?", category, catSpend+amount),
		}
		if err := s.nudges.Create(ctx, n); err != nil {
			return nil, err
		}
		return &NudgeCheckResult{Triggered: true, Nudge: n}, nil
	}
	return &NudgeCheckResult{Triggered: false}, nil
}

func (s *NudgeService) List(ctx context.Context, userID uuid.UUID, limit int) ([]model.Nudge, error) {
	return s.nudges.ListByUser(ctx, userID, limit)
}

func (s *NudgeService) Acknowledge(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	return s.nudges.Acknowledge(ctx, id, userID)
}

func daysIn(m time.Month, year int) int {
	return time.Date(year, m+1, 0, 0, 0, 0, 0, time.UTC).Day()
}
