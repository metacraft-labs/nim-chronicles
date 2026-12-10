import std/os, chronicles

# The `codetracer_output` format writes to the destinations of its sink.
# A program that wants a log file names it in the sink (see the .test file);
# no other file may appear.

let strayLog = getAppFilename().extractFilename & ".log"
removeFile(strayLog)

info "hello", n = 1

echo "stray log file: ", fileExists(strayLog)

removeFile(strayLog)
