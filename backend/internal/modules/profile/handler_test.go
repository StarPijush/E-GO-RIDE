package profile

import "testing"

func TestValidateUpdate(t *testing.T) {
	validName := "Ananya Das"
	bengali := "bn"
	tooLong := make([]rune, 101)
	for i := range tooLong {
		tooLong[i] = 'x'
	}
	longName := string(tooLong)
	empty := "  "
	unsupported := "hi"

	tests := []struct {
		name    string
		input   updateRequest
		wantErr bool
	}{
		{name: "name update", input: updateRequest{DisplayName: &validName}},
		{name: "locale update", input: updateRequest{Locale: &bengali}},
		{name: "empty update", wantErr: true},
		{name: "blank name", input: updateRequest{DisplayName: &empty}, wantErr: true},
		{name: "long name", input: updateRequest{DisplayName: &longName}, wantErr: true},
		{name: "unsupported locale", input: updateRequest{Locale: &unsupported}, wantErr: true},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			err := validateUpdate(test.input)
			if (err != nil) != test.wantErr {
				t.Fatalf("validateUpdate() error = %v, wantErr %t", err, test.wantErr)
			}
		})
	}
}
