package service

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"

	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/model"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

var ErrSplitNotFound = errors.New("split expense not found")

type SplitExpenseService struct {
	splits *repository.SplitExpenseRepo
	txns   *repository.TransactionRepo
}

func NewSplitExpenseService(splits *repository.SplitExpenseRepo, txns *repository.TransactionRepo) *SplitExpenseService {
	return &SplitExpenseService{splits: splits, txns: txns}
}

type SplitParticipant struct {
	Name    string  `json:"name"`
	Contact *string `json:"contact,omitempty"`
	Amount  float64 `json:"amount"`
}

type CreateSplitRequest struct {
	TransactionID uuid.UUID          `json:"transaction_id"`
	Participants  []SplitParticipant `json:"participants"`
}

type SplitResponse struct {
	model.SplitExpense
	ShareLink string `json:"share_link"`
}

func (s *SplitExpenseService) Create(ctx context.Context, userID uuid.UUID, req CreateSplitRequest) ([]SplitResponse, error) {
	if _, err := s.txns.GetByID(ctx, req.TransactionID, userID); err != nil {
		return nil, errors.New("transaction not found or not owned by user")
	}

	var results []SplitResponse
	for _, p := range req.Participants {
		token := generateShareToken()
		split := &model.SplitExpense{
			TransactionID:      req.TransactionID,
			ParticipantName:    p.Name,
			ParticipantContact: p.Contact,
			Amount:             p.Amount,
			Status:             "PENDING",
			ShareToken:         &token,
		}
		if err := s.splits.Create(ctx, split); err != nil {
			return nil, err
		}
		results = append(results, SplitResponse{
			SplitExpense: *split,
			ShareLink:    "/api/v1/splits/view/" + token,
		})
	}
	return results, nil
}

func (s *SplitExpenseService) ListByTransaction(ctx context.Context, userID uuid.UUID, txnID uuid.UUID) ([]SplitResponse, error) {
	if _, err := s.txns.GetByID(ctx, txnID, userID); err != nil {
		return nil, errors.New("transaction not found")
	}

	splits, err := s.splits.ListByTransaction(ctx, txnID)
	if err != nil {
		return nil, err
	}

	results := make([]SplitResponse, len(splits))
	for i, sp := range splits {
		link := ""
		if sp.ShareToken != nil {
			link = "/api/v1/splits/view/" + *sp.ShareToken
		}
		results[i] = SplitResponse{SplitExpense: sp, ShareLink: link}
	}
	return results, nil
}

func (s *SplitExpenseService) ViewByToken(ctx context.Context, token string) (*SplitResponse, error) {
	sp, err := s.splits.GetByShareToken(ctx, token)
	if err != nil {
		return nil, ErrSplitNotFound
	}
	link := ""
	if sp.ShareToken != nil {
		link = "/api/v1/splits/view/" + *sp.ShareToken
	}
	return &SplitResponse{SplitExpense: *sp, ShareLink: link}, nil
}

func (s *SplitExpenseService) Settle(ctx context.Context, userID uuid.UUID, splitID uuid.UUID) error {
	split, err := s.splits.GetByID(ctx, splitID)
	if err != nil {
		return ErrSplitNotFound
	}
	if _, err := s.txns.GetByID(ctx, split.TransactionID, userID); err != nil {
		return errors.New("split not owned by user")
	}
	return s.splits.Settle(ctx, splitID)
}

func (s *SplitExpenseService) GetPending(ctx context.Context, userID uuid.UUID) ([]model.SplitExpense, error) {
	return s.splits.GetPendingByUser(ctx, userID)
}

func generateShareToken() string {
	b := make([]byte, 32)
	rand.Read(b)
	return hex.EncodeToString(b)
}
