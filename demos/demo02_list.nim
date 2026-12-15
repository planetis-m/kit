# enumerate all directories in title storage

import std/[syncio, smartcli]
import kit

{.feature: "assumeSync".}

var filters = @["*"]

proc demo(ev: Event) =
  for filter in filters:
    let names = archive.dir(filter)
    for name in names:
      echo $name
    echo &(names.len, " items")
  app.quit(0)

proc main() =
  let options = cliapp("""List title storage
Usage: 02_list [FILTER...]
Arguments:
  FILTER...  Filter patterns (default "*"; "**" includes subdirectories)
""")
  if options.filter.len > 0:
    filters = options.filter
  app.main(demo, "02_list.c")
  syncio.quit app.run()

main()
