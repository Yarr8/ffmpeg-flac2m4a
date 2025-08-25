# ffmpeg-flac2m4a
Converts flac to m4a using alac converter. Requires ffmpeg in PATH.

converter.bat — FLAC -> M4A (ALAC) converter
Options:
  -r           : recursive search in subfolders
  -d           : delete source .flac on successful convert
  -ar <Hz>     : force sample rate (digits only, e.g., 44100 or 48000)
  -h or /?     : show help
Notes:
  - Preserves cover art by copying video stream (if any).
  - Skips files if destination .m4a already exists.
  - Deletes source only on successful conversion.
