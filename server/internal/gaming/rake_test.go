package gaming

import "testing"

func TestTakeRake(t *testing.T) {
	service := NewService(nil)
	rakes := 0
	service.SetRakeSink(func(clubID int64, amount int) {
		if clubID != 100001 {
			t.Fatalf("unexpected club id: %d", clubID)
		}
		rakes += amount
	})
	room := &Room{ID: "100101", ClubID: 100001, RakeRate: 0.1}

	if got := service.takeRake(room, 1, 100); got != 90 {
		t.Fatalf("expected 90 after 10%% rake, got %d", got)
	}
	if got := service.takeRake(room, 2, -30); got != -30 {
		t.Fatalf("loser must not be raked, got %d", got)
	}
	if rakes != 10 {
		t.Fatalf("expected 10 rake booked, got %d", rakes)
	}

	// 没有配置抽水比例的牌桌不抽水。
	plain := &Room{ID: "100102", ClubID: 100001}
	if got := service.takeRake(plain, 1, 100); got != 100 || rakes != 10 {
		t.Fatalf("unconfigured table should not rake: got %d rakes=%d", got, rakes)
	}
}

func TestApplyTableSpec(t *testing.T) {
	service := NewService(nil)
	rate := 0.05
	service.SetTableSpecResolver(func(clubID int64, roomID string) (TableSpec, bool) {
		if clubID != 100001 || roomID != "100101" {
			return TableSpec{}, false
		}
		return TableSpec{
			GameCode:  "xiapai",
			MaxPlayer: 4,
			Rate:      rate,
			Rule:      map[string]any{"difen": float64(9), "baNum": float64(6), "playerNum": float64(3)},
		}, true
	})
	room := &Room{ID: "100101", ClubID: 100001, GameCode: "xiapai", Rule: ruleFor("xiapai")}

	service.applyTableSpec(room)
	if room.RakeRate != 0.05 {
		t.Fatalf("rake rate not applied: %v", room.RakeRate)
	}
	if room.Rule.difen != 9 || room.Rule.baNum != 6 || room.Rule.maxPlayer != 4 {
		t.Fatalf("table rule not applied: %+v", room.Rule)
	}

	rate = 0
	service.applyTableSpec(room)
	if room.RakeRate != 0 {
		t.Fatalf("抽水改为0后应立即关闭，仍为%v", room.RakeRate)
	}

	// 没有配置的牌桌保持默认规格。
	other := &Room{ID: "100102", ClubID: 100001, GameCode: "xiapai", Rule: ruleFor("xiapai")}
	service.applyTableSpec(other)
	if other.RakeRate != 0 || other.Rule.difen != ruleFor("xiapai").difen {
		t.Fatalf("unconfigured room should keep defaults: %+v rate=%v", other.Rule, other.RakeRate)
	}
}
