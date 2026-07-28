package handler

import (
	"io"
	"net/http"

	"github.com/pratyush0325/expense-tracker/internal/middleware"
	"github.com/pratyush0325/expense-tracker/internal/service"
)

type AIHandler struct {
	ai *service.AIService
}

func NewAIHandler(ai *service.AIService) *AIHandler {
	return &AIHandler{ai: ai}
}

func (h *AIHandler) ParseText(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Text string `json:"text"`
	}
	if err := readJSON(r, &req); err != nil || req.Text == "" {
		writeError(w, http.StatusBadRequest, "text is required")
		return
	}

	parsed, err := h.ai.ParseNaturalLanguage(r.Context(), req.Text)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to parse text")
		return
	}
	writeJSON(w, http.StatusOK, parsed)
}

func (h *AIHandler) TranscribeVoice(w http.ResponseWriter, r *http.Request) {
	r.ParseMultipartForm(10 << 20) // 10MB max
	file, header, err := r.FormFile("audio")
	if err != nil {
		writeError(w, http.StatusBadRequest, "audio file is required")
		return
	}
	defer file.Close()

	audio, err := io.ReadAll(file)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to read audio")
		return
	}

	text, err := h.ai.TranscribeVoice(r.Context(), audio, header.Filename)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to transcribe audio")
		return
	}

	parsed, err := h.ai.ParseNaturalLanguage(r.Context(), text)
	if err != nil {
		writeJSON(w, http.StatusOK, map[string]any{
			"transcription": text,
			"parsed":        nil,
			"error":         "transcribed but failed to parse",
		})
		return
	}

	writeJSON(w, http.StatusOK, map[string]any{
		"transcription": text,
		"parsed":        parsed,
	})
}

func (h *AIHandler) SuggestGroups(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	suggestions, err := h.ai.SuggestGroups(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to suggest groups")
		return
	}
	writeJSON(w, http.StatusOK, suggestions)
}

func (h *AIHandler) MonthlySummary(w http.ResponseWriter, r *http.Request) {
	userID := middleware.GetUserID(r.Context())

	summary, err := h.ai.GenerateMonthlySummary(r.Context(), userID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to generate summary")
		return
	}
	writeJSON(w, http.StatusOK, summary)
}
