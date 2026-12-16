"""Checks the App Store field limits in listing.md (keywords are counted in bytes, as App Store Connect does)."""
import re, sys, pathlib

text = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).with_name("listing.md")).read_text()
ok = True
for match in re.finditer(r"\*\*(Name|Subtitle|Keywords|Promotional text)\*\* \((\d+)\):\s*\n?(.+)", text):
    field, limit, value = match.group(1), int(match.group(2)), match.group(3).strip()
    size = len(value.encode()) if field == "Keywords" else len(value)
    status = "ok" if size <= limit else "TOO LONG"
    ok &= size <= limit
    print(f"{field:17} {size:4}/{limit}  {status}  {value[:40]}")
sys.exit(0 if ok else 1)
