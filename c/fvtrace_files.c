// Lean FFI: the one file operation Fvtrace.Replace needs that Lean 4.37's library lacks, a new file
// written under another file's owner + permissions (`IO.FS.Metadata` carries neither). The calling
// convention is c/fvtrace_digest.c's; gate stage `c-abi` holds it.
#include <lean/lean.h>

#ifdef _WIN32

// Never called: a new file takes the access list of its folder there (Replace.writeNew).
LEAN_EXPORT lean_obj_res fvtrace_write_like(b_lean_obj_arg path, b_lean_obj_arg like,
                                            b_lean_obj_arg body) {
  (void)path;
  (void)like;
  (void)body;
  return lean_io_result_mk_error(lean_mk_io_user_error(lean_mk_string("not a POSIX system")));
}

#else

#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

// Gives the open file the owner, group + mode of `old`: 0 | errno.
static int copy_access(int fd, const struct stat *old) {
  mode_t mode = old->st_mode & 0777;
  // Root alone gives a file away; a group this user is not in cannot be kept either: then no group
  // reads the file, since the mode's group bits would admit this user's own group.
  if (fchown(fd, old->st_uid, old->st_gid) != 0 && fchown(fd, (uid_t)-1, old->st_gid) != 0) {
    mode &= 0707;
  }
  return fchmod(fd, mode) == 0 ? 0 : errno;
}

static int write_all(int fd, const char *bytes, size_t size) {
  while (size > 0) {
    ssize_t n = write(fd, bytes, size);
    if (n < 0 && errno == EINTR) continue;
    if (n < 0) return errno;
    bytes += n;
    size -= (size_t)n;
  }
  return 0;
}

// 0 | errno. One descriptor from the exclusive open to the last byte: a second open by name could
// meet a link that another user of the folder put there. The file is private from its first moment:
// an open by another user before its owner + mode are set would read what is written later.
static int write_like(const char *path, const char *like, const char *bytes, size_t size) {
  struct stat old;
  int replaces = stat(like, &old) == 0;
  if (!replaces && errno != ENOENT) return errno;
  int fd = open(path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, replaces ? 0600 : 0666);
  if (fd < 0) return errno;
  int err = replaces ? copy_access(fd, &old) : 0;
  if (err == 0) err = write_all(fd, bytes, size);
  if (close(fd) != 0 && err == 0) err = errno;
  if (err != 0) unlink(path);
  return err;
}

// Fvtrace.Replace.writeLikePosix : @& String → @& String → @& String → IO Unit
LEAN_EXPORT lean_obj_res fvtrace_write_like(b_lean_obj_arg path, b_lean_obj_arg like,
                                            b_lean_obj_arg body) {
  int err = write_like(lean_string_cstr(path), lean_string_cstr(like), lean_string_cstr(body),
                       lean_string_size(body) - 1);
  if (err != 0) return lean_io_result_mk_error(lean_decode_io_error(err, path));
  return lean_io_result_mk_ok(lean_box(0));
}

#endif
