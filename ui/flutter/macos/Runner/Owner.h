#pragma once

#include <arpa/inet.h>
#include <libproc.h>
#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

// Pin the state-file PID to the selected executable, effective user and
// live IPv4 loopback listener before sending the API cookie. No shell or
// command output is involved, including during SSE reconnection.
static inline bool managerOwner(int pid, int port, const char *exe) {
    if (pid <= 0 || port < 1 || port > 65535 || !exe || exe[0] != '/') return false;
    struct proc_bsdinfo first = {0}, last = {0};
    struct stat file = {0};
    char path[PROC_PIDPATHINFO_MAXSIZE] = {0};
    if (proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &first, sizeof(first)) != sizeof(first) ||
        first.pbi_uid != geteuid() || first.pbi_pid != (uint32_t)pid ||
        proc_pidpath(pid, path, sizeof(path)) <= 0 || strcmp(path, exe) != 0 ||
        lstat(exe, &file) != 0 || !S_ISREG(file.st_mode)) return false;

    const int size = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, NULL, 0);
    if (size <= 0 || size > (1 << 20)) return false;
    const int capacity = size + 32 * sizeof(struct proc_fdinfo);
    struct proc_fdinfo *fds = malloc(capacity);
    if (!fds) return false;
    int bytes = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, fds, capacity);
    bool found = false;
    for (int i = 0; bytes > 0 && i < bytes / (int)sizeof(*fds); ++i) {
        if (fds[i].proc_fdtype != PROX_FDTYPE_SOCKET) continue;
        struct socket_fdinfo socket = {0};
        if (proc_pidfdinfo(pid, fds[i].proc_fd, PROC_PIDFDSOCKETINFO, &socket, sizeof(socket)) != sizeof(socket))
            continue;
        const struct socket_info *s = &socket.psi;
        const struct tcp_sockinfo *tcp = &s->soi_proto.pri_tcp;
        if (s->soi_family == AF_INET && s->soi_kind == SOCKINFO_TCP &&
            tcp->tcpsi_state == TSI_S_LISTEN &&
            ntohs((uint16_t)tcp->tcpsi_ini.insi_lport) == port &&
            ntohl(tcp->tcpsi_ini.insi_laddr.ina_46.i46a_addr4.s_addr) == INADDR_LOOPBACK) {
            found = true;
            break;
        }
    }
    free(fds);
    return found && proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &last, sizeof(last)) == sizeof(last) &&
        last.pbi_start_tvsec == first.pbi_start_tvsec && last.pbi_start_tvusec == first.pbi_start_tvusec &&
        last.pbi_uid == first.pbi_uid;
}
