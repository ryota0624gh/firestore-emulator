#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <moonbit.h>
#include <poll.h>
#include <stddef.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <signal.h>
#include <time.h>

MOONBIT_FFI_EXPORT
int32_t router_worker_errno_eagain(void) {
  return EAGAIN;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_errno_eintr(void) {
  return EINTR;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_errno_einprogress(void) {
  return EINPROGRESS;
}

static int32_t configure_socket_fd(int fd) {
  int fd_flags = fcntl(fd, F_GETFD, 0);
  if (fd_flags < 0) {
    return -errno;
  }
  if (fcntl(fd, F_SETFD, fd_flags | FD_CLOEXEC) < 0) {
    return -errno;
  }
  int status_flags = fcntl(fd, F_GETFL, 0);
  if (status_flags < 0) {
    return -errno;
  }
  if (fcntl(fd, F_SETFL, status_flags | O_NONBLOCK) < 0) {
    return -errno;
  }
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_unix_socket(void) {
  int fd = socket(AF_UNIX, SOCK_STREAM, 0);
  if (fd < 0) {
    return -errno;
  }
  int32_t ret = configure_socket_fd(fd);
  if (ret < 0) {
    close(fd);
    return ret;
  }
  return fd;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_unix_bind(
  int32_t fd,
  moonbit_bytes_t path,
  int32_t path_len
) {
  struct sockaddr_un addr;
  memset(&addr, 0, sizeof(addr));
  addr.sun_family = AF_UNIX;
  if (path_len < 0 || path_len >= (int32_t)sizeof(addr.sun_path)) {
    return -EINVAL;
  }
  memcpy(addr.sun_path, path, path_len);
  addr.sun_path[path_len] = '\0';
  int ret = bind(fd, (struct sockaddr *)&addr, sizeof(addr));
  return ret < 0 ? -errno : ret;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_unix_connect(
  int32_t fd,
  moonbit_bytes_t path,
  int32_t path_len
) {
  struct sockaddr_un addr;
  memset(&addr, 0, sizeof(addr));
  addr.sun_family = AF_UNIX;
  if (path_len < 0 || path_len >= (int32_t)sizeof(addr.sun_path)) {
    return -EINVAL;
  }
  memcpy(addr.sun_path, path, path_len);
  addr.sun_path[path_len] = '\0';
  int ret = connect(fd, (struct sockaddr *)&addr, sizeof(addr));
  return ret < 0 ? -errno : ret;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_connect_ready(int32_t fd) {
  struct pollfd pfd;
  pfd.fd = fd;
  pfd.events = POLLOUT;
  pfd.revents = 0;
  int ret = poll(&pfd, 1, 0);
  if (ret < 0) {
    return -errno;
  }
  if (ret == 0) {
    return -EAGAIN;
  }
  int err = 0;
  socklen_t len = sizeof(err);
  if (getsockopt(fd, SOL_SOCKET, SO_ERROR, &err, &len) < 0) {
    return -errno;
  }
  return err == 0 ? 0 : -err;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_unix_listen(int32_t fd, int32_t backlog) {
  int ret = listen(fd, backlog);
  return ret < 0 ? -errno : ret;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_unix_accept(int32_t fd) {
  int conn = accept(fd, NULL, NULL);
  if (conn < 0) {
    return -errno;
  }
  int32_t ret = configure_socket_fd(conn);
  if (ret < 0) {
    close(conn);
    return ret;
  }
  return conn;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_read(int32_t fd, char *buf, int32_t offset, int32_t len) {
  ssize_t ret = read(fd, buf + offset, len);
  return ret < 0 ? -errno : (int32_t)ret;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_write(int32_t fd, char *buf, int32_t offset, int32_t len) {
  ssize_t ret = write(fd, buf + offset, len);
  return ret < 0 ? -errno : (int32_t)ret;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_close(int32_t fd) {
  return close(fd);
}

MOONBIT_FFI_EXPORT
int32_t router_worker_unlink_path(moonbit_bytes_t path, int32_t path_len) {
  char buf[sizeof(((struct sockaddr_un *)0)->sun_path)];
  if (path_len < 0 || path_len >= (int32_t)sizeof(buf)) {
    return -EINVAL;
  }
  memcpy(buf, path, path_len);
  buf[path_len] = '\0';
  int ret = unlink(buf);
  return ret < 0 ? -errno : ret;
}

MOONBIT_FFI_EXPORT
int64_t router_worker_now_ns(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (int64_t)ts.tv_sec * 1000000000LL + (int64_t)ts.tv_nsec;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_cpu_count(void) {
  long n = sysconf(_SC_NPROCESSORS_ONLN);
  return n < 1 ? 1 : (int32_t)n;
}

MOONBIT_FFI_EXPORT
int32_t router_worker_kill_pid(int32_t pid) {
  return kill(pid, SIGKILL) < 0 ? -errno : 0;
}
