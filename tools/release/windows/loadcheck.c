/* The load check of the Windows native libraries (tools/release/native.sh --platform=windows, FEAT.418 R5a):
 * loadcheck.exe <dll> <entry symbol> [<dll> <entry symbol> ...] LoadLibrary()s each DLL, as Godot does, and looks up
 * its GDExtension entry symbol. Exit 0 when every DLL loads and has its symbol. Run beside the DLLs (on Windows, or
 * under wine). */
#include <stdio.h>
#include <windows.h>

int main(int argc, char **argv) {
    if (argc < 3 || argc % 2 == 0) {
        fprintf(stderr, "usage: loadcheck.exe <dll> <entry symbol> [...]\n");
        return 2;
    }
    int failed = 0;
    for (int i = 1; i + 1 < argc; i += 2) {
        HMODULE module = LoadLibraryA(argv[i]);
        if (!module) {
            printf("loadcheck: %s does not load (error %lu)\n", argv[i], (unsigned long)GetLastError());
            failed = 1;
            continue;
        }
        FARPROC entry = GetProcAddress(module, argv[i + 1]);
        if (!entry) {
            printf("loadcheck: %s loads but has no %s\n", argv[i], argv[i + 1]);
            failed = 1;
            continue;
        }
        printf("loadcheck: %s loads, %s found\n", argv[i], argv[i + 1]);
    }
    return failed;
}
