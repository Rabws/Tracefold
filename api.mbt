///|
pub fn render(s : String, mode : String) -> String {
  if mode == "html" {
    return html(s)
  }
  let report = analyze(s)
  if mode == "summary" && report is Object(m) {
    m.remove("timeline")
    m.remove("unfinished")
  }
  report.stringify()
}

///|
pub fn gate(output : String) -> Int32 {
  let obj = @json.parse(output[:]) catch { _ => return 2 }
  match obj {
    { "status": "PASS", .. } => 0
    { "status": "FAIL", .. } => 1
    { "status": "NO_PASS", .. } => 3
    _ => 2
  }
}
