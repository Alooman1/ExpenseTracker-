package service

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/model"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

var ErrTransactionNotFound = errors.New("transaction not found")

type TransactionService struct {
	txns   *repository.TransactionRepo
	nudges *NudgeService
	groups *repository.SpendingGroupRepo
}

func NewTransactionService(txns *repository.TransactionRepo, nudges *NudgeService, groups *repository.SpendingGroupRepo) *TransactionService {
	return &TransactionService{txns: txns, nudges: nudges, groups: groups}
}

type CreateTransactionRequest struct {
	Amount        float64    `json:"amount"`
	Merchant      *string    `json:"merchant,omitempty"`
	Category      *string    `json:"category,omitempty"`
	PaymentMethod *string    `json:"payment_method,omitempty"`
	Timestamp     *time.Time `json:"timestamp,omitempty"`
	GroupID       *uuid.UUID `json:"group_id,omitempty"`
	SetGroupID    bool       `json:"set_group_id,omitempty"`
	Source        string     `json:"source"`
	RawInput      *string    `json:"raw_input,omitempty"`
}

func (s *TransactionService) Create(ctx context.Context, userID uuid.UUID, req CreateTransactionRequest) (*model.Transaction, error) {
	ts := time.Now()
	if req.Timestamp != nil {
		ts = *req.Timestamp
	}
	if req.Source == "" {
		req.Source = "manual"
	}

	txn := &model.Transaction{
		UserID:        userID,
		Amount:        req.Amount,
		Merchant:      req.Merchant,
		Category:      req.Category,
		PaymentMethod: req.PaymentMethod,
		Timestamp:     ts,
		GroupID:       req.GroupID,
		Source:        req.Source,
		RawInput:      req.RawInput,
	}

	if err := s.txns.Create(ctx, txn); err != nil {
		return nil, err
	}

	if s.nudges != nil {
		s.nudges.CheckLateNight(ctx, userID, txn.Timestamp)
		if txn.Category != nil {
			s.nudges.CheckCategorySpike(ctx, userID, *txn.Category, txn.Amount)
		}
		s.nudges.CheckOverspend(ctx, userID)
	}

	s.recalcGroup(ctx, txn.GroupID)

	return txn, nil
}

func (s *TransactionService) Get(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*model.Transaction, error) {
	return s.txns.GetByID(ctx, id, userID)
}

func (s *TransactionService) List(ctx context.Context, userID uuid.UUID, f repository.ListFilter) ([]model.Transaction, error) {
	return s.txns.ListByUser(ctx, userID, f)
}

func (s *TransactionService) Update(ctx context.Context, id uuid.UUID, userID uuid.UUID, req CreateTransactionRequest) (*model.Transaction, error) {
	txn, err := s.txns.GetByID(ctx, id, userID)
	if err != nil {
		return nil, ErrTransactionNotFound
	}

	oldGroupID := txn.GroupID

	txn.Amount = req.Amount
	txn.Merchant = req.Merchant
	txn.Category = req.Category
	txn.PaymentMethod = req.PaymentMethod
	if req.Timestamp != nil {
		txn.Timestamp = *req.Timestamp
	}
	if req.GroupID != nil || req.SetGroupID {
		txn.GroupID = req.GroupID
	}
	if req.Source != "" {
		txn.Source = req.Source
	}

	if err := s.txns.Update(ctx, txn); err != nil {
		return nil, err
	}

	s.recalcGroup(ctx, oldGroupID)
	s.recalcGroup(ctx, txn.GroupID)

	return txn, nil
}

func (s *TransactionService) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	txn, err := s.txns.GetByID(ctx, id, userID)
	if err != nil {
		return err
	}
	if err := s.txns.Delete(ctx, id, userID); err != nil {
		return err
	}
	s.recalcGroup(ctx, txn.GroupID)
	return nil
}

func (s *TransactionService) DeleteAll(ctx context.Context, userID uuid.UUID) (int64, error) {
	return s.txns.DeleteAll(ctx, userID)
}

func (s *TransactionService) BatchAssignGroup(ctx context.Context, userID uuid.UUID, groupName, purpose string, txnIDs []uuid.UUID) (*model.SpendingGroup, error) {
	purposePtr := &purpose
	if purpose == "" {
		purposePtr = nil
	}

	g := &model.SpendingGroup{
		UserID:    userID,
		GroupName: groupName,
		Purpose:   purposePtr,
	}
	if err := s.groups.Create(ctx, g); err != nil {
		return nil, fmt.Errorf("create group: %w", err)
	}

	if err := s.txns.AssignGroupBatch(ctx, userID, g.ID, txnIDs); err != nil {
		return nil, fmt.Errorf("assign transactions to group: %w", err)
	}

	if err := s.groups.RecalcTotal(ctx, g.ID); err != nil {
		return nil, fmt.Errorf("recalc group total: %w", err)
	}

	// Re-fetch to get updated total.
	updated, err := s.groups.GetByID(ctx, g.ID, userID)
	if err != nil {
		return nil, fmt.Errorf("get updated group: %w", err)
	}
	return updated, nil
}

func (s *TransactionService) recalcGroup(ctx context.Context, groupID *uuid.UUID) {
	if s.groups != nil && groupID != nil {
		s.groups.RecalcTotal(ctx, *groupID)
	}
}
