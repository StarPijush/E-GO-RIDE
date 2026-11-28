package location

import (
	"errors"
	"math"
	"time"
)

var ErrInvalidFix = errors.New("invalid location fix")

type Fix struct {
	Latitude  float64   `json:"latitude"`
	Longitude float64   `json:"longitude"`
	AccuracyM float64   `json:"accuracy_m"`
	SpeedMPS  *float64  `json:"speed_mps,omitempty"`
	Heading   *float64  `json:"heading_degrees,omitempty"`
	Timestamp time.Time `json:"timestamp"`
}

type Policy struct {
	MaxAccuracyM  float64
	MaxAge        time.Duration
	FutureLeeway  time.Duration
	MaxSpeedMPS   float64
	MinMoveMeters float64
}

// Validate rejects malformed or implausible device fixes before they reach
// location storage or route progress logic.
func (p Policy) Validate(f Fix, now time.Time, previous *Fix) error {
	if p.MaxAccuracyM <= 0 || p.MaxAge <= 0 || p.FutureLeeway < 0 || p.MaxSpeedMPS <= 0 || p.MinMoveMeters < 0 {
		return errors.New("invalid location policy")
	}
	if math.IsNaN(f.Latitude) || math.IsInf(f.Latitude, 0) || f.Latitude < -90 || f.Latitude > 90 ||
		math.IsNaN(f.Longitude) || math.IsInf(f.Longitude, 0) || f.Longitude < -180 || f.Longitude > 180 ||
		math.IsNaN(f.AccuracyM) || math.IsInf(f.AccuracyM, 0) || f.AccuracyM <= 0 || f.AccuracyM > p.MaxAccuracyM || f.Timestamp.IsZero() {
		return ErrInvalidFix
	}
	if f.Timestamp.After(now.Add(p.FutureLeeway)) || now.Sub(f.Timestamp) > p.MaxAge {
		return ErrInvalidFix
	}
	if f.SpeedMPS != nil && (math.IsNaN(*f.SpeedMPS) || math.IsInf(*f.SpeedMPS, 0) || *f.SpeedMPS < 0 || *f.SpeedMPS > p.MaxSpeedMPS) {
		return ErrInvalidFix
	}
	if f.Heading != nil && (math.IsNaN(*f.Heading) || math.IsInf(*f.Heading, 0) || *f.Heading < 0 || *f.Heading >= 360) {
		return ErrInvalidFix
	}
	if previous != nil {
		if !f.Timestamp.After(previous.Timestamp) {
			return ErrInvalidFix
		}
		if p.MinMoveMeters > 0 && distanceMeters(*previous, f) < p.MinMoveMeters {
			return ErrInvalidFix
		}
		seconds := f.Timestamp.Sub(previous.Timestamp).Seconds()
		if seconds > 0 && distanceMeters(*previous, f)/seconds > p.MaxSpeedMPS {
			return ErrInvalidFix
		}
	}
	return nil
}

func distanceMeters(a, b Fix) float64 {
	const earthRadiusM = 6371008.8
	lat1, lat2 := radians(a.Latitude), radians(b.Latitude)
	dLat := lat2 - lat1
	dLon := radians(b.Longitude - a.Longitude)
	h := math.Sin(dLat/2)*math.Sin(dLat/2) + math.Cos(lat1)*math.Cos(lat2)*math.Sin(dLon/2)*math.Sin(dLon/2)
	return 2 * earthRadiusM * math.Asin(math.Sqrt(math.Min(1, h)))
}

func radians(degrees float64) float64 { return degrees * math.Pi / 180 }
