# PR #17 validation comment — Draft (not posted)

I tested this PR against the same upstream baseline (`249034c`) on linux/amd64. The shared downloads and resolved APT package versions matched. Both Docker builds exited 0, but the baseline archive returned HTTP 404 and its image contained no native `.bin` or `.so` files. With this PR, the image contained 92 binaries and 13 shared objects, and the required pcapInt and p4emu artifacts passed the static checks.

The PR image reported freeRtr v26.12.6-cur and started under Docker and Containerlab v0.83.0 (rare kind). Management CLI access over IPv4 and IPv6 and bidirectional IPv4/IPv6 traffic over one link passed with pcapInt and p4emu. These results cover the tested amd64 configuration. Build failure propagation, Docker graceful shutdown, and startup edits on individual configuration-file bind mounts remain separate issues.
