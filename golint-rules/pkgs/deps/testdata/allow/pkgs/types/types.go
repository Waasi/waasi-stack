package types

import "net/http"

type Config struct{}

type Deps struct {
	Config  Config
	Pointer *Config
	Client  *http.Client // want `Deps fields must be interfaces\. Define an interface in pkgs/types and have the implementation satisfy it\.`
}
