package types

import "net/http"

type Store interface{ Get() string }

type StoreAlias = Store

type Config struct{}

type Deps struct {
	Store
	Aliased StoreAlias
	Handler http.Handler
	Inline  interface{ Close() error }
	Config  Config       // want `Deps fields must be interfaces\. Define an interface in pkgs/types and have the implementation satisfy it\.`
	Client  *http.Client // want `Deps fields must be interfaces\. Define an interface in pkgs/types and have the implementation satisfy it\.`
	Stores  []Store      // want `Deps fields must be interfaces\. Define an interface in pkgs/types and have the implementation satisfy it\.`
	Hook    func()       // want `Deps fields must be interfaces\. Define an interface in pkgs/types and have the implementation satisfy it\.`
}

type Other struct {
	Config Config
}
