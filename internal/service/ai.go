package service

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"mime/multipart"
	"net/http"
	"time"

	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/repository"
)

type AIService struct {
	apiKey string
	client *http.Client
	txns   *repository.TransactionRepo
	users  *repository.UserRepo
	goals  *repository.GoalRepo
}

func NewAIService(apiKey string, txns *repository.TransactionRepo, users *repository.UserRepo, goals *repository.GoalRepo) *AIService {
	return &AIService{
		apiKey: apiKey,
		client: &http.Client{Timeout: 30 * time.Second},
		txns:   txns,
		users:  users,
		goals:  goals,
	}
}

type ParsedTransaction struct {
	Amount        float64 `json:"amount"`
	Merchant      string  `json:"merchant"`
	Category      string  `json:"category"`
	PaymentMethod string  `json:"payment_method"`
}

func (s *AIService) ParseNaturalLanguage(ctx context.Context, text string) (*ParsedTransaction, error) {
	prompt := fmt.Sprintf(`Extract expense details from this text. Return JSON only, no markdown.
Fields: amount (number), merchant (string), category (string, one of: food, transport, shopping, entertainment, bills, health, education, other), payment_method (string, one of: cash, upi, card, netbanking, other).
If a field can't be determined, use empty string for strings and 0 for amount.

Text: "%s"`, text)

	resp, err := s.chatCompletion(ctx, prompt)
	if err != nil {
		return nil, err
	}

	var parsed ParsedTransaction
	if err := json.Unmarshal([]byte(resp), &parsed); err != nil {
		return nil, fmt.Errorf("parse LLM response: %w", err)
	}
	return &parsed, nil
}

