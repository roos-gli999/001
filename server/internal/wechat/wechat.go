// Package wechat 负责调用微信开放平台接口，把客户端授权码换成 openid 与用户资料。
// 参考 D:\baobao_game\server\account_server 的实现：access_token → userinfo 两步。
package wechat

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strings"
	"time"

	"xixiangfeng.local/server/internal/model"
)

type Profile struct {
	OpenID   string
	Nickname string
	Head     string
	Sex      int
}

type accessTokenResponse struct {
	AccessToken string `json:"access_token"`
	OpenID      string `json:"openid"`
	ErrCode     int    `json:"errcode"`
	ErrMsg      string `json:"errmsg"`
}

type userInfoResponse struct {
	OpenID     string `json:"openid"`
	Nickname   string `json:"nickname"`
	Sex        int    `json:"sex"`
	HeadImgURL string `json:"headimgurl"`
	ErrCode    int    `json:"errcode"`
	ErrMsg     string `json:"errmsg"`
}

var client = &http.Client{Timeout: 8 * time.Second}

// Configured 判断该端参数是否可用于真实换取用户信息。
func Configured(app model.WeChatApp) bool {
	return strings.TrimSpace(app.AppID) != "" && strings.TrimSpace(app.Secret) != ""
}

// Exchange 用授权码换取微信用户资料。微信出错时 HTTP 仍可能是 200，必须检查 errcode。
func Exchange(app model.WeChatApp, code string) (Profile, error) {
	code = strings.TrimSpace(code)
	if !Configured(app) {
		return Profile{}, fmt.Errorf("微信登录参数未配置")
	}
	if code == "" {
		return Profile{}, fmt.Errorf("缺少微信授权码")
	}

	token, err := fetchAccessToken(app, code)
	if err != nil {
		return Profile{}, err
	}
	return fetchUserInfo(token)
}

func fetchAccessToken(app model.WeChatApp, code string) (accessTokenResponse, error) {
	query := url.Values{}
	query.Set("appid", strings.TrimSpace(app.AppID))
	query.Set("secret", strings.TrimSpace(app.Secret))
	query.Set("code", code)
	query.Set("grant_type", "authorization_code")

	var result accessTokenResponse
	if err := getJSON("https://api.weixin.qq.com/sns/oauth2/access_token?"+query.Encode(), &result); err != nil {
		return result, err
	}
	if result.ErrCode != 0 {
		return result, fmt.Errorf("微信授权失败(%d)：%s", result.ErrCode, result.ErrMsg)
	}
	if result.OpenID == "" || result.AccessToken == "" {
		return result, fmt.Errorf("微信授权返回数据不完整")
	}
	return result, nil
}

func fetchUserInfo(token accessTokenResponse) (Profile, error) {
	query := url.Values{}
	query.Set("access_token", token.AccessToken)
	query.Set("openid", token.OpenID)
	query.Set("lang", "zh_CN")

	var info userInfoResponse
	if err := getJSON("https://api.weixin.qq.com/sns/userinfo?"+query.Encode(), &info); err != nil {
		return Profile{}, err
	}
	if info.ErrCode != 0 || info.OpenID == "" {
		return Profile{}, fmt.Errorf("获取微信用户资料失败(%d)：%s", info.ErrCode, info.ErrMsg)
	}
	return Profile{
		OpenID:   info.OpenID,
		Nickname: info.Nickname,
		Head:     info.HeadImgURL,
		Sex:      info.Sex,
	}, nil
}

func getJSON(rawURL string, target any) error {
	ctx, cancel := context.WithTimeout(context.Background(), 8*time.Second)
	defer cancel()

	request, err := http.NewRequestWithContext(ctx, http.MethodGet, rawURL, nil)
	if err != nil {
		return err
	}
	response, err := client.Do(request)
	if err != nil {
		return fmt.Errorf("请求微信接口失败：%w", err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return fmt.Errorf("微信接口返回状态码 %d", response.StatusCode)
	}
	if err := json.NewDecoder(response.Body).Decode(target); err != nil {
		return fmt.Errorf("解析微信响应失败：%w", err)
	}
	return nil
}
