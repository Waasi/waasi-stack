package nosleep

const (
	guidance = "If you're waiting for something to happen, wait on it directly: " +
		"a channel, sync.WaitGroup, or context with a deadline. " +
		"If you need a delay between retries, use a ticker or timer with ctx. " +
		"In tests, poll with a deadline instead of sleeping"
	sleepMessage = "don't use time.Sleep. " + guidance
	afterMessage = "don't use a bare <-time.After as a sleep. " + guidance
)
