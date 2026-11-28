package location

import (
	"errors"
	"testing"
	"time"
)

func TestPolicyValidate(t *testing.T) {
	now := time.Date(2026, 11, 24, 12, 0, 0, 0, time.UTC)
	policy := Policy{MaxAccuracyM: 80, MaxAge: time.Minute, FutureLeeway: 5 * time.Second, MaxSpeedMPS: 45, MinMoveMeters: 2}
	base := Fix{Latitude: 22.45, Longitude: 86.98, AccuracyM: 12, Timestamp: now.Add(-time.Second)}
	tests := []struct {
		name string
		fix Fix
		previous *Fix
		wantErr bool
	}{
		{name: "valid", fix: base},
		{name: "out of bounds", fix: Fix{Latitude: 91, Longitude: 0, AccuracyM: 5, Timestamp: now}},
		{name: "stale", fix: Fix{Latitude: 22.45, Longitude: 86.98, AccuracyM: 5, Timestamp: now.Add(-2*time.Minute)}},
		{name: "duplicate", fix: base, previous: &base, wantErr: true},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			err := policy.Validate(test.fix, now, test.previous)
			if test.wantErr != errors.Is(err, ErrInvalidFix) {
				t.Fatalf("Validate() error = %v, wantErr %t", err, test.wantErr)
			}
		})
	}
}
