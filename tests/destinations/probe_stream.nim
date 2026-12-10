## A stream whose format is not among the build's `chronicles_sinks`,
## declared in one module and used from another (probe_user.nim).
import chronicles
export chronicles

when not declared(chronicles_746578746C696E6573):
  import chronicles/textlines as chronicles_746578746C696E6573
  export chronicles_746578746C696E6573

logStream xstream[textlines[stderr, nocolors]]
