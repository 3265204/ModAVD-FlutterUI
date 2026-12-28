package root

import (
	"context"
	"testing"
	"testing/synctest"
	"time"

	"modavd/internal/errs"
	"modavd/internal/testutil"
)

// The advertised deadline may precede delivery of the context timer.
type lateMetadataContext struct {
	context.Context
	deadline time.Time
}

func (c lateMetadataContext) Deadline() (time.Time, bool) { return c.deadline, true }

func TestMetadataLockDeadlines(t *testing.T) {
	r, err := New(testutil.TempDir(t))
	if err != nil {
		t.Fatal(err)
	}
	held, ok, err := lockFile(r.MetadataPath()+".lock", time.Second)
	if err != nil || !ok {
		t.Fatalf("hold metadata lock: held %v, error %v", ok, err)
	}
	defer held.unlock()

	t.Run("caller timer delivered late", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			ctx, cancel := context.WithTimeout(t.Context(), 400*time.Millisecond)
			defer cancel()
			l, err := r.lockMetadata(lateMetadataContext{ctx, time.Now().Add(50 * time.Millisecond)})
			defer l.unlock()
			if l != nil || err != context.DeadlineExceeded {
				t.Fatalf("shorter caller deadline: held %v, error %v", l != nil, err)
			}
		})
	})
	t.Run("caller cancels while timer is pending", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			ctx, cancel := context.WithCancel(t.Context())
			defer cancel()
			timer := time.AfterFunc(100*time.Millisecond, cancel)
			defer timer.Stop()
			l, err := r.lockMetadata(lateMetadataContext{ctx, time.Now().Add(50 * time.Millisecond)})
			defer l.unlock()
			if l != nil || err != context.Canceled {
				t.Fatalf("caller cancelled: held %v, error %v", l != nil, err)
			}
		})
	})
	t.Run("lock timeout expires first", func(t *testing.T) {
		synctest.Test(t, func(t *testing.T) {
			ctx, cancel := context.WithTimeout(t.Context(), 2*metadataLockWait)
			defer cancel()
			l, err := r.lockMetadata(ctx)
			defer l.unlock()
			if l != nil || errs.CodeOf(err) != errs.Busy || ctx.Err() != nil {
				t.Fatalf("lock wait elapsed: held %v, error %v, caller %v", l != nil, err, ctx.Err())
			}
		})
	})
}
