package models

type Item struct{}

type Filter struct{}

func (Filter) Matches(Item) bool { return true }
