package events

import "example.com/sample/types"

type Publisher interface {
	Publish(item types.Item) error // want `Item is data that this interface exchanges`
}
