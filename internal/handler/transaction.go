package handler

import (
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/middleware"
	"github.com/pratyush0325/expense-tracker/internal/repository"
	"github.com/pratyush0325/expense-tracker/internal/service"
)

type TransactionHandler struct {
	txns   *service.TransactionService
	groups *service.SpendingGroupService
}

func NewTransactionHandler(txns *service.TransactionService, groups *service.SpendingGroupService) *TransactionHandler {
	return &TransactionHandler{txns: txns, groups: groups}
}

func (h *TransactionHandler) Create(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	var req service.CreateTransactionRequest
	if err := readJSON(r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if req.Amount <= 0 {
		writeError(w, http.StatusBadRequest, "amount must be positive")
		return
	}

	txn, err := h.txns.Create(r.Context(), userID, req)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to create transaction")
		return
	}

	writeJSON(w, http.StatusCreated, txn)
}

func (h *TransactionHandler) Get(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid transaction id")
		return
	}

	txn, err := h.txns.Get(r.Context(), id, userID)
	if err != nil {
		writeError(w, http.StatusNotFound, "transaction not found")
		return
	}

	writeJSON(w, http.StatusOK, txn)
}

func (h *TransactionHandler) List(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	limit, _ := strconv.Atoi(r.URL.Query().Get("limit"))
	offset, _ := strconv.Atoi(r.URL.Query().Get("offset"))

	filter := repository.ListFilter{
		Limit:  limit,
		Offset: offset,
	}

	if cat := r.URL.Query().Get("category"); cat != "" {
		filter.Category = &cat
	}
	if src := r.URL.Query().Get("source"); src != "" {
		filter.Source = &src
	}

	txns, err := h.txns.List(r.Context(), userID, filter)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to list transactions")
		return
	}

	writeJSON(w, http.StatusOK, txns)
}

func (h *TransactionHandler) Update(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid transaction id")
		return
	}

	var req service.CreateTransactionRequest
	if err := readJSON(r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if req.Amount <= 0 {
		writeError(w, http.StatusBadRequest, "amount must be positive")
		return
	}

	txn, err := h.txns.Update(r.Context(), id, userID, req)
	if err != nil {
		writeError(w, http.StatusNotFound, "transaction not found")
		return
	}

	writeJSON(w, http.StatusOK, txn)
}

func (h *TransactionHandler) Delete(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid transaction id")
		return
	}

	if err := h.txns.Delete(r.Context(), id, userID); err != nil {
		writeError(w, http.StatusInternalServerError, "failed to delete transaction")
		return
	}

	w.WriteHeader(http.StatusNoContent)
}

func (h *TransactionHandler) DeleteAll(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	count, err := h.txns.DeleteAll(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to delete transactions")
		return
	}

	writeJSON(w, http.StatusOK, map[string]int64{"deleted": count})
}

func (h *TransactionHandler) BatchGroup(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	var req struct {
		GroupName      string   `json:"group_name"`
		Purpose        string   `json:"purpose"`
		TransactionIDs []string `json:"transaction_ids"`
	}
	if err := readJSON(r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if req.GroupName == "" {
		writeError(w, http.StatusBadRequest, "group_name is required")
		return
	}
	if len(req.TransactionIDs) == 0 {
		writeError(w, http.StatusBadRequest, "transaction_ids is required")
		return
	}

	txnIDs := make([]uuid.UUID, 0, len(req.TransactionIDs))
	for _, idStr := range req.TransactionIDs {
		id, err := uuid.Parse(idStr)
		if err != nil {
			writeError(w, http.StatusBadRequest, "invalid transaction id: "+idStr)
			return
		}
		txnIDs = append(txnIDs, id)
	}

	group, err := h.txns.BatchAssignGroup(r.Context(), userID, req.GroupName, req.Purpose, txnIDs)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to batch assign group")
		return
	}

	writeJSON(w, http.StatusCreated, group)
}
