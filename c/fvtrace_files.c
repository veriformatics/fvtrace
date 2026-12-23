// Lean FFI: the one file operation Fvtrace.Replace needs that Lean 4.37's library lacks, a new file
// under another file's owner + permissions (`IO.FS.Metadata` carries neither). The calling
// convention is c/fvtrace_digest.c's; gate stage `c-abi` holds it.
#include <lean/lean.h>

#ifdef _WIN32

// Never called: a new file takes the access list of its folder there (Replace.createLike).
LEAN_EXPORT lean_obj_res fvtrace_create_like(b_lean_obj_arg path, b_lean_obj_arg like) {
  (void)path;
  (void)like;
  return lean_io_result_mk_error(lean_mk_io_user_error(lean_mk_string("not a POSIX system")));
}

#else

#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

// 0 | errno. The file is private from its first moment: another user's open during the change of
// owner + mode would keep reading what is written later.
static int create_like(const char *path, const char *like) {
  struct stat old;
  int fd;
  int err = 0;
  if (stat(like, &old) != 0) {
    if (errno != ENOENT) return errno;
    fd = open(path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0666);
    if (fd < 0) return errno;
  } else {
    mode_t mode = old.st_mode & 0777;
    fd = open(path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600);
    if (fd < 0) return errno;
    // Root alone gives a file away; a group this user is not in cannot be kept either: then no
    // group reads the file, since the mode's group bits would admit this user's own group.
    if (fchown(fd, old.st_uid, old.st_gid) != 0 && fchown(fd, (uid_t)-1, old.st_gid) != 0) {
      mode &= 0707;
    }
    if (fchmod(fd, mode) != 0) err = errno;
  }
  if (close(fd) != 0 && err == 0) err = errno;
  if (err != 0) unlink(path);
  return err;
}

// Fvtrace.Replace.createLikePosix : @& String → @& String → IO Unit
LEAN_EXPORT lean_obj_res fvtrace_create_like(b_lean_obj_arg path, b_lean_obj_arg like) {
  int err = create_like(lean_string_cstr(path), lean_string_cstr(like));
  if (err != 0) return lean_io_result_mk_error(lean_decode_io_error(err, path));
  return lean_io_result_mk_ok(lean_box(0));
}

#endif
