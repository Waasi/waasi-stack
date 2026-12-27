package types

import "bytes"

type Config struct{}

type Deps struct {
	Config  Config
	Pointer *Config
	Buffer  *bytes.Buffer // want `Deps fields must be interfaces\. Define an interface in types/ and have the implementation satisfy it\.`
}
