package handler

import (
	"net/http"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/middleware"
	"github.com/pratyush0325/expense-tracker/internal/service"
)

type SplitExpenseHandler struct {
	splits *service.SplitExpenseService
}

func NewSplitExpenseHandler(splits *service.SplitExpenseService) *SplitExpenseHandler {
	return &SplitExpenseHandler{splits: splits}
}

func (h *SplitExpenseHandler) Create(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	var req service.CreateSplitRequest
	if err := readJSON(r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	if len(req.Participants) == 0 {
		writeError(w, http.StatusBadRequest, "at least one participant is required")
		return
	}

	splits, err := h.splits.Create(r.Context(), userID, req)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, splits)
}

func (h *SplitExpenseHandler) ListByTransaction(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	txnID, err := uuid.Parse(chi.URLParam(r, "txnId"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid transaction id")
		return
	}

	splits, err := h.splits.ListByTransaction(r.Context(), userID, txnID)
	if err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, splits)
}

func (h *SplitExpenseHandler) ViewByToken(w http.ResponseWriter, r *http.Request) {
	token := chi.URLParam(r, "token")
	if token == "" {
		writeError(w, http.StatusBadRequest, "token is required")
		return
	}

	split, err := h.splits.ViewByToken(r.Context(), token)
	if err != nil {
		writeError(w, http.StatusNotFound, "split not found")
		return
	}
	writeJSON(w, http.StatusOK, split)
}

func (h *SplitExpenseHandler) Settle(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid split id")
		return
	}

	if err := h.splits.Settle(r.Context(), userID, id); err != nil {
		writeError(w, http.StatusInternalServerError, "failed to settle")
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"status": "settled"})
}

func (h *SplitExpenseHandler) GetPending(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	splits, err := h.splits.GetPending(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to get pending splits")
		return
	}
	writeJSON(w, http.StatusOK, splits)
}
