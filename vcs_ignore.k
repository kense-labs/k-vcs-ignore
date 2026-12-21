namespace vcs_ignore;
import std;
import os;
import .internal.glob;

struct Decision { ignored: bool = false, line: i64 = 0 }
inline fn ignore_diagnostic(code: i64) -> const u8[:] {
    if code == 0 { return "ok"; } if code == 1 { return "invalid relative path"; }
    if code == 2 { return "unknown HEAD"; } if code == 3 { return "unreadable ignore file"; }
    return "pattern limit exceeded";
}
fn matches_path(rules: const u8[:], path: const u8[:], directory: bool, out: Decision&) -> i64 {
    let plen = path.len;
    if plen == 0 || plen > 4095 { return 1; }
    var seg_start = 0;
    for i in plen + 1 {
        let is_end = i == plen;
        let c = if is_end { 47 as u8 } else { path[i] };
        if c == 0 || c == 92 { return 1; }
        if c == 47 {
            let slen = i - seg_start;
            if slen == 0 || (slen == 1 && path[seg_start] == 46) || (slen == 2 && path[seg_start] == 46 && path[seg_start + 1] == 46) { return 1; }
            seg_start = i + 1;
        }
    }
    let rlen = rules.len;
    if rlen > 65536 { return 4; }
    // Single-pass rule validation & line slicing (zero split allocation)
    var line_starts: i64[>..] = []; var line_ends: i64[>..] = [];
    var lstart = 0; var wild = 0;
    for i in rlen + 1 {
        let is_end = i == rlen;
        let c = if is_end { 10 as u8 } else { rules[i] };
        if c == 0 { return 4; }
        if c == 42 { wild += 1; }
        if c == 10 {
            let ll = i - lstart;
            if ll > 1024 || wild > 16 { return 4; }
            var n = ll;
            if n > 0 && rules[lstart + n - 1] == 13 { n -= 1; }
            while n > 0 && rules[lstart + n - 1] == 32 && (n < 2 || rules[lstart + n - 2] != 92) { n -= 1; }
            line_starts.push(lstart); line_ends.push(lstart + n);
            lstart = i + 1; wild = 0;
        }
    }
    let nrows = line_starts.len;
    for end in 1..plen + 1 {
        if end < plen && path[end] != '/' { continue; }
        let sub = path[0..end];
        let is_dir = end < plen || directory;
        var decision = Decision { .. };
        for i in nrows {
            let ls = line_starts[i]; let le = line_ends[i];
            if ls >= le || ls < 0 || le > rlen { continue; }
            let pat = rules[ls..le];
            let pat_len = le - ls;
            if pat_len > 3 && pat[pat_len - 3] == 47 && pat[pat_len - 2] == 42 && pat[pat_len - 1] == 42 && pat[0..pat_len - 3] == sub { continue; }
            let effect = glob::gitignore_rule_match(pat, sub, is_dir);
            if effect != 0 { decision.ignored = effect > 0; decision.line = i + 1; }
        }
        if decision.ignored || end == plen { out = decision; break; }
    }
    return 0;
}
inline fn at_head(root: const u8[:], path: const u8[:], directory: bool, out: Decision&) -> i64 {
    var info = Info { .. }; if !repository_info(root, info) { return 2; }
    let file = str(root, "/.gitignore"); var data = str("");
    if stat_kind(file, false) != 0 {
        if stat_kind(file, false) != 1 || stat_size(file, false) > 65536 || !read_file(file, data) { return 3; }
    }
    return matches_path(data, path, directory, out);
}
struct Info { branch: u8[..255] = "", oid: u8[..64] = "", detached: bool = false }
inline fn object_id(s: const u8[:]) -> bool {
    if s.len != 40 && s.len != 64 { return false; } for c in s { if ascii::hex_value(c) < 0 { return false; } } return true;
}
inline fn detached(s: const u8[:], out: Info&) -> bool {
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
