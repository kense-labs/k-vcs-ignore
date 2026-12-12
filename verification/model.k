import std;
import vcs_ignore from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    let paths = ["file", "a.log", "b.log", "d/a.log", "d/b.log", "d/z", "../a.log", "/a.log", "d//a"];
    var k = 0;
    for mask in 16 {
        var rules = str("");
        if (mask & 1) != 0 { rules.append("*.log\n"); }
        if (mask & 2) != 0 { rules.append("d/\n"); }
        if (mask & 4) != 0 { rules.append("!a.log\n"); }
        if (mask & 8) != 0 { rules.append("/a.log\n"); }
        for i in paths.len {
            var r = vcs_ignore::Decision { ignored: true, line: 99 };
            let rc = vcs_ignore::matches_path(rules, paths[i], false, r);
            let blocked = (mask & 2) != 0 && i >= 3 && i <= 5;
            let logs = (mask & 1) != 0 && i >= 1 && i <= 4;
            let allowed = (mask & 4) != 0 && (i == 1 || i == 3);
            let expected = blocked || ((mask & 8) != 0 && i == 1) || (logs && !allowed);
            let post = if i >= 6 { rc == 1 && r.ignored && r.line == 99 } else { rc == 0 && r.line <= 4 };
            law(k, expected, rc == 0 && r.ignored, post); k += 1;
        }
    }
}
