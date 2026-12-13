package server

import (
	"bytes"
	"encoding/json"
	"net/http"
	"strings"
	"testing"

	"xixiangfeng.local/server/internal/rules"
	"xixiangfeng.local/server/internal/store"
)

// TestAdminRulesAPI 验证管理后台的读取/保存/校验：改完参数后牌桌列表与内存配置同时生效。
func TestAdminRulesAPI(t *testing.T) {
	environment := newTestEnvironment(t)

	// 未带密钥一律 401
	response, err := http.Get(environment.baseURL + "/api/admin/rules")
	if err != nil {
		t.Fatal(err)
	}
	response.Body.Close()
	if response.StatusCode != http.StatusUnauthorized {
		t.Fatalf("rules without token status = %d", response.StatusCode)
	}

	// 管理页可直接访问
	page, err := http.Get(environment.baseURL + "/admin")
	if err != nil {
		t.Fatal(err)
	}
	page.Body.Close()
	if page.StatusCode != http.StatusOK {
		t.Fatalf("admin page status = %d", page.StatusCode)
	}

	load := func() rules.Config {
		request, err := http.NewRequest(http.MethodGet, environment.baseURL+"/api/admin/rules", nil)
		if err != nil {
			t.Fatal(err)
		}
		request.Header.Set("X-Admin-Token", testAdminToken)
		response, err := environment.server.Client().Do(request)
		if err != nil {
			t.Fatal(err)
		}
		defer response.Body.Close()
		if response.StatusCode != http.StatusOK {
			t.Fatalf("read rules status = %d", response.StatusCode)
		}
		var body struct {
			Code  int          `json:"code"`
			Rules rules.Config `json:"rules"`
		}
		if err := json.NewDecoder(response.Body).Decode(&body); err != nil {
			t.Fatal(err)
		}
		if body.Code != 0 {
			t.Fatalf("read rules code = %d", body.Code)
		}
		return body.Rules
	}

	current := load()
	if current.Games[rules.CodeBaozi].Baozi.LeopardMult != 3 || current.Games[rules.CodeMahjong].Mj.MaxTai != 10 {
		t.Fatalf("unexpected defaults: %+v", current.Games[rules.CodeBaozi])
	}
	if current.Games[rules.CodeShisanshui].Sss.Specials["dragon"] != 26 {
		t.Fatalf("unexpected shisanshui defaults: %+v", current.Games[rules.CodeShisanshui].Sss)
	}

	// 修改后保存
	next := current
	baozi := *next.Games[rules.CodeBaozi]
	baozi.Difen = 2
	baozi.Baozi = &rules.Baozi{LeopardMult: 5, NineMult: 4, NormalMult: 1, BuyRate: 2, BankerCanBuy: true}
	next.Games[rules.CodeBaozi] = &baozi
	mahjong := *next.Games[rules.CodeMahjong]
	mahjong.Mj = &rules.Mj{MaxTai: 8, Fans: map[string]int{"ping_hu": 2, "qing_yise": 4}}
	next.Games[rules.CodeMahjong] = &mahjong

	body, err := json.Marshal(next)
	if err != nil {
		t.Fatal(err)
	}
	request, err := http.NewRequest(http.MethodPut, environment.baseURL+"/api/admin/rules", bytes.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	request.Header.Set("X-Admin-Token", testAdminToken)
	request.Header.Set("Content-Type", "application/json")
	saved, err := environment.server.Client().Do(request)
	if err != nil {
		t.Fatal(err)
	}
	saved.Body.Close()
	if saved.StatusCode != http.StatusOK {
		t.Fatalf("save rules status = %d", saved.StatusCode)
	}

	// 读取回路 + 持久化
	reloaded := load()
	if got := reloaded.Games[rules.CodeBaozi].Baozi.LeopardMult; got != 5 {
		t.Fatalf("leopard mult after save = %d", got)
	}
	if got := reloaded.Games[rules.CodeBaozi].Difen; got != 2 {
		t.Fatalf("baozi difen after save = %d", got)
	}
	// 只提交了麻将两个番项，其余番项应被默认值补齐
	if got := reloaded.Games[rules.CodeMahjong].Mj.Fans["qing_yise"]; got != 4 {
		t.Fatalf("mahjong qing_yise = %d", got)
	}
	if got := reloaded.Games[rules.CodeMahjong].Mj.Fans["duidui_hu"]; got != 1 {
		t.Fatalf("mahjong duidui_hu should fall back to default, got %d", got)
	}
	environment.data.View(func(state *store.State) {
		if state.Rules.Games[rules.CodeBaozi].Baozi.LeopardMult != 5 {
			t.Fatalf("rules not persisted: %+v", state.Rules.Games[rules.CodeBaozi])
		}
	})
}

// TestAdminRulesRejectsBadBody 验证坏请求不会污染配置。
func TestAdminRulesRejectsBadBody(t *testing.T) {
	environment := newTestEnvironment(t)
	request, err := http.NewRequest(http.MethodPut, environment.baseURL+"/api/admin/rules", strings.NewReader("{not json"))
	if err != nil {
		t.Fatal(err)
	}
	request.Header.Set("X-Admin-Token", testAdminToken)
	request.Header.Set("Content-Type", "application/json")
	response, err := environment.server.Client().Do(request)
	if err != nil {
		t.Fatal(err)
	}
	response.Body.Close()
	if response.StatusCode != http.StatusBadRequest {
		t.Fatalf("bad body status = %d", response.StatusCode)
	}

	// 越界值被夹回合法区间
	request, err = http.NewRequest(http.MethodPut, environment.baseURL+"/api/admin/rules",
		strings.NewReader(`{"games":{"paodekuai":{"difen":0,"minBet":9,"maxBet":1,"startNum":99}}}`))
	if err != nil {
		t.Fatal(err)
	}
	request.Header.Set("X-Admin-Token", testAdminToken)
	request.Header.Set("Content-Type", "application/json")
	response, err = environment.server.Client().Do(request)
	if err != nil {
		t.Fatal(err)
	}
	defer response.Body.Close()
	var body struct {
		Rules rules.Config `json:"rules"`
	}
	if err := json.NewDecoder(response.Body).Decode(&body); err != nil {
		t.Fatal(err)
	}
	game := body.Rules.Games[rules.CodePaodekuai]
	if game.Difen != 5 || game.MinBet > game.MaxBet || game.StartNum > game.MaxPlayer {
		t.Fatalf("paodekuai not normalized: %+v", game)
	}
}

func mustJSON(t *testing.T, value any) []byte {
	t.Helper()
	encoded, err := json.Marshal(value)
	if err != nil {
		t.Fatal(err)
	}
	return encoded
}
