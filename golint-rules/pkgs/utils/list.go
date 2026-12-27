package utils

import "strings"

// ParseSet turns a comma-separated list into a set, ignoring spaces and empty
// items.
func ParseSet(list string) map[string]bool {
	set := map[string]bool{}
	for item := range strings.SplitSeq(list, ",") {
		if item = strings.TrimSpace(item); item != "" {
			set[item] = true
		}
	}
	return set
}
