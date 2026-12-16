#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <moonbit.h>
#include <poll.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

MOONBIT_FFI_EXPORT
int32_t fse_uds_socket(void) {
  int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);
  return fd < 0 ? -errno : fd;
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_bind(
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
int32_t fse_uds_connect(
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
int32_t fse_uds_listen(int32_t fd, int32_t backlog) {
  int ret = listen(fd, backlog);
  return ret < 0 ? -errno : ret;
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_accept(int32_t fd) {
  int conn = accept4(fd, NULL, NULL, SOCK_NONBLOCK | SOCK_CLOEXEC);
  return conn < 0 ? -errno : conn;
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_close(int32_t fd) {
  return close(fd);
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_unlink_path(moonbit_bytes_t path, int32_t path_len) {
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
int64_t fse_uds_now_ns(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (int64_t)ts.tv_sec * 1000000000LL + (int64_t)ts.tv_nsec;
}

typedef struct {
  pthread_t thread;
  int listen_fd;
  int epfd;
  int stop_read;
  int stop_write;
  int event_read;
  int event_write;
} Acceptor;

static void *acceptor_main(void *arg) {
  Acceptor *acceptor = (Acceptor *)arg;
  struct epoll_event events[2];
  for (;;) {
    int count = epoll_wait(acceptor->epfd, events, 2, -1);
    if (count < 0) {
      if (errno == EINTR) {
        continue;
      }
      break;
    }
    int stopped = 0;
    for (int i = 0; i < count; i++) {
      int fd = events[i].data.fd;
      if (fd == acceptor->stop_read) {
        stopped = 1;
        break;
      }
      if (fd == acceptor->listen_fd) {
        ssize_t written = send(acceptor->event_write, "a", 1, MSG_NOSIGNAL);
        if (written < 0 && errno == EPIPE) {
          stopped = 1;
          break;
        }
      }
    }
    if (stopped) {
      break;
    }
  }
  return NULL;
}

static int32_t close_if_valid(int32_t fd) {
  return fd >= 0 ? close(fd) : 0;
}

MOONBIT_FFI_EXPORT
int64_t fse_uds_acceptor_start(int32_t listen_fd) {
  Acceptor *acceptor = calloc(1, sizeof(Acceptor));
  if (acceptor == NULL) {
    return -ENOMEM;
  }
  acceptor->listen_fd = listen_fd;
  acceptor->epfd = -1;
  acceptor->stop_read = -1;
  acceptor->stop_write = -1;
  acceptor->event_read = -1;
  acceptor->event_write = -1;

  int stop_pipe[2];
  int event_pipe[2];
  if (pipe2(stop_pipe, O_CLOEXEC) < 0) {
    int err = errno;
    free(acceptor);
    return -err;
  }
  acceptor->stop_read = stop_pipe[0];
  acceptor->stop_write = stop_pipe[1];
  if (socketpair(AF_UNIX, SOCK_SEQPACKET | SOCK_NONBLOCK | SOCK_CLOEXEC, 0, event_pipe) < 0) {
    int err = errno;
    close_if_valid(acceptor->stop_read);
    close_if_valid(acceptor->stop_write);
    free(acceptor);
    return -err;
  }
  acceptor->event_read = event_pipe[0];
  acceptor->event_write = event_pipe[1];

  acceptor->epfd = epoll_create1(EPOLL_CLOEXEC);
  if (acceptor->epfd < 0) {
    int err = errno;
    close_if_valid(acceptor->stop_read);
    close_if_valid(acceptor->stop_write);
    close_if_valid(acceptor->event_read);
    close_if_valid(acceptor->event_write);
    free(acceptor);
    return -err;
  }

  struct epoll_event event;
  memset(&event, 0, sizeof(event));
  event.events = EPOLLIN | EPOLLET;
  event.data.fd = listen_fd;
  if (epoll_ctl(acceptor->epfd, EPOLL_CTL_ADD, listen_fd, &event) < 0) {
    int err = errno;
    close_if_valid(acceptor->epfd);
    close_if_valid(acceptor->stop_read);
    close_if_valid(acceptor->stop_write);
    close_if_valid(acceptor->event_read);
    close_if_valid(acceptor->event_write);
    free(acceptor);
    return -err;
  }
  memset(&event, 0, sizeof(event));
  event.events = EPOLLIN;
  event.data.fd = acceptor->stop_read;
  if (epoll_ctl(acceptor->epfd, EPOLL_CTL_ADD, acceptor->stop_read, &event) < 0) {
    int err = errno;
    close_if_valid(acceptor->epfd);
    close_if_valid(acceptor->stop_read);
    close_if_valid(acceptor->stop_write);
    close_if_valid(acceptor->event_read);
    close_if_valid(acceptor->event_write);
    free(acceptor);
    return -err;
  }

  int ret = pthread_create(&acceptor->thread, NULL, acceptor_main, acceptor);
  if (ret != 0) {
    close_if_valid(acceptor->epfd);
    close_if_valid(acceptor->stop_read);
    close_if_valid(acceptor->stop_write);
    close_if_valid(acceptor->event_read);
    close_if_valid(acceptor->event_write);
    free(acceptor);
    return -ret;
  }
  return (int64_t)(intptr_t)acceptor;
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_acceptor_event_read(int64_t acceptor_ptr) {
  Acceptor *acceptor = (Acceptor *)(intptr_t)acceptor_ptr;
  return acceptor == NULL ? -EINVAL : acceptor->event_read;
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_acceptor_close(int64_t acceptor_ptr) {
  Acceptor *acceptor = (Acceptor *)(intptr_t)acceptor_ptr;
  if (acceptor == NULL) {
    return -EINVAL;
  }
  ssize_t ignored = write(acceptor->stop_write, "s", 1);
  (void)ignored;
  int ret = pthread_join(acceptor->thread, NULL);
  close_if_valid(acceptor->epfd);
  close_if_valid(acceptor->stop_read);
  close_if_valid(acceptor->stop_write);
  close_if_valid(acceptor->event_write);
  free(acceptor);
  return ret == 0 ? 0 : -ret;
}

typedef struct {
  int event_write;
  struct sockaddr_un addr;
} ConnectJob;

static void encode_i32_le(uint8_t *dst, int32_t value) {
  uint32_t bits = (uint32_t)value;
  dst[0] = (uint8_t)(bits & 0xff);
  dst[1] = (uint8_t)((bits >> 8) & 0xff);
  dst[2] = (uint8_t)((bits >> 16) & 0xff);
  dst[3] = (uint8_t)((bits >> 24) & 0xff);
}

static void *connect_job_main(void *arg) {
  ConnectJob *job = (ConnectJob *)arg;
  int result = 0;
  int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
  if (fd < 0) {
    result = errno;
  } else {
    int ret;
    do {
      ret = connect(fd, (struct sockaddr *)&job->addr, sizeof(job->addr));
    } while (ret < 0 && errno == EINTR);
    if (ret < 0) {
      result = errno;
      close(fd);
      fd = -1;
    } else {
      int flags = fcntl(fd, F_GETFL);
      if (flags < 0 || fcntl(fd, F_SETFL, flags | O_NONBLOCK) < 0) {
        result = errno;
        close(fd);
        fd = -1;
      }
    }
  }

  uint8_t encoded[8];
  encode_i32_le(encoded, result);
  encode_i32_le(encoded + 4, fd);
  ssize_t ignored = send(job->event_write, encoded, sizeof(encoded), MSG_NOSIGNAL);
  (void)ignored;
  close(job->event_write);
  free(job);
  return NULL;
}

MOONBIT_FFI_EXPORT
int32_t fse_uds_connect_start(moonbit_bytes_t path, int32_t path_len) {
  ConnectJob *job = calloc(1, sizeof(ConnectJob));
  if (job == NULL) {
    return -ENOMEM;
  }
  memset(&job->addr, 0, sizeof(job->addr));
  job->addr.sun_family = AF_UNIX;
  if (path_len < 0 || path_len >= (int32_t)sizeof(job->addr.sun_path)) {
    free(job);
    return -EINVAL;
  }
  memcpy(job->addr.sun_path, path, path_len);
  job->addr.sun_path[path_len] = '\0';

  int event_pipe[2];
  if (socketpair(AF_UNIX, SOCK_SEQPACKET | SOCK_NONBLOCK | SOCK_CLOEXEC, 0, event_pipe) < 0) {
    int err = errno;
    free(job);
    return -err;
  }
  job->event_write = event_pipe[1];

  pthread_t thread;
  int ret = pthread_create(&thread, NULL, connect_job_main, job);
  if (ret != 0) {
    close_if_valid(event_pipe[0]);
    close_if_valid(event_pipe[1]);
    free(job);
    return -ret;
  }
  pthread_detach(thread);
  return event_pipe[0];
}
