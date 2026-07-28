package service

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"github.com/pratyush0325/expense-tracker/internal/model"
	"github.com/pratyush0325/expense-tracker/internal/repository"
	"golang.org/x/crypto/bcrypt"
	"google.golang.org/api/idtoken"
)

var (
	ErrInvalidCredentials = errors.New("invalid credentials")
	ErrEmailTaken         = errors.New("email already registered")
	ErrUserNotFound       = errors.New("user not found")
	ErrInvalidResetCode   = errors.New("invalid or expired reset code")
)

const resetCodeTTL = 15 * time.Minute

type AuthService struct {
	users          *repository.UserRepo
	resets         *repository.PasswordResetRepo
	mailer         *Mailer
	appName        string
	secret         string
	accessExpiry   time.Duration
	refreshExpiry  time.Duration
	googleClientID string
}

func NewAuthService(users *repository.UserRepo, resets *repository.PasswordResetRepo, mailer *Mailer, appName, secret string, accessExp, refreshExp time.Duration, googleClientID string) *AuthService {
	return &AuthService{
		users:          users,
		resets:         resets,
		mailer:         mailer,
		appName:        appName,
		secret:         secret,
		accessExpiry:   accessExp,
		refreshExpiry:  refreshExp,
		googleClientID: googleClientID,
	}
}

type TokenPair struct {
	AccessToken  string `json:"access_token"`
	RefreshToken string `json:"refresh_token"`
	ExpiresIn    int64  `json:"expires_in"`
}

type RegisterRequest struct {
	Name     string `json:"name"`
	Email    string `json:"email"`
	Password string `json:"password"`
}

type LoginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

func (s *AuthService) Register(ctx context.Context, req RegisterRequest) (*model.User, *TokenPair, error) {
	existing, _ := s.users.GetByEmail(ctx, req.Email)
	if existing != nil {
		return nil, nil, ErrEmailTaken
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		return nil, nil, err
	}
	hashStr := string(hash)

	user := &model.User{
		Name:         req.Name,
		Email:        req.Email,
		PasswordHash: &hashStr,
	}

	if err := s.users.Create(ctx, user); err != nil {
		return nil, nil, err
	}

	tokens, err := s.generateTokens(user.ID)
	if err != nil {
		return nil, nil, err
	}

	return user, tokens, nil
}

func (s *AuthService) Login(ctx context.Context, req LoginRequest) (*model.User, *TokenPair, error) {
	user, err := s.users.GetByEmail(ctx, req.Email)
	if err != nil {
		return nil, nil, ErrInvalidCredentials
	}

	if user.PasswordHash == nil {
		return nil, nil, ErrInvalidCredentials
	}
	if err := bcrypt.CompareHashAndPassword([]byte(*user.PasswordHash), []byte(req.Password)); err != nil {
		return nil, nil, ErrInvalidCredentials
	}

	tokens, err := s.generateTokens(user.ID)
	if err != nil {
		return nil, nil, err
	}

	return user, tokens, nil
}

func (s *AuthService) LoginWithGoogle(ctx context.Context, idToken string) (*model.User, *TokenPair, error) {
	payload, err := idtoken.Validate(ctx, idToken, s.googleClientID)
	if err != nil {
		return nil, nil, ErrInvalidCredentials
	}

	googleID := payload.Subject
	email, _ := payload.Claims["email"].(string)
	name, _ := payload.Claims["name"].(string)
	if email == "" {
		return nil, nil, ErrInvalidCredentials
	}

	user, err := s.users.GetByEmail(ctx, email)
	if err != nil {
		if name == "" {
			name = email
		}
		user = &model.User{
			Name:     name,
			Email:    email,
			GoogleID: &googleID,
		}
		if err := s.users.Create(ctx, user); err != nil {
			return nil, nil, err
		}
	} else if user.GoogleID == nil {
		if err := s.users.LinkGoogleID(ctx, user.ID, googleID); err != nil {
			return nil, nil, err
		}
		user.GoogleID = &googleID
	}

	tokens, err := s.generateTokens(user.ID)
	if err != nil {
		return nil, nil, err
	}

	return user, tokens, nil
}

