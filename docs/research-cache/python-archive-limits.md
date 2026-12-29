---
topic: python-archive-limits
measured: 2026-12-28, Python 3.12, Linux - a member that understates its size is expanded up to 1 GiB per read before zipfile truncates it (1.5 MB file, peak 1042 MB); wrong CRC gives BadZipFile, a forged CRC is accepted, truncated; RLIMIT_AS stops it with MemoryError
checked: 2026-12-28
stability: volatile
sources:
  - https://docs.python.org/3/library/zipfile.html
  - https://raw.githubusercontent.com/python/cpython/3.12/Lib/zipfile/__init__.py
  - https://openpyxl.readthedocs.io/en/stable/
  - https://raw.githubusercontent.com/python-openxml/python-docx/master/src/docx/oxml/parser.py
  - https://docs.python.org/3/library/resource.html
  - https://docs.python.org/3/library/concurrent.futures.html
---

Lines marked "inferred" are deductions, not statements found in a source. "Search
result" means the page was not opened.

## zipfile: what does ZipInfo.file_size promise, and what happens when the data is larger?

- Docs: only "Size of the uncompressed file." No statement that it is declared
  by the archive, can lie, or is enforced.
- Source (3.12 branch): `ZipExtFile.__init__` sets `self._left = zipinfo.file_size`;
  `_read1` does `data = data[:self._left]`, so extra output is silently dropped,
  on `read` and `read1` alike. The CRC runs over the truncated data and
  `BadZipFile("Bad CRC-32 ...")` is raised at EOF on mismatch.
- Inferred: an understated `file_size` yields `BadZipFile`, or silently truncated
  data if the stored CRC was forged to match the truncated bytes. Code reading
  through `zipfile` therefore never receives more than the declared size, and a
  cap on the sum of `file_size` bounds what it receives. It does not by itself
  prove the peak memory inside the decompressor (not checked).
- `ZipFile.open` raises `BadZipFile` ("Overlapped entries") when a member runs
  past the next one, or only warns (possible zip bomb) in one special case
  (`_end_offset == header_offset`).
- Documented advice: "Decompression pitfalls" names decompression bombs as a risk
  of disk exhaustion, and `extractall` says never to extract untrusted archives
  without prior inspection. No size cap or API protection is documented.

## openpyxl and python-docx: stated protection against zip or XML bombs

- openpyxl 3.1.3 docs: "By default openpyxl does not guard against quadratic
  blowup or billion laughs xml attacks. To guard against these attacks install
  defusedxml." Nothing about zip bombs.
- python-docx (`master` source): the parser is
  `etree.XMLParser(remove_blank_text=True, resolve_entities=False)`; no
  defusedxml there. Its documentation was not opened: no stated protection was
  found, which is not proof that none is written.
- lxml and libxml2 do not protect against decompression bombs (search result,
  defusedxml project page).

## resource.setrlimit(RLIMIT_AS)

- Module availability: "Unix, not WASI". So no Windows support.
- `RLIMIT_AS`: "maximum area (in bytes) of address space"; no platform note.
- `setrlimit` raises `ValueError` (bad resource, soft above hard, raising the
  hard limit, above a system limit) or `OSError`.
- ProcessPoolExecutor: `initializer` runs "at the start of each worker process".
  If it raises, all pending jobs and later submits raise `BrokenProcessPool`. A
  worker terminating abruptly also raises `BrokenProcessPool`.
- Inferred: a limit set in the initializer applies to that worker only and lasts
  its lifetime. A refused Python allocation should surface as `MemoryError` on
  the future; an allocation failing inside a C library (lxml) may surface as
  another error or kill the worker (`BrokenProcessPool`). Run it to know.
- Inferred: guard the `setrlimit` call, since an exception there breaks the pool.
- macOS: `setrlimit` `ValueError` reports exist for other limits, e.g.
  RLIMIT_STACK (cpython issue 142317, search result).

## Not found
- Whether macOS accepts or enforces `RLIMIT_AS` (not documented on the resource
  page; one search gave nothing on it).
- What an exceeded `RLIMIT_AS` raises: stated on neither page.
- Any openpyxl or python-docx statement on zip bombs or expanded size.
