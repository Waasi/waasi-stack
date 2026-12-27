package types

import (
	"context"

	"example.com/sample/pkgs/models"
)

type Item struct{}

type Status string

type ModelAlias = models.Item

type Visitor func(models.Item) error

type Config struct{ URL string }

type GoodStore interface {
	Create(ctx context.Context, item models.Item) error
	List(filter *models.Filter) ([]models.Item, error)
	Each(visit Visitor) error
	Aliased() ModelAlias
	Nested() GoodStore
}

type BadStore interface {
	GoodStore
	Save(item Item) error             // want `Item is data that this interface exchanges, so it is a model\. Move it to pkgs/models\.`
	Find(status Status) error         // want `Status is data that this interface exchanges`
	All() (map[string][]*Item, error) // want `Item is data that this interface exchanges`
}

type Generic[T any] interface {
	Get() T
}

type Deps struct {
	Store  GoodStore
	Config Config
}
