package eta

import (
	"errors"
	"math"
	"time"
)

var ErrInvalidEstimate = errors.New("invalid ETA inputs")

type Estimate struct {
	ArrivalAt    time.Time
	Duration     time.Duration
	Confidence   string
	CalculatedAt time.Time
}

// FromRoute scales the routing provider's duration by remaining road distance.
// It deliberately makes no traffic claim and rejects stale location input.
func FromRoute(routeDistanceM, remainingDistanceM float64, routeDuration time.Duration, locationAt, now time.Time, maxLocationAge time.Duration) (Estimate, error) {
	if !finitePositive(routeDistanceM) || math.IsNaN(remainingDistanceM) || math.IsInf(remainingDistanceM, 0) || remainingDistanceM < 0 || routeDuration <= 0 || locationAt.IsZero() || now.Before(locationAt) || maxLocationAge <= 0 {
		return Estimate{}, ErrInvalidEstimate
	}
	if now.Sub(locationAt) > maxLocationAge {
		return Estimate{}, ErrInvalidEstimate
	}
	remainingDistanceM = math.Min(remainingDistanceM, routeDistanceM)
	duration := time.Duration(float64(routeDuration) * remainingDistanceM / routeDistanceM)
	confidence := "medium"
	if now.Sub(locationAt) <= maxLocationAge/3 {
		confidence = "high"
	}
	return Estimate{ArrivalAt: now.Add(duration), Duration: duration, Confidence: confidence, CalculatedAt: now}, nil
}

func finitePositive(value float64) bool {
	return value > 0 && !math.IsNaN(value) && !math.IsInf(value, 0)
}
