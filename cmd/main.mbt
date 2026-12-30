///|
extern "C" fn read_char() -> Int32 = "getchar"

///|
extern "C" fn quit(code : Int32) -> Unit = "exit"

///|
fn emit(output : String, strict : Bool) -> Unit {
  println(output)
  if strict {
    quit(@tracefold.gate(output))
  }
}

///|
fn main {
  let args = @env.args()
  let strict = args.contains("--gate")
  let summary = args.contains("--summary")
  let html = args.contains("--html")
  for i, arg in args {
    if i > 0 && arg != "--gate" && arg != "--html" && arg != "--summary" {
      quit(64)
      return
    }
  }
  if html && (strict || summary) {
    quit(64)
    return
  }
  let b = Buffer()
  while b.length() <= 1048576 {
    let c = read_char()
    if c < 0 {
      break
    }
    b.write_byte(c.to_byte())
  }
  if b.length() > 1048576 {
    emit("{\"status\":\"INCOMPLETE\",\"error\":\"size\"}", strict)
    return
  }
  let s = @utf8.decode(b.to_bytes()[:]) catch {
    _ => {
      emit("{\"status\":\"INCOMPLETE\",\"error\":\"utf8\"}", strict)
      return
    }
  }
  emit(
    @tracefold.render(
      s,
      if html {
        "html"
      } else if summary {
        "summary"
      } else {
        "json"
      },
    ),
    strict,
  )
}
