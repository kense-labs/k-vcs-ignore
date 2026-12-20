import std;
import vcs_ignore from "..";
import os;

fn fixture(root: const u8[:], args: const u8[:]) {
    let cmd = str("git\0-c\0user.name=Fixture\0-c\0user.email=fixture@example.org\0-c\0commit.gpgSign=false\0", args, "\0\0");
    let id = proc_spawn_ex(cmd, root, "", true, "", false, false); assert(id > 0); defer proc_close(id); assert(proc_wait(id) == 0);
}
recursive fn cleanup(root: const u8[:]) {
    var entries: u8[..65535] = ""; { var data = str(""); assert(list_dir(root, data)); entries = data[..]; }
    var i = 0;
    while i < entries.len {
        let a = i; while i < entries.len && entries[i] != 10 { i += 1; }
        let name = entries[a..i]; i += 1; if name.len == 0 { continue; }
        var entry: u8[..4095] = ""; { let path = str(root, "/", name); entry = path[..]; }
        if stat_kind(entry, false) == 2 { cleanup(entry); } else { assert(delete_file(entry)); }
    }
    assert(delete_dir(root));
}
fn main() {
    var temp = str(""); assert(temp_dir(temp)); let dir = str(temp, "/ignore-", random_seed()); assert(make_dir(dir)); defer cleanup(dir);
    fixture(dir, "init\0-q\0-b\0main");
    let config = str(dir, "/.gitignore"); let start = str(dir, "/中文"); let end = str(dir, "/中文.log");
    let lines = "# notes\n*.log\n!important.log\n/cache/\n!cache/keep\nsrc/**/tmp?.[ch]\n\\#file\n";
    assert(write_file(config, lines));
    var result = vcs_ignore::Decision { .. };
    assert(vcs_ignore::at_head(dir, "中文", false, result) == 2);
    assert(write_file(start, "tracked")); fixture(dir, "add\0."); fixture(dir, "commit\0-qm\0first");
    assert(vcs_ignore::at_head(dir, "中文", false, result) == 0 && !result.ignored);
    fixture(dir, "checkout\0-qb\0topic"); fixture(dir, "mv\0中文\0中文.log"); fixture(dir, "commit\0-qm\0rename");
    assert(vcs_ignore::at_head(dir, "中文.log", false, result) == 0 && result.ignored && result.line == 2);
    fixture(dir, "checkout\0-q\0main"); fixture(dir, "merge\0--no-ff\0-q\0-m\0merge\0topic");
    for path in ["cache/keep", "src/tmp1.c", "src/a/b/tmp9.h", "#file", "中文.log"] {
        assert(vcs_ignore::at_head(dir, path, false, result) == 0 && result.ignored);
    }
    var other = vcs_ignore::Decision { .. };
    assert(vcs_ignore::matches_path(lines, "important.log", false, other) == 0 && !other.ignored);
    assert(vcs_ignore::matches_path(lines, "a/cache/x", false, other) == 0 && !other.ignored);
    assert(vcs_ignore::matches_path(lines, "../outside", false, result) == 1 && result.ignored && result.line == 2);
    assert(vcs_ignore::ignore_diagnostic(4) == "pattern limit exceeded");
    // Exercise glob negated class, char range, escaped range end, unclosed '[', and escaped literal
    let g_rules = "[!z][a-z][a-\\z]\n[unclosed\n\\x\n";
    assert(vcs_ignore::matches_path(g_rules, "amq", false, other) == 0 && other.ignored);
    assert(vcs_ignore::matches_path(g_rules, "[unclosed", false, other) == 0 && other.ignored);
    assert(vcs_ignore::matches_path(g_rules, "x", false, other) == 0 && other.ignored);
    // Exercise packed-refs and detached HEAD
    fixture(dir, "pack-refs\0--all");
    assert(vcs_ignore::at_head(dir, "中文.log", false, result) == 0 && result.ignored);
    let head = str(dir, "/.git/HEAD");
    assert(write_file(head, "0123456789abcdef0123456789abcdef01234567\n") && vcs_ignore::at_head(dir, "中文.log", false, result) == 0);
    assert(write_file(head, "ref: refs/heads/missing\n"));
    let err = vcs_ignore::at_head(dir, "中文.log", false, result);
    assert(err == 2 && vcs_ignore::ignore_diagnostic(err) == "unknown HEAD" && result.ignored);
    var contents = str(""); assert(read_file(end, contents) && contents[..] == "tracked");
    assert(vcs_ignore::matches_path(lines, "中文.log", false, other) == 0 && other.ignored);
    print("E2E OK");
}
