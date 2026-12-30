///|
fn esc(s : String) -> String {
  s
  .replace(old="&", new="&amp;")
  .replace(old="<", new="&lt;")
  .replace(old=">", new="&gt;")
}

///|
fn cell(m : Map[String, Json], k : String) -> String {
  match m.get(k) {
    Some(String(v)) => esc(v)
    Some(Number(n, ..)) => n.to_string()
    _ => "—"
  }
}

///|
pub fn html(s : String) -> String {
  guard analyze(s) is Object(m) &&
    m.get("timeline") is Some(Array(events)) &&
    m.get("containers") is Some(Object(c)) &&
    m.get("unfinished") is Some(Array(pending)) else {
    return "INCOMPLETE (size)"
  }
  let lines = s.split("\n").collect()
  let b = StringBuilder()
  b.write_string(
    (
      #|<!doctype html><html lang="zh"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
      #|<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
      #|<title>Tracefold · 本地报告</title>
      #|<style>body{margin:auto;padding:4vw;max-width:1160px;color:#142d40;background:#f4f7fa;font:16px/1.6 system-ui}table{border-collapse:collapse;width:100%;background:white}th,td{padding:8px;text-align:left;border-bottom:1px solid #d8e3ec;vertical-align:top}th{background:#16465a;color:white}pre{white-space:pre-wrap;overflow-wrap:anywhere;background:#e8eff5;padding:12px}summary,a{color:#075b89;cursor:pointer}.bad{background:#ffe4da;color:#862d13}tr:target{outline:3px solid #d48812}small{color:#41667d}section{overflow:auto}details[open]{max-width:48vw}bdi{overflow-wrap:anywhere}</style>
      #|<small>TRACEFOLD / 03 · 离线报告</small><p class=bad>含原始日志。分享前请检查路径、账号和密钥。仅需统计可用 --summary。</p>
    ),
  )
  b.write_string(
    "<h1>" + cell(m, "status") + " · " + cell(m, "format") + "</h1>",
  )
  for (name, stats) in [("测试尝试", m), ("包或会话", c)] {
    b.write_string(
      "<p><b>" +
      name +
      "</b>　通过 " +
      cell(stats, "passed") +
      "　失败 " +
      cell(stats, "failed") +
      "　跳过 " +
      cell(stats, "skipped") +
      "</p>",
    )
  }
  b.write_string(
    "<p>不同测试 " +
    cell(m, "distinctTests") +
    "　重复开始 " +
    cell(m, "repeatStarts") +
    "　构建失败 " +
    cell(m, "buildFailures") +
    "　收集失败 " +
    cell(m, "collectionFailures") +
    "</p><h2>失败与未完成项</h2>",
  )
  if m.get("badLine") is Some(Number(n, ..)) && n > 0.0 {
    b.write_string(
      "<p class=bad>在 L" +
      n.to_string() +
      " 停止解析</p><pre>" +
      esc(lines[n.to_int() - 1].to_owned()) +
      "</pre>",
    )
  }
  for item in pending {
    if item is Object(o) {
      b.write_string(
        "<p>未关闭 · <a href=#L" +
        cell(o, "line") +
        ">L" +
        cell(o, "line") +
        "</a> " +
        cell(o, "package") +
        " / " +
        cell(o, "test") +
        " · " +
        cell(o, "state") +
        "</p>",
      )
    }
  }
  let rows = StringBuilder()
  for item in events {
    guard item is Object(e) && e.get("line") is Some(Number(n, ..)) else {
      continue
    }
    let id = n.to_string()
    let problem = field(e, "result") == "fail" ||
      field(e, "outcome") == "failed"
    let label = cell(e, "package") + " / " + cell(e, "test")
    if problem {
      b.write_string(
        "<p><a href=#L" +
        id +
        ">L" +
        id +
        "</a> " +
        label +
        " · " +
        cell(e, "action") +
        " · " +
        cell(e, "scope") +
        "</p>",
      )
    }
    let cls = if problem { "bad" } else { "ok" }
    rows.write_string(
      "<tr id=L" +
      id +
      " class=" +
      cls +
      "><td><details><summary>L" +
      id +
      "</summary><pre>" +
      esc(lines[n.to_int() - 1].to_owned()) +
      "</pre></details></td><td>" +
      cell(e, "scope") +
      "</td><td><bdi>" +
      label +
      "</bdi></td><td>" +
      cell(e, "attempt") +
      "</td><td>" +
      cell(e, "action") +
      " " +
      cell(e, "outcome") +
      "</td><td>" +
      cell(e, "result") +
      "</td><td>" +
      cell(e, "seconds") +
      "</td></tr>",
    )
  }
  if pending.is_empty() &&
    m.get("badLine") == Some(@json.to_json(0)) &&
    m.get("failureSeen") == Some(@json.to_json(false)) {
    b.write_string(
      "<p>未发现失败或未关闭项。空日志与全跳过均不判通过。</p>",
    )
  }
  b.write_string(
    "<h2>事件时间线</h2><p>点击行号展开原文。秒数取自 Go Elapsed 或 pytest 阶段 duration，空白表示未提供。请勿公开含敏感日志的报告。</p><section><table><tr><th>原文</th><th>层级</th><th>包 / 测试</th><th>轮次</th><th>事件</th><th>终态</th><th>秒</th></tr>" +
    rows.to_string() +
    "</table></section></html>",
  )
  b.to_string()
}