// RequestPasswordReset generates a 6-digit code, stores its hash, and emails it.
// To avoid leaking which emails are registered, it returns nil even when the
// email is unknown.
func (s *AuthService) RequestPasswordReset(ctx context.Context, email string) error {
	user, err := s.users.GetByEmail(ctx, email)
	if err != nil {
		return nil
	}

	code, err := generateResetCode()
	if err != nil {
		return err
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(code), bcrypt.DefaultCost)
	if err != nil {
		return err
	}

	if err := s.resets.Create(ctx, user.ID, string(hash), time.Now().Add(resetCodeTTL)); err != nil {
		return err
	}

	subject := fmt.Sprintf("%s password reset code", s.appName)
	body := fmt.Sprintf(
		"Hi %s,\n\nYour %s password reset code is: %s\n\nIt expires in 15 minutes. "+
			"If you didn't request this, you can safely ignore this email.\n",
		user.Name, s.appName, code,
	)
	return s.mailer.Send(user.Email, subject, body)
}

// ResetPassword verifies the code for an email and sets a new password,
// returning fresh tokens so the user is signed in immediately.
func (s *AuthService) ResetPassword(ctx context.Context, email, code, newPassword string) (*model.User, *TokenPair, error) {
	user, err := s.users.GetByEmail(ctx, email)
	if err != nil {
		return nil, nil, ErrInvalidResetCode
	}

	id, codeHash, err := s.resets.GetActive(ctx, user.ID)
	if err != nil {
		return nil, nil, ErrInvalidResetCode
	}
	if bcrypt.CompareHashAndPassword([]byte(codeHash), []byte(code)) != nil {
		return nil, nil, ErrInvalidResetCode
	}

	newHash, err := bcrypt.GenerateFromPassword([]byte(newPassword), bcrypt.DefaultCost)
	if err != nil {
		return nil, nil, err
	}
	if err := s.users.UpdatePassword(ctx, user.ID, string(newHash)); err != nil {
		return nil, nil, err
	}
	if err := s.resets.MarkUsed(ctx, id); err != nil {
		return nil, nil, err
	}

	tokens, err := s.generateTokens(user.ID)
	if err != nil {
		return nil, nil, err
	}
	return user, tokens, nil
}

func generateResetCode() (string, error) {
	const digits = "0123456789"
	b := make([]byte, 6)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	for i := range b {
		b[i] = digits[int(b[i])%len(digits)]
	}
	return string(b), nil
}

func (s *AuthService) RefreshToken(ctx context.Context, refreshToken string) (*TokenPair, error) {
	token, err := jwt.Parse(refreshToken, func(t *jwt.Token) (any, error) {
		if _, ok := t.Method.(*jwt.SigningMethodHMAC); !ok {
			return nil, jwt.ErrSignatureInvalid
		}
		return []byte(s.secret), nil
	})
	if err != nil || !token.Valid {
		return nil, ErrInvalidCredentials
	}

	claims, ok := token.Claims.(jwt.MapClaims)
	if !ok {
		return nil, ErrInvalidCredentials
	}

	tokenType, _ := claims["type"].(string)
	if tokenType != "refresh" {
		return nil, ErrInvalidCredentials
	}

	sub, _ := claims["sub"].(string)
	userID, err := uuid.Parse(sub)
	if err != nil {
		return nil, ErrInvalidCredentials
	}

	return s.generateTokens(userID)
}

func (s *AuthService) generateTokens(userID uuid.UUID) (*TokenPair, error) {
	now := time.Now()

	accessToken := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"sub":  userID.String(),
		"type": "access",
		"iat":  now.Unix(),
		"exp":  now.Add(s.accessExpiry).Unix(),
	})
	access, err := accessToken.SignedString([]byte(s.secret))
	if err != nil {
		return nil, err
	}

	refreshToken := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"sub":  userID.String(),
		"type": "refresh",
		"iat":  now.Unix(),
		"exp":  now.Add(s.refreshExpiry).Unix(),
	})
	refresh, err := refreshToken.SignedString([]byte(s.secret))
	if err != nil {
		return nil, err
	}

	return &TokenPair{
		AccessToken:  access,
		RefreshToken: refresh,
		ExpiresIn:    int64(s.accessExpiry.Seconds()),
	}, nil
}
