package sample
import "testing"
func TestGroup(t *testing.T) {
 t.Run("fast", func(t *testing.T){ t.Parallel() })
 t.Run("later", func(t *testing.T){ t.Skip() })
}
