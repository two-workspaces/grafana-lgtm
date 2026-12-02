// drop-file-cache drops the kernel's page cache for every regular file under the
// given directories.
//
// Railway counts cached file pages as the service's memory, and with no memory
// pressure the kernel never frees them: Prometheus, Loki and Tempo writing to the
// volume would keep showing as hundreds of MB. POSIX_FADV_DONTNEED needs no
// privileges; pages that running programs have mapped stay cached. (The image has
// no Python, so this is the Go version of our usual drop-file-cache script.)
package main

import (
	"io/fs"
	"os"
	"path/filepath"
	"syscall"
)

const fadvDontNeed = 4 // POSIX_FADV_DONTNEED on Linux

func main() {
	for _, root := range os.Args[1:] {
		filepath.WalkDir(root, func(path string, d fs.DirEntry, err error) error {
			if err != nil || !d.Type().IsRegular() {
				return nil
			}
			fd, err := syscall.Open(path, syscall.O_RDONLY|syscall.O_NOFOLLOW|syscall.O_NONBLOCK|syscall.O_CLOEXEC, 0)
			if err != nil {
				return nil
			}
			syscall.Syscall6(syscall.SYS_FADVISE64, uintptr(fd), 0, 0, fadvDontNeed, 0, 0)
			syscall.Close(fd)
			return nil
		})
	}
}
