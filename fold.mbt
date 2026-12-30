///|
fn field(m : Map[String, Json], key : String) -> String {
  match m.get(key) {
    Some(String(s)) => s
    None => ""
    _ => ""
  }
}

///|
pub fn analyze(s : String) -> Json {
  let timeline : Array[Json] = []
  let states : Map[(String, String), String] = Map([])
  let counts : Map[(String, String), Int32] = Map([])
  let active : Map[String, Int32] = Map([])
  let builds : Map[String, Int32] = Map([])
  let starts : Map[(String, String), Int32] = Map([])
  let mut build_failed = 0
  let mut collection_failed = 0
  let mut pkg_pass = 0
  let mut pkg_fail = 0
  let mut pkg_skip = 0
  let mut retries = 0
  let mut distinct = 0
  let mut bad = 0
  let mut failed = false
  let mut passed = 0
  let mut skipped = 0
  let mut failures = 0
  let mut format = ""
  let mut line = 0
  if s.length() > 1048576 {
    return { "status": "INCOMPLETE", "error": "size" }
  }
  for raw in s.split("\n") {
    line += 1
    if line > 20001 || raw.length() > 65536 {
      bad = line
      break
    }
    if raw.is_empty() {
      continue
    }
    let j = @json.parse(raw, reject_duplicate_keys=true) catch {
      _ => {
        bad = line
        break
      }
    }
    guard j is Object(m) else {
      bad = line
      break
    }
    let py = m.contains("$report_type")
    let f = if py { "pytest" } else { "go" }
    if format != "" && format != f {
      bad = line
      break
    }
    format = f
    let kind = field(m, "$report_type")
    let a = if py { kind } else { field(m, "Action") }
    let p = if py {
      "pytest"
    } else if a == "build-fail" || a == "build-output" {
      field(m, "ImportPath")
    } else {
      field(m, "Package")
    }
    let t = field(m, if py { "nodeid" } else { "Test" })
    if p.trim().is_empty() ||
      (!py && m.contains("Test") && t.trim().is_empty()) ||
      (py && a == "TestReport" && t.trim().is_empty()) ||
      (
        m.contains("FailedBuild") &&
        (a != "fail" || t != "" || field(m, "FailedBuild") == "")
      ) ||
      (
        py &&
        (a == "SessionStart" || a == "SessionFinish") &&
        m.contains("nodeid")
      ) {
      bad = line
      break
    }
    let duration = m
      .get(if py { "duration" } else { "Elapsed" })
      .unwrap_or(Json::null())
    if m.contains(if py { "duration" } else { "Elapsed" }) {
      guard duration is Number(d, ..) && d.is_finite() && d >= 0.0 else {
        bad = line
        break
      }
    }
    if a == "build-output" || a == "build-fail" {
      if py || t != "" {
        bad = line
        break
      }
      if a == "build-output" {
        if !builds.contains(p) {
          builds[p] = line
        }
      } else {
        builds.remove(p)
        failed = true
        build_failed += 1
      }
      timeline.push({
        "scope": "build",
        "line": @json.to_json(line),
        "package": @json.to_json(p),
        "action": @json.to_json(a),
        "result": @json.to_json(if a == "build-fail" { "fail" } else { "" }),
      })
      continue
    }
    let pkg = (p, "")
    let key = (p, t)
    let prev = states.get(key).unwrap_or("")
    if py && m.contains("Action") {
      bad = line
      break
    }
    let open = states.get(pkg) == Some("run")
    let mut action = a
    let mut result = ""
    let mut begin = false
    let mut next = ""
    let outcome = field(m, "outcome")
    match a {
      "start" | "SessionStart" if t == "" &&
        !open &&
        (a == "SessionStart") == py => {
        begin = true
        next = "run"
      }
      "run" if !py && open && t != "" && prev == "" => {
        begin = true
        next = "run"
      }
      "pause" if !py && open && t != "" && prev == "run" => next = "pause"
      "cont" if !py && open && prev == "pause" => next = "run"
      "output" if !py && open && (t == "" || prev != "") => {
        guard m.get("Output") is Some(String(_)) else {
          bad = line
          break
        }
      }
      "pass" | "fail" | "skip" if !py && open && prev == "run" => result = a
      "CollectReport" if py && open => {
        timeline.push({
          "scope": "collection",
          "line": @json.to_json(line),
          "package": "pytest",
          "test": @json.to_json(t),
          "action": "collect",
          "outcome": @json.to_json(outcome),
        })
        if outcome == "failed" {
          collection_failed += 1
        }
        if outcome == "failed" {
          failed = true
        } else if outcome != "passed" && outcome != "skipped" {
          bad = line
          break
        }
        continue
      }
      "TestReport" if py && open && t != "" => {
        let phase = field(m, "when")
        action = phase
        guard outcome == "passed" || outcome == "failed" || outcome == "skipped" else {
          bad = line
          break
        }
        if outcome == "failed" {
          failed = true
        }
        match phase {
          "setup" if prev == "" => {
            begin = true
            next = if outcome == "passed" { "ready" } else { outcome }
          }
          "call" if prev == "ready" => next = outcome
          "teardown" if prev == "passed" ||
            prev == "failed" ||
            prev == "skipped" =>
            result = if prev == "failed" || outcome == "failed" {
              "fail"
            } else if prev == "skipped" || outcome == "skipped" {
              "skip"
            } else {
              "pass"
            }
          _ => {
            bad = line
            break
          }
        }
      }
      "SessionFinish" if py && open && t == "" =>
        match m.get("exitstatus") {
          Some(Number(0.0, ..)) => result = "pass"
          Some(Number(_, ..)) => result = "fail"
          _ => {
            bad = line
            break
          }
        }
      _ => {
        bad = line
        break
      }
    }
    if begin && t != "" {
      active[p] = active.get(p).unwrap_or(0) + 1
    }
    if result != "" && t != "" {
      active[p] = active.get(p).unwrap_or(0) - 1
    }
    if result != "" && t == "" && active.get(p).unwrap_or(0) != 0 {
      if result == "fail" {
        failed = true
      }
      bad = line
      break
    }
    let attempt = counts.get(key).unwrap_or(0) + (if begin { 1 } else { 0 })
    if begin {
      starts[key] = line
      if t != "" {
        if attempt > 1 {
          retries += 1
        } else {
          distinct += 1
        }
      }
    }
    counts[key] = attempt
    if next != "" {
      states[key] = next
    }
    if result != "" {
      states.remove(key)
      starts.remove(key)
      if t == "" {
        if result == "pass" {
          pkg_pass += 1
        } else if result == "fail" {
          pkg_fail += 1
        } else {
          pkg_skip += 1
        }
      }
      if result == "fail" {
        failed = true
      }
      if t != "" {
        if result == "pass" {
          passed += 1
        } else if result == "skip" {
          skipped += 1
        } else {
          failures += 1
        }
      }
    }
    timeline.push({
      "scope": @json.to_json(
        if t != "" {
          "test"
        } else if py {
          "session"
        } else {
          "package"
        },
      ),
      "seconds": duration,
      "line": @json.to_json(line),
      "package": @json.to_json(p),
      "test": @json.to_json(t),
      "attempt": @json.to_json(attempt),
      "action": @json.to_json(action),
      "result": @json.to_json(result),
      "outcome": @json.to_json(outcome),
    })
  }
  let unfinished : Array[Json] = []
  for key, n in starts {
    let (p, t) = key
    unfinished.push({
      "package": @json.to_json(p),
      "test": @json.to_json(t),
      "line": @json.to_json(n),
      "state": @json.to_json(states[key]),
      "attempt": @json.to_json(counts[key]),
    })
  }
  for p, n in builds {
    unfinished.push({
      "package": @json.to_json(p),
      "line": @json.to_json(n),
      "state": "build-output",
    })
  }
  let incomplete = !builds.is_empty() ||
    bad != 0 ||
    !states.is_empty() ||
    timeline.is_empty()
  let status = if incomplete {
    "INCOMPLETE"
  } else if failed {
    "FAIL"
  } else if passed == 0 {
    "NO_PASS"
  } else {
    "PASS"
  }
  {
    "status": @json.to_json(status),
    "format": @json.to_json(format),
    "badLine": @json.to_json(bad),
    "open": @json.to_json(unfinished.length()),
    "unfinished": @json.to_json(unfinished),
    "distinctTests": @json.to_json(distinct),
    "repeatStarts": @json.to_json(retries),
    "buildFailures": @json.to_json(build_failed),
    "collectionFailures": @json.to_json(collection_failed),
    "containers": {
      "passed": @json.to_json(pkg_pass),
      "failed": @json.to_json(pkg_fail),
      "skipped": @json.to_json(pkg_skip),
    },
    "failureSeen": @json.to_json(failed),
    "passed": @json.to_json(passed),
    "failed": @json.to_json(failures),
    "skipped": @json.to_json(skipped),
    "timeline": @json.to_json(timeline),
  }
}
