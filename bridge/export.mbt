///|
#export_name("render")
pub fn render(s : String, mode : String) -> String {
  @tracefold.render(s, mode)
}

///|
#export_name("gate")
pub fn gate(s : String) -> Int32 {
  @tracefold.gate(s)
}
