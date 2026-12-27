package types

func ParseStatus(text string) Status { return Status(text) } // want `types/ holds only type declarations\. Move business rules to pkgs/models and helpers to pkgs/utils\.`

func (s Status) String() string { return string(s) } // want `types/ holds only type declarations\.`
