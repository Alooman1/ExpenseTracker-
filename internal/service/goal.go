package service

import (
	"context"
	"math"
	"time"

	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/model"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

type GoalService struct {
	goals *repository.GoalRepo
}

func NewGoalService(goals *repository.GoalRepo) *GoalService {
	return &GoalService{goals: goals}
}

type CreateGoalRequest struct {
	Label        string     `json:"label"`
	TargetAmount float64    `json:"target_amount"`
	Deadline     *time.Time `json:"deadline,omitempty"`
}

type UpdateGoalRequest struct {
	Label         *string    `json:"label,omitempty"`
	TargetAmount  *float64   `json:"target_amount,omitempty"`
	CurrentAmount *float64   `json:"current_amount,omitempty"`
	Deadline      *time.Time `json:"deadline,omitempty"`
	Status        *string    `json:"status,omitempty"`
}

type GoalResponse struct {
	model.Goal
	Progress       float64  `json:"progress_pct"`
	ETADays        *int     `json:"eta_days,omitempty"`
	MilestoneHit   *string  `json:"milestone_hit,omitempty"`
}

func (s *GoalService) Create(ctx context.Context, userID uuid.UUID, req CreateGoalRequest) (*GoalResponse, error) {
	g := &model.Goal{
		UserID:       userID,
		Label:        req.Label,
		TargetAmount: req.TargetAmount,
		Deadline:     req.Deadline,
		Status:       "active",
	}
	if err := s.goals.Create(ctx, g); err != nil {
		return nil, err
	}
	return s.toResponse(g), nil
}

func (s *GoalService) Get(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*GoalResponse, error) {
	g, err := s.goals.GetByID(ctx, id, userID)
	if err != nil {
		return nil, err
	}
	return s.toResponse(g), nil
}

func (s *GoalService) List(ctx context.Context, userID uuid.UUID, status *string) ([]GoalResponse, error) {
	goals, err := s.goals.ListByUser(ctx, userID, status)
	if err != nil {
		return nil, err
	}
	resp := make([]GoalResponse, len(goals))
	for i := range goals {
		resp[i] = *s.toResponse(&goals[i])
	}
	return resp, nil
}

func (s *GoalService) Update(ctx context.Context, id uuid.UUID, userID uuid.UUID, req UpdateGoalRequest) (*GoalResponse, error) {
	g, err := s.goals.GetByID(ctx, id, userID)
	if err != nil {
		return nil, err
	}

	if req.Label != nil {
		g.Label = *req.Label
	}
	if req.TargetAmount != nil {
		g.TargetAmount = *req.TargetAmount
	}
	if req.CurrentAmount != nil {
		g.CurrentAmount = *req.CurrentAmount
	}
	if req.Deadline != nil {
		g.Deadline = req.Deadline
	}
	if req.Status != nil {
		g.Status = *req.Status
	}

	if g.CurrentAmount >= g.TargetAmount && g.Status == "active" {
		g.Status = "completed"
	}

	if err := s.goals.Update(ctx, g); err != nil {
		return nil, err
	}

	return s.toResponse(g), nil
}

func (s *GoalService) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	return s.goals.Delete(ctx, id, userID)
}

func (s *GoalService) toResponse(g *model.Goal) *GoalResponse {
	resp := &GoalResponse{Goal: *g}

	if g.TargetAmount > 0 {
		resp.Progress = math.Min((g.CurrentAmount/g.TargetAmount)*100, 100)
	}

	if g.CurrentAmount > 0 && g.CurrentAmount < g.TargetAmount {
		daysSinceStart := time.Since(g.CreatedAt).Hours() / 24
		if daysSinceStart > 0 {
			dailyRate := g.CurrentAmount / daysSinceStart
			remaining := g.TargetAmount - g.CurrentAmount
			eta := int(math.Ceil(remaining / dailyRate))
			resp.ETADays = &eta
		}
	}

	resp.MilestoneHit = checkMilestone(resp.Progress)

	return resp
}

func checkMilestone(pct float64) *string {
	var m string
	switch {
	case pct >= 100:
		m = "100%"
	case pct >= 75:
		m = "75%"
	case pct >= 50:
		m = "50%"
	case pct >= 25:
		m = "25%"
	default:
		return nil
	}
	return &m
}
