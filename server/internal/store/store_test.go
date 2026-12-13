package store

import (
	"errors"
	"os"
	"path/filepath"
	"testing"

	"xixiangfeng.local/server/internal/model"
)

func TestPersistenceAndRollback(t *testing.T) {
	path := filepath.Join(t.TempDir(), "nested", "state.json")
	data, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(path); err != nil {
		t.Fatalf("initial data file was not created: %v", err)
	}

	err = data.Update(func(state *State) error {
		state.NextUserID++
		state.Users["100001"] = model.User{ID: 100001, Username: "persisted", PasswordHash: "bcrypt-hash"}
		state.NextClubID++
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}

	reopened, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	reopened.View(func(state *State) {
		if state.Users["100001"].Username != "persisted" || state.NextClubID != 100001 {
			t.Fatalf("state did not survive reload: %+v", state)
		}
	})

	updateErr := errors.New("abort update")
	if err := reopened.Update(func(state *State) error {
		state.NextClubID = 999999
		delete(state.Users, "100001")
		return updateErr
	}); !errors.Is(err, updateErr) {
		t.Fatalf("unexpected update error: %v", err)
	}
	reopened.View(func(state *State) {
		if state.NextClubID != 100001 || state.Users["100001"].Username != "persisted" {
			t.Fatalf("failed update mutated live state: %+v", state)
		}
	})

	reloadedAgain, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	reloadedAgain.View(func(state *State) {
		if state.NextClubID != 100001 || state.Users["100001"].Username != "persisted" {
			t.Fatalf("failed update reached disk: %+v", state)
		}
	})
}

func TestOpenRejectsMalformedJSON(t *testing.T) {
	path := filepath.Join(t.TempDir(), "state.json")
	if err := os.WriteFile(path, []byte(`{"users":`), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := Open(path); err == nil {
		t.Fatal("malformed JSON was accepted")
	}
}
