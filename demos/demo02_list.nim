# enumerate all directories in title storage

import std/syncio
import kit

proc demo(ev: Event) =
  discard ev
  let iter = archive.dir(if os.argc() > 1: os.argv(1) else: "*") # use "**" for subdirs
  var i = 0
  while i < iter.len:
    echo iter[i]
    inc i
  echo &(iter.len, " items")

  app.quit(0)

app.main(demo, "02_list.c")
syncio.quit app.run()