func (s *AIService) TranscribeVoice(ctx context.Context, audio []byte, filename string) (string, error) {
	var buf bytes.Buffer
	w := multipart.NewWriter(&buf)

	part, err := w.CreateFormFile("file", filename)
	if err != nil {
		return "", fmt.Errorf("create form file: %w", err)
	}
	if _, err := part.Write(audio); err != nil {
		return "", fmt.Errorf("write audio: %w", err)
	}

	w.WriteField("model", "whisper-1")
	w.WriteField("language", "en")
	w.Close()

	req, err := http.NewRequestWithContext(ctx, "POST", "https://api.openai.com/v1/audio/transcriptions", &buf)
	if err != nil {
		return "", err
	}
	req.Header.Set("Authorization", "Bearer "+s.apiKey)
	req.Header.Set("Content-Type", w.FormDataContentType())

	resp, err := s.client.Do(req)
	if err != nil {
		return "", fmt.Errorf("whisper request: %w", err)
	}
	defer resp.Body.Close()

	var result struct {
		Text string `json:"text"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&result); err != nil {
		return "", fmt.Errorf("decode whisper response: %w", err)
	}
	return result.Text, nil
}

type MonthlySummary struct {
	TotalSpent     float64            `json:"total_spent"`
	CategoryBreak  map[string]float64 `json:"category_breakdown"`
	Recommendation string             `json:"recommendation"`
}

func (s *AIService) GenerateMonthlySummary(ctx context.Context, userID uuid.UUID) (*MonthlySummary, error) {
	txns, err := s.txns.ListByUser(ctx, userID, repository.ListFilter{Limit: 200})
	if err != nil {
		return nil, err
	}

	user, err := s.users.GetByID(ctx, userID)
	if err != nil {
		return nil, err
	}

	goals, err := s.goals.ListByUser(ctx, userID, nil)
	if err != nil {
		return nil, err
	}

	var total float64
	catBreak := make(map[string]float64)
	for _, t := range txns {
		total += t.Amount
		cat := "other"
		if t.Category != nil {
			cat = *t.Category
		}
		catBreak[cat] += t.Amount
	}

	income := 0.0
	if user.MonthlyIncome != nil {
		income = *user.MonthlyIncome
	}

	prompt := fmt.Sprintf(`You are a personal finance advisor. Based on this data, give a concise recommendation (2-3 sentences) on saving and investing.

Monthly income: ₹%.0f
Total spent this month: ₹%.0f
Category breakdown: %v
Active savings goals: %d

Focus on actionable advice. Mention specific categories to cut if overspending. If saving well, suggest investment options suitable for India (SIP, FD, PPF).`, income, total, catBreak, len(goals))

	rec, err := s.chatCompletion(ctx, prompt)
	if err != nil {
		rec = "Unable to generate recommendation at this time."
	}

	return &MonthlySummary{
		TotalSpent:     total,
		CategoryBreak:  catBreak,
		Recommendation: rec,
	}, nil
}

type GroupSuggestion struct {
	GroupName      string   `json:"group_name"`
	Purpose        string   `json:"purpose"`
	TransactionIDs []string `json:"transaction_ids"`
}

func (s *AIService) SuggestGroups(ctx context.Context, userID uuid.UUID) ([]GroupSuggestion, error) {
	txns, err := s.txns.ListUngrouped(ctx, userID, 200)
	if err != nil {
		return nil, err
	}

	if len(txns) == 0 {
		return []GroupSuggestion{}, nil
	}

	// Build a compact representation of transactions for the prompt.
	type txnSummary struct {
		ID       string  `json:"id"`
		Amount   float64 `json:"amount"`
		Merchant string  `json:"merchant"`
		Category string  `json:"category"`
		Date     string  `json:"date"`
	}
	summaries := make([]txnSummary, 0, len(txns))
	for _, t := range txns {
		merchant := ""
		if t.Merchant != nil {
			merchant = *t.Merchant
		}
		category := ""
		if t.Category != nil {
			category = *t.Category
		}
		summaries = append(summaries, txnSummary{
			ID:       t.ID.String(),
			Amount:   t.Amount,
			Merchant: merchant,
			Category: category,
			Date:     t.Timestamp.Format("2006-01-02"),
		})
	}

	txnJSON, err := json.Marshal(summaries)
	if err != nil {
		return nil, fmt.Errorf("marshal transactions: %w", err)
	}

	prompt := fmt.Sprintf(`You are a personal finance assistant. Analyze these ungrouped transactions and suggest logical groupings.

Look for:
- Refunds paired with their original purchase
- Recurring payments (subscriptions, rent, EMIs)
- Same merchant transactions
- Related spending patterns (e.g. travel expenses, party/event spending)

Return a JSON array of suggested groups. Each group should have:
- "group_name": short descriptive name
- "purpose": one-sentence explanation of why these belong together
- "transaction_ids": array of transaction ID strings that belong in this group

Only group transactions that clearly belong together. A transaction should appear in at most one group. Not every transaction needs to be grouped. Return valid JSON only, no markdown.

Transactions:
%s`, string(txnJSON))

	resp, err := s.chatCompletion(ctx, prompt)
	if err != nil {
		return nil, err
	}

	var suggestions []GroupSuggestion
	if err := json.Unmarshal([]byte(resp), &suggestions); err != nil {
		return nil, fmt.Errorf("parse group suggestions: %w", err)
	}
	return suggestions, nil
}

func (s *AIService) chatCompletion(ctx context.Context, prompt string) (string, error) {
	body := map[string]any{
		"model": "gpt-4o-mini",
		"messages": []map[string]string{
			{"role": "system", "content": "You are a financial data extraction and advisory assistant. Always respond with valid JSON when asked for structured data, or plain text for recommendations."},
			{"role": "user", "content": prompt},
		},
		"temperature": 0.2,
	}

	jsonBody, err := json.Marshal(body)
	if err != nil {
		return "", err
	}

	req, err := http.NewRequestWithContext(ctx, "POST", "https://api.openai.com/v1/chat/completions", bytes.NewReader(jsonBody))
	if err != nil {
		return "", err
	}
	req.Header.Set("Authorization", "Bearer "+s.apiKey)
	req.Header.Set("Content-Type", "application/json")

	resp, err := s.client.Do(req)
	if err != nil {
		return "", fmt.Errorf("openai request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		b, _ := io.ReadAll(resp.Body)
		return "", fmt.Errorf("openai error %d: %s", resp.StatusCode, string(b))
	}

	var result struct {
		Choices []struct {
			Message struct {
				Content string `json:"content"`
			} `json:"message"`
		} `json:"choices"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&result); err != nil {
		return "", fmt.Errorf("decode openai response: %w", err)
	}

	if len(result.Choices) == 0 {
		return "", fmt.Errorf("no choices in openai response")
	}
	return result.Choices[0].Message.Content, nil
}
