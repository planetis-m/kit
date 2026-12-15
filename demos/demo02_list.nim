# enumerate all directories in title storage

import std/[smartcli, syncio]
import kit

{.feature: "assumeSync".}

var filters = @["*"]

proc demo(ev: Event) {.raises.} =
  for filter in filters:
    let names = titleFiles(filter)
    for name in names:
      echo $name
    echo &(names.len, " items")
  quitApp(QuitSuccess)

proc main() =
  let options = cliapp("""List title storage
Usage: 02_list [FILTER...]
Arguments:
  FILTER...  Filter patterns (default "*"; "**" includes subdirectories)
""")
  if options.filter.len > 0:
    filters = options.filter
  syncio.quit runApp(demo, "02_list.c")

main()
