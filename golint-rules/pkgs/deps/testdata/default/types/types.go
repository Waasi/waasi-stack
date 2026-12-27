package types

import (
	"bytes"
	"io"
)

type Store interface{ Get() string }

type StoreAlias = Store

type Config struct{}

type Deps struct {
	Store
	Aliased StoreAlias
	Output  io.Writer
	Inline  interface{ Close() error }
	Config  Config        // want `Deps fields must be interfaces\. Define an interface in types/ and have the implementation satisfy it\.`
	Buffer  *bytes.Buffer // want `Deps fields must be interfaces\. Define an interface in types/ and have the implementation satisfy it\.`
	Stores  []Store       // want `Deps fields must be interfaces\. Define an interface in types/ and have the implementation satisfy it\.`
	Hook    func()        // want `Deps fields must be interfaces\. Define an interface in types/ and have the implementation satisfy it\.`
}

type Other struct {
	Config Config
}
