namespace vcs_ignore;
import std;
import os;
import .internal.glob;

struct Decision { ignored: bool = false, line: i64 = 0 }
fn ignore_diagnostic(code: i64) -> const u8[:] {
    if code == 0 { return "ok"; } if code == 1 { return "invalid relative path"; }
    if code == 2 { return "unknown HEAD"; } if code == 3 { return "unreadable ignore file"; }
    return "pattern limit exceeded";
}
fn matches_path(rules: const u8[:], path: const u8[:], directory: bool, out: Decision&) -> i64 {
    if path.len == 0 || path.len > 4095 || contains(path, 0) || contains(path, 92) { return 1; }
    for part in split(path, 47) { if part.len == 0 || part == "." || part == ".." { return 1; } }
    if rules.len > 65536 || contains(rules, 0) { return 4; }
    let rows = split(rules, 10);
    for line in rows {
        var wild = 0; for c in line { if c == '*' { wild += 1; } }
        if line.len > 1024 || wild > 16 { return 4; }
    }
    for end in 1..path.len + 1 {
        if end < path.len && path[end] != '/' { continue; }
        var decision = Decision { .. };
        for i in rows.len {
            let raw = rows[i]; var n = raw.len;
            if n > 0 && raw[n - 1] == 13 { n -= 1; }
            while n > 0 && raw[n - 1] == 32 && (n < 2 || raw[n - 2] != 92) { n -= 1; }
            let pat = raw[..n];
            if ends_with(pat, "/**") && pat.len > 3 && pat[..pat.len - 3] == path[..end] { continue; }
            let effect = glob::gitignore_rule_match(pat, path[..end], end < path.len || directory);
            if effect != 0 { decision.ignored = effect > 0; decision.line = i + 1; }
        }
        if decision.ignored || end == path.len { out = decision; return 0; }
    }
    return 1;
}
fn at_head(root: const u8[:], path: const u8[:], directory: bool, out: Decision&) -> i64 {
    var info = Info { .. }; if !repository_info(root, info) { return 2; }
    let file = str(root, "/.gitignore"); var data = str("");
    if stat_kind(file, false) != 0 {
        if stat_kind(file, false) != 1 || stat_size(file, false) > 65536 || !read_file(file, data) { return 3; }
    }
    return matches_path(data, path, directory, out);
}
struct Info { branch: u8[..255] = "", oid: u8[..64] = "", detached: bool = false }
fn object_id(s: const u8[:]) -> bool {
    if s.len != 40 && s.len != 64 { return false; } for c in s { if ascii::hex_value(c) < 0 { return false; } } return true;
}
fn detached(s: const u8[:], out: Info&) -> bool {
    if !object_id(s) { return false; } out = Info { "", s, true }; return true;
}
fn repository_info(root: const u8[:], out: Info&) -> bool {
    if root.len == 0 || contains(root, 0) { return false; }
    let dir = str(root, "/.git/"); let path = str(dir, "HEAD"); var data: u8[>..] = [];
    if !read_file(path, data) { return false; }
    let head = trim(data); if !starts_with(head, "ref: ") { return detached(head, out); }
    let ref = head[5..];
    if !starts_with(ref, "refs/heads/") || ref.len <= 11 || ref.len > 255 || find(ref, "..") >= 0 || ends_with(ref, "/") || contains(ref, 92) { return false; }
    for c in ref { if c <= 32 || c == 127 || contains(":?*[~^", c) { return false; } }
    let file = str(dir, ref); var hash: u8[>..] = [];
    if !read_file(file, hash) {
        let packed = str(dir, "packed-refs"); var rows: u8[>..] = []; if !read_file(packed, rows) { return false; }
        for line in split(rows, 10) { let id, name, ok = split_once(line, 32); if ok && name == ref { hash.append(id); break; } } }
    if !object_id(trim(hash)) { return false; }
    out = Info { ref[11..], trim(hash), false }; return true;
}
