#include <errno.h>
#include <signal.h>
#include <spawn.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;

static volatile sig_atomic_t g_child_pid = 0;
static volatile sig_atomic_t g_stop_requested = 0;

static void forward_signal(int sig) {
  pid_t pid = (pid_t)g_child_pid;
  if (pid > 0) {
    kill(pid, sig);
  } else {
    g_stop_requested = 1;
  }
}

static bool is_valid_comin_path(const char *path) {
  static const char prefix[] = "/nix/store/";
  static const char suffix[] = "/bin/comin";
  const size_t prefix_len = sizeof(prefix) - 1;
  const size_t suffix_len = sizeof(suffix) - 1;
  const size_t path_len = strlen(path);

  if (path_len <= prefix_len + suffix_len) {
    return false;
  }
  if (strncmp(path, prefix, prefix_len) != 0) {
    return false;
  }
  if (strcmp(path + path_len - suffix_len, suffix) != 0) {
    return false;
  }

  const char *entry = path + prefix_len;
  const size_t entry_len = path_len - prefix_len - suffix_len;
  if (entry_len == 0) {
    return false;
  }
  if ((entry_len == 1 && entry[0] == '.') ||
      (entry_len == 2 && entry[0] == '.' && entry[1] == '.')) {
    return false;
  }
  for (size_t i = 0; i < entry_len; i++) {
    if (entry[i] == '/') {
      return false;
    }
  }
  return true;
}

int main(int argc, char *argv[]) {
  if (geteuid() != 0) {
    fprintf(stderr, "comin-launcher: must be run as root\n");
    return 1;
  }

  if (argc < 2 || !is_valid_comin_path(argv[1])) {
    fprintf(stderr,
            "comin-launcher: expected /nix/store/<entry>/bin/comin [args...]\n");
    return 1;
  }

  struct sigaction sa;
  memset(&sa, 0, sizeof(sa));
  sa.sa_handler = forward_signal;
  sigemptyset(&sa.sa_mask);

  static const int signals[] = {SIGTERM, SIGINT, SIGHUP, SIGUSR1, SIGUSR2};
  for (size_t i = 0; i < sizeof(signals) / sizeof(signals[0]); i++) {
    if (sigaction(signals[i], &sa, NULL) != 0) {
      fprintf(stderr, "comin-launcher: sigaction(%d) failed: %s\n", signals[i],
              strerror(errno));
      return 1;
    }
  }

  struct stat st;
  while (stat("/nix/store", &st) != 0) {
    if (g_stop_requested) {
      return 0;
    }
    sleep(1);
  }

  if (g_stop_requested) {
    return 0;
  }

  pid_t pid = 0;
  int rc = posix_spawn(&pid, argv[1], NULL, NULL, &argv[1], environ);
  if (rc != 0) {
    fprintf(stderr, "comin-launcher: posix_spawn(%s) failed: %s\n", argv[1],
            strerror(rc));
    return 1;
  }

  g_child_pid = pid;
  if (g_stop_requested) {
    kill(pid, SIGTERM);
  }

  int status = 0;
  while (waitpid(pid, &status, 0) < 0) {
    if (errno == EINTR) {
      continue;
    }
    fprintf(stderr, "comin-launcher: waitpid failed: %s\n", strerror(errno));
    return 1;
  }

  if (WIFEXITED(status)) {
    return WEXITSTATUS(status);
  }
  if (WIFSIGNALED(status)) {
    return 128 + WTERMSIG(status);
  }
  return 1;
}
