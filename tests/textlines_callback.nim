import std/[os, strutils], chronicles

# A `textlines` sink must deliver its records to the destination the sink
# names: here a `callback`, while the default stream keeps writing to stdout.
# Nothing may be written to a log file the program did not ask for.

logStream xlog[textlines[callback]]

var received: seq[tuple[level: LogLevel, record: string]]

xlog.output.writer =
  proc (level: LogLevel, msg: LogOutputStr) {.gcsafe, raises: [].} =
    var record = newString(msg.len)
    for i, c in msg: record[i] = c
    {.gcsafe.}:
      received.add((level, record))

let strayLog = getAppFilename().extractFilename & ".log"
removeFile(strayLog)

xlog.info "hello", n = 1
xlog.warn "careful", n = 2
info "default stream"

echo "callback records: ", received.len
for r in received:
  echo $r.level, ": ", r.record.strip(leading = false)
echo "stray log file: ", fileExists(strayLog)

removeFile(strayLog)
