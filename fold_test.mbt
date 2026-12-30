///|
test "complete" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "PASS")
}

///|
test "missing package" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "missing test" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "duplicate" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "paused" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pause","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "corrupt" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
    #|{
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "build" {
  let input =
    #|{"Action":"build-output","ImportPath":"a"}
    #|{"Action":"build-fail","ImportPath":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "FAIL")
}

///|
test "package" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"fail","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "FAIL")
}

///|
test "parallel" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"start","Package":"b"}
    #|{"Action":"run","Package":"b","Test":"x"}
    #|{"Action":"pass","Package":"b","Test":"x"}
    #|{"Action":"pass","Package":"b"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "PASS")
}

///|
test "retry" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"fail","Package":"a","Test":"x"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "FAIL")
}

///|
test "teardown" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","when":"setup","nodeid":"x","outcome":"passed"}
    #|{"$report_type":"TestReport","when":"call","nodeid":"x","outcome":"passed"}
    #|{"$report_type":"TestReport","when":"teardown","nodeid":"x","outcome":"failed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "FAIL")
}

///|
test "missing finish" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","when":"setup","nodeid":"x","outcome":"passed"}
    #|{"$report_type":"TestReport","when":"call","nodeid":"x","outcome":"passed"}
    #|{"$report_type":"TestReport","when":"teardown","nodeid":"x","outcome":"failed"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "empty" {
  let input = ""
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "unknown" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"run","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a","Test":"x"}
    #|{"Action":"pass","Package":"a"}
    #|{"Action":"oops","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "INCOMPLETE")
}

///|
test "skip" {
  let input =
    #|{"Action":"start","Package":"a"}
    #|{"Action":"skip","Package":"a"}
  guard @tracefold.analyze(input) is { "status": String(status), .. } else {
    fail("missing status")
  }
  assert_eq(status, "NO_PASS")
}
