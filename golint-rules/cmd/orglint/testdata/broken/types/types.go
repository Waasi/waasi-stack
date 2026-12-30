package types

import "example.com/broken/pkgs/store"

type Deps struct {
	Store store.Store
}

func New() Deps { return Deps{} }
