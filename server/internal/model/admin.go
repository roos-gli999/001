package model

// AdminAccount 是管理后台的登录账号，随 server.json 一起持久化。
type AdminAccount struct {
	Username string `json:"username"`
	Salt     string `json:"salt"`
	Hash     string `json:"hash"`
}
