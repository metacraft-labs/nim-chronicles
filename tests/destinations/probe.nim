## One log statement at each of info and debug through a named stream, and one
## through the default stream. Which sink the stream has comes from the
## `-d:chronicles_sinks` / `-d:probeStream` the test compiles it with.
import chronicles

const probeStream {.strdefine.} = "textlines[stderr]"

when probeStream == "textlines[stderr]":
  logStream probe[textlines[stderr, nocolors]]
elif probeStream == "textlines[stdout]":
  logStream probe[textlines[stdout, nocolors]]
elif probeStream == "json[stderr]":
  logStream probe[json[stderr]]
elif probeStream == "textblocks[stderr]":
  logStream probe[textblocks[stderr, nocolors]]

probe.info "probe-info-record", n = 1
probe.warn "probe-warn-record", n = 2
info "default-stream-record", n = 3
stdout.writeLine "program-output"
