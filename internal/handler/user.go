package handler

import (
	"net/http"

	"github.com/pratyush0325/expense-tracker/internal/middleware"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

type UserHandler struct {
	users *repository.UserRepo
}

func NewUserHandler(users *repository.UserRepo) *UserHandler {
	return &UserHandler{users: users}
}

func (h *UserHandler) GetProfile(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	user, err := h.users.GetByID(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusNotFound, "user not found")
		return
	}
	writeJSON(w, http.StatusOK, user)
}

func (h *UserHandler) UpdateIncome(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	var req struct {
		MonthlyIncome float64 `json:"monthly_income"`
	}
	if err := readJSON(r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	if req.MonthlyIncome <= 0 {
		writeError(w, http.StatusBadRequest, "monthly_income must be positive")
		return
	}

	if err := h.users.UpdateIncome(r.Context(), userID, req.MonthlyIncome); err != nil {
		writeError(w, http.StatusInternalServerError, "failed to update income")
		return
	}

	user, _ := h.users.GetByID(r.Context(), userID)
	writeJSON(w, http.StatusOK, user)
}

func (h *UserHandler) UpdatePreferences(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	var req struct {
		Preferences map[string]any `json:"preferences"`
	}
	if err := readJSON(r, &req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if err := h.users.UpdatePreferences(r.Context(), userID, req.Preferences); err != nil {
		writeError(w, http.StatusInternalServerError, "failed to update preferences")
		return
	}

	user, _ := h.users.GetByID(r.Context(), userID)
	writeJSON(w, http.StatusOK, user)
}
