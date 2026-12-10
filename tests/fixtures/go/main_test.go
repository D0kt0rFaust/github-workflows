package main

import "testing"

func TestGreeting(t *testing.T) {
	if got := greeting(); got != "hello from Go" {
		t.Fatalf("greeting() = %q", got)
	}
}
