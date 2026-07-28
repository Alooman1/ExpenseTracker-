package handler

import (
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/middleware"
	"github.com/pratyush0325/expense-tracker/internal/service"
)

type NudgeHandler struct {
	nudges *service.NudgeService
}

func NewNudgeHandler(nudges *service.NudgeService) *NudgeHandler {
	return &NudgeHandler{nudges: nudges}
}

func (h *NudgeHandler) List(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	limit, _ := strconv.Atoi(r.URL.Query().Get("limit"))

	nudges, err := h.nudges.List(r.Context(), userID, limit)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to list nudges")
		return
	}
	writeJSON(w, http.StatusOK, nudges)
}

func (h *NudgeHandler) Acknowledge(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid nudge id")
		return
	}

	if err := h.nudges.Acknowledge(r.Context(), id, userID); err != nil {
		writeError(w, http.StatusInternalServerError, "failed to acknowledge nudge")
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"status": "acknowledged"})
}

func (h *NudgeHandler) CheckOverspend(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	result, err := h.nudges.CheckOverspend(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to check overspend")
		return
	}
	writeJSON(w, http.StatusOK, result)
}
