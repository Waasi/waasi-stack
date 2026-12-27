package memory

type row struct{}

type scanner interface{ Scan() row }

func New() scanner { return nil }
