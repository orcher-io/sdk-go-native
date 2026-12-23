// Command platform names the platform a library was built for, such as
// linux_musl_arm64, from the library's own header.
//
//	go run scripts/platform.go <library>
package main

import (
	"debug/elf"
	"debug/macho"
	"debug/pe"
	"errors"
	"fmt"
	"log"
	"os"
	"slices"
)

func main() {
	log.SetFlags(0)
	if len(os.Args) != 2 {
		log.Fatal("usage: platform <library>")
	}
	name, err := platform(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	fmt.Println(name)
}

func platform(path string) (string, error) {
	if f, err := elf.Open(path); err == nil {
		defer f.Close()
		arch := map[elf.Machine]string{elf.EM_X86_64: "amd64", elf.EM_AARCH64: "arm64"}[f.Machine]
		libraries, err := f.ImportedLibraries()
		switch {
		case err != nil:
			return "", err
		case f.Type != elf.ET_DYN || arch == "":
			return "", fmt.Errorf("an ELF file of type %v for %v", f.Type, f.Machine)
		case slices.Contains(libraries, "libc.so.6"):
			return "linux_" + arch, nil
		case slices.Contains(libraries, "libc.so"):
			return "linux_musl_" + arch, nil
		}
		return "", fmt.Errorf("an ELF file that needs %q, no known C library", libraries)
	}
	if f, err := macho.Open(path); err == nil {
		defer f.Close()
		arch := map[macho.Cpu]string{macho.CpuAmd64: "amd64", macho.CpuArm64: "arm64"}[f.Cpu]
		if f.Type != macho.TypeDylib || arch == "" {
			return "", fmt.Errorf("a Mach-O file of type %v for %v", f.Type, f.Cpu)
		}
		return "darwin_" + arch, nil
	}
	if f, err := pe.Open(path); err == nil {
		defer f.Close()
		arch := map[uint16]string{pe.IMAGE_FILE_MACHINE_AMD64: "amd64", pe.IMAGE_FILE_MACHINE_ARM64: "arm64"}[f.Machine]
		if f.Characteristics&pe.IMAGE_FILE_DLL == 0 || arch == "" {
			return "", fmt.Errorf("a PE file with characteristics %#x for machine %#x", f.Characteristics, f.Machine)
		}
		return "windows_" + arch, nil
	}
	return "", errors.New("not a library")
}
