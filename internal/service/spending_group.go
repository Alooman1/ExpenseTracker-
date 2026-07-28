package service

import (
	"context"

	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/model"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

type SpendingGroupService struct {
	groups *repository.SpendingGroupRepo
}

func NewSpendingGroupService(groups *repository.SpendingGroupRepo) *SpendingGroupService {
	return &SpendingGroupService{groups: groups}
}

type CreateGroupRequest struct {
	GroupName string  `json:"group_name"`
	Purpose   *string `json:"purpose,omitempty"`
}

func (s *SpendingGroupService) Create(ctx context.Context, userID uuid.UUID, req CreateGroupRequest) (*model.SpendingGroup, error) {
	g := &model.SpendingGroup{
		UserID:    userID,
		GroupName: req.GroupName,
		Purpose:   req.Purpose,
	}
	if err := s.groups.Create(ctx, g); err != nil {
		return nil, err
	}
	return g, nil
}

func (s *SpendingGroupService) Get(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*model.SpendingGroup, error) {
	return s.groups.GetByID(ctx, id, userID)
}

func (s *SpendingGroupService) List(ctx context.Context, userID uuid.UUID) ([]model.SpendingGroup, error) {
	return s.groups.ListByUser(ctx, userID)
}

func (s *SpendingGroupService) Update(ctx context.Context, id uuid.UUID, userID uuid.UUID, req CreateGroupRequest) (*model.SpendingGroup, error) {
	g, err := s.groups.GetByID(ctx, id, userID)
	if err != nil {
		return nil, err
	}
	g.GroupName = req.GroupName
	g.Purpose = req.Purpose
	if err := s.groups.Update(ctx, g); err != nil {
		return nil, err
	}
	return g, nil
}

func (s *SpendingGroupService) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	return s.groups.Delete(ctx, id, userID)
}
