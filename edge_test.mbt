///|
test "duplicate key" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
    #|{"Action":"start","Action":"fail","Package":"p"}
  guard @tracefold.analyze(input)
    is { "status": "INCOMPLETE", "badLine": 5, .. } else {
    fail("duplicate key")
  }
}

///|
test "negative time" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x","Elapsed":-1}
    #|{"Action":"pass","Package":"p"}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("negative time")
  }
}

///|
test "broken JSON" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|[]
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("broken JSON")
  }
}

///|
test "mixed" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
    #|{"$report_type":"SessionStart"}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("mixed")
  }
}

///|
test "missing call" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"passed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("missing call")
  }
}

///|
test "skip setup" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"skipped"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"passed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input) is { "skipped": 1, "status": "NO_PASS", .. } else {
    fail("skip setup")
  }
}

///|
test "setup error" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"failed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"passed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input) is { "status": "FAIL", "failed": 1, .. } else {
    fail("setup error")
  }
}

///|
test "two errors one failure" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"call","outcome":"failed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"failed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input) is { "status": "FAIL", "failed": 1, .. } else {
    fail("two errors one failure")
  }
}

///|
test "open teardown" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"call","outcome":"passed"}
  guard @tracefold.analyze(input)
    is { "status": "INCOMPLETE", "open": 2, "passed": 0, .. } else {
    fail("open teardown")
  }
}

///|
test "collection" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"CollectReport","outcome":"failed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input)
    is { "status": "FAIL", "collectionFailures": 1, "failed": 0, .. } else {
    fail("collection")
  }
}

///|
test "retry identity" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"fail","Package":"p","Test":"x"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
  guard @tracefold.analyze(input)
    is {
      "status": "FAIL",
      "repeatStarts": 1,
      "distinctTests": 1,
      "passed": 1,
      "failed": 1,
      ..
    } else {
    fail("retry identity")
  }
}

///|
test "child" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"run","Package":"p","Test":"x/y"}
    #|{"Action":"pass","Package":"p","Test":"x/y"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
  guard @tracefold.analyze(input) is { "status": "PASS", "passed": 2, .. } else {
    fail("child")
  }
}

///|
test "crossed" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"start","Package":"b"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"run","Package":"b","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
    #|{"Action":"pass","Package":"b","Test":"x"}
    #|{"Action":"pass","Package":"b"}
  guard @tracefold.analyze(input)
    is { "status": "PASS", "distinctTests": 2, "repeatStarts": 0, .. } else {
    fail("crossed")
  }
}

///|
test "build isolation" {
  let input =
    #|{"Action":"build-output","ImportPath":"p"}
    #|{"Action":"build-fail","ImportPath":"q"}
  guard @tracefold.analyze(input)
    is { "status": "INCOMPLETE", "open": 1, "failureSeen": true, .. } else {
    fail("build isolation")
  }
}

///|
test "package only" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"fail","Package":"p"}
  guard @tracefold.analyze(input)
    is { "status": "FAIL", "containers": { "failed": 1, .. }, "failed": 0, .. } else {
    fail("package only")
  }
}

///|
test "early close" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", "open": 2, .. } else {
    fail("early close")
  }
}

///|
test "out of order" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"cont","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p"}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("out of order")
  }
}

///|
test "session retry" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"call","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"call","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"passed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input)
    is { "status": "PASS", "repeatStarts": 1, "passed": 2, .. } else {
    fail("session retry")
  }
}

///|
test "orphan output" {
  let input =
    #|{"Action":"start","Package":"p"}
    #|{"Action":"run","Package":"p","Test":"x"}
    #|{"Action":"pass","Package":"p","Test":"x"}
    #|{"Action":"output","Package":"p","Test":"lost","Output":"..."}
    #|{"Action":"pass","Package":"p"}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("orphan output")
  }
}

///|
test "same node concurrent" {
  let input =
    #|{"$report_type":"SessionStart"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"setup","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"call","outcome":"passed"}
    #|{"$report_type":"TestReport","nodeid":"a","when":"teardown","outcome":"passed"}
    #|{"$report_type":"SessionFinish","exitstatus":0}
  guard @tracefold.analyze(input) is { "status": "INCOMPLETE", .. } else {
    fail("same node concurrent")
  }
}

///|
test "limits" {
  guard @tracefold.analyze(String::make(1048577, ' '))
    is { "error": "size", .. } else {
    fail("size")
  }
  guard @tracefold.analyze(String::make(20001, '\n'))
    is { "badLine": 20002, .. } else {
    fail("lines")
  }
  guard @tracefold.analyze(String::make(65537, ' ')) is { "badLine": 1, .. } else {
    fail("line")
  }
}

///|
test "html evidence" {
  let input =
    #|{"Package":"<script>","Action":"start"}
  let h = @tracefold.html(input)
  assert_false(h.contains("<script>"))
  assert_true(h.contains("&lt;script&gt;"))
  assert_true(h.contains("href=#L1"))
}
