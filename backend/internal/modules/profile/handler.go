package profile

import (
	"database/sql"
	"encoding/json"
	"errors"
	"net/http"
	"strings"
	"unicode/utf8"

	"github.com/ego/e-go/backend/internal/middleware"
	"github.com/ego/e-go/backend/internal/platform/database"
	"github.com/ego/e-go/backend/internal/shared/response"
	"github.com/ego/e-go/backend/internal/shared/validation"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Handler struct{ pool *pgxpool.Pool }

func NewHandler(pool *pgxpool.Pool) *Handler { return &Handler{pool: pool} }

type user struct {
	ID          uuid.UUID `json:"id"`
	Role        string    `json:"role"`
	DisplayName *string   `json:"display_name"`
	Locale      string    `json:"locale"`
}

type meResponse struct {
	User           user            `json:"user"`
	SavedPlaces    json.RawMessage `json:"saved_places"`
	NotifyContacts json.RawMessage `json:"notify_contacts"`
}

type updateRequest struct {
	DisplayName *string `json:"display_name"`
	Locale      *string `json:"locale"`
}

func (h *Handler) Get(w http.ResponseWriter, r *http.Request) {
	principal, ok := middleware.PrincipalFromContext(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized", "A valid access token is required.")
		return
	}

	var result meResponse
	err := database.WithUserTx(r.Context(), h.pool, principal.Subject, func(tx pgx.Tx) error {
		var displayName sql.NullString
		if err := tx.QueryRow(r.Context(), `
			select p.id, p.role::text, p.display_name, p.locale,
			       coalesce(pp.saved_places, '[]'::jsonb),
			       coalesce(pp.notify_contacts, '[]'::jsonb)
			from public.profiles p
			left join public.passenger_profiles pp on pp.user_id = p.id
			where p.id = $1`, principal.Subject).Scan(
			&result.User.ID, &result.User.Role, &displayName, &result.User.Locale,
			&result.SavedPlaces, &result.NotifyContacts,
		); err != nil {
			return err
		}
		if displayName.Valid {
			result.User.DisplayName = &displayName.String
		}
		return nil
	})
	if errors.Is(err, pgx.ErrNoRows) {
		response.Error(w, http.StatusNotFound, "profile_not_found", "The profile could not be found.")
		return
	}
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal_error", "The profile could not be loaded.")
		return
	}
	response.JSON(w, http.StatusOK, result)
}

func (h *Handler) Put(w http.ResponseWriter, r *http.Request) {
	principal, ok := middleware.PrincipalFromContext(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "unauthorized", "A valid access token is required.")
		return
	}
	var input updateRequest
	if err := validation.DecodeJSON(r, &input); err != nil {
		if errors.Is(err, validation.ErrBodyTooLarge) {
			response.Error(w, http.StatusRequestEntityTooLarge, "body_too_large", "The request body is too large.")
			return
		}
		response.Error(w, http.StatusBadRequest, "invalid_request", "The request body is invalid.")
		return
	}
	if err := validateUpdate(input); err != nil {
		response.Error(w, http.StatusBadRequest, "invalid_request", err.Error())
		return
	}

	var updated user
	err := database.WithUserTx(r.Context(), h.pool, principal.Subject, func(tx pgx.Tx) error {
		var displayName sql.NullString
		if err := tx.QueryRow(r.Context(), `
			update public.profiles
			set display_name = coalesce($1::text, display_name),
			    locale = coalesce($2::text, locale)
			where id = $3
			returning id, role::text, display_name, locale`,
			input.DisplayName, input.Locale, principal.Subject,
		).Scan(&updated.ID, &updated.Role, &displayName, &updated.Locale); err != nil {
			return err
		}
		if displayName.Valid {
			updated.DisplayName = &displayName.String
		}
		return nil
	})
	if errors.Is(err, pgx.ErrNoRows) {
		response.Error(w, http.StatusNotFound, "profile_not_found", "The profile could not be found.")
		return
	}
	if err != nil {
		response.Error(w, http.StatusInternalServerError, "internal_error", "The profile could not be updated.")
		return
	}
	response.JSON(w, http.StatusOK, map[string]user{"user": updated})
}

func validateUpdate(input updateRequest) error {
	if input.DisplayName == nil && input.Locale == nil {
		return errors.New("provide a display_name or locale")
	}
	if input.DisplayName != nil {
		name := *input.DisplayName
		if strings.TrimSpace(name) == "" || utf8.RuneCountInString(name) > 100 {
			return errors.New("display_name must contain 1 to 100 characters")
		}
	}
	if input.Locale != nil && *input.Locale != "bn" && *input.Locale != "en" {
		return errors.New("locale must be bn or en")
	}
	return nil
}
