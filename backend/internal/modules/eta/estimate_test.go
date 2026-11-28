package eta

import (
	"testing"
	"time"
)

func TestFromRouteUsesRemainingRoadDistanceAndRejectsStaleFix(t *testing.T) {
	now := time.Date(2026, 11, 24, 12, 0, 0, 0, time.UTC)
	estimate, err := FromRoute(10000, 5000, 20*time.Minute, now.Add(-time.Minute), now, 5*time.Minute)
	if err != nil || estimate.Duration != 10*time.Minute || estimate.ArrivalAt != now.Add(10*time.Minute) {
		t.Fatalf("unexpected estimate: %#v, %v", estimate, err)
	}
	if _, err := FromRoute(10000, 5000, 20*time.Minute, now.Add(-6*time.Minute), now, 5*time.Minute); err == nil {
		t.Fatal("expected stale location to be rejected")
	}
}
