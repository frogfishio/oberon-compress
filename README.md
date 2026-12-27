# @oberon/compress

Reads and writes gzip (RFC 1952), zlib (RFC 1950) and raw DEFLATE (RFC 1951). One call handles a
whole value. A streaming layer does the same in fixed memory, without a heap.

```oberon
MODULE Main;
(* Compress a text, then decompress it again without trusting its size. *)
IMPORT Compress, Compress.Gzip, IO, IO.Console, Text;

CONST Limit = 1000000;   (* the most bytes we accept, however small the input is *)

PROCEDURE main(): INTEGER;
VAR data, packed, back: BYTES; status: INTEGER;
BEGIN
  data := Text.Encode("so much depends upon a red wheel, a red wheel, a red wheel");
  packed := Gzip.Compress(data);
  status := Gzip.Decompress(packed, Limit, back);
  ASSERT(Console.PrintLine(Compress.Describe(status)) = IO.Ok);
  ASSERT((status = Compress.Ok) & (back = data) & (LEN(packed) < LEN(data)));

  (* A limit that is too small is refused, and back keeps its value. *)
  status := Gzip.Decompress(packed, 10, back);
  ASSERT((status = Compress.TooLarge) & (back = data))
RETURN 0 END main;
END Main.
```

Decompression always takes a limit. A few kilobytes can expand to gigabytes, so choose the most
you are willing to hold.

## Install

The commands below use a Unix shell. Gritpack shows you the [Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/compress 1.0.0
gritpack add @oberon/stdlib 1.0.0
```

Then put the program above in `src/main.ob` and run it with `oberon run`.

## Whole values

Import `Compress` for the statuses, and the formats you need: `Compress.Gzip`, `Compress.Zlib`,
`Compress.Deflate`. Each has the same two calls.

```oberon
PROCEDURE Decompress*(packed: BYTES; limit: INTEGER; VAR data: BYTES): INTEGER;
PROCEDURE Compress*(data: BYTES): BYTES;
```

`Decompress` sets `data` only after the whole input has been read and its checksum and length
agree. On any failure `data` keeps its value. Raw DEFLATE has no checksum, so some damage to it
cannot be noticed. Prefer gzip or zlib when you have the choice.

`Compress` has no status, because no input is refused. Within one version equal input gives equal
output: the gzip header holds no name and no time. Another version may give other bytes for the same
input, for example shorter ones, and they unpack to the same data. So compare what is unpacked, not the
packed bytes. If memory runs out, in either call, the program stops, as everywhere in Oberon. For
`Decompress` your limit protects you from that.

A gzip file may hold several members in a row. `Gzip.Decompress` accepts exactly one and reports
`TrailingData` if anything follows. `Gzip.DecompressAll` takes the same arguments, reads one or
more members and joins their contents, under one limit for all of them.

| Status | Meaning |
|---|---|
| Ok | `data` holds the complete, verified result |
| InvalidRange | The limit is negative |
| TooLarge | The result would exceed the limit, or a gzip name or comment exceeds 65535 bytes |
| Truncated | The input ends before the stream does |
| Corrupt | The input breaks the format, or a checksum or length does not agree |
| Unsupported | Another compression method, a preset zlib dictionary, or reserved gzip flags |
| TrailingData | A complete stream is followed by more bytes |

`Compress.Describe(status)` says in words what a status means.
It takes the statuses of this library only. In another library the same numbers mean something else.

## Streams

`Compress.Decoder` and `Compress.Encoder` work on byte arrays that you own. They keep no reference
to them, allocate nothing, and export their own statuses, so one import is enough. They compile
with `--heap none`.

`Bytes.Range`, of the standard library, is a part of an array: `start` is the index of its first byte
and `count` the number of bytes. `input` is the part of `src` that is still unread, and `room` the
part of `dst` that is still free.

```oberon
(* Compress.Decoder: format is Deflate, Zlib, Gzip or GzipMembers *)
PROCEDURE Open*(VAR d: Decoder; format, limit: INTEGER): INTEGER;
PROCEDURE Step*(VAR d: Decoder; src: ARRAY OF BYTE; VAR input: Bytes.Range;
                VAR dst: ARRAY OF BYTE; VAR room: Bytes.Range): INTEGER;
PROCEDURE Finish*(VAR d: Decoder): INTEGER;
PROCEDURE ErrorAt*(d: Decoder): INTEGER;

(* Compress.Encoder: format is Deflate, Zlib or Gzip *)
PROCEDURE Open*(VAR e: Encoder; format: INTEGER): INTEGER;
PROCEDURE Step*(VAR e: Encoder; src: ARRAY OF BYTE; VAR input: Bytes.Range;
                VAR dst: ARRAY OF BYTE; VAR room: Bytes.Range): INTEGER;
PROCEDURE Finish*(VAR e: Encoder; VAR dst: ARRAY OF BYTE; VAR room: Bytes.Range): INTEGER;
```

`Step` works until `input` or `room` runs out, and moves both past what it used: `start` goes up and
`count` goes down by the same number. This loop, from [examples/stream](examples/stream/src/Main.ob),
unpacks a text of 2700 bytes through a window of 64:

```oberon
REPEAT
  room.start := 0; room.count := LEN(window);
  status := D.Step(decoder, packed, input, window, room);
  part.start := 0; part.count := room.start;   (* what this step wrote *)
  ASSERT(Console.WriteAllRange(Console.Stdout, window, part, sent) = IO.Ok)
UNTIL status # D.NeedOutput;
IF status = D.NeedInput THEN status := D.Finish(decoder) END   (* no more input: Truncated *)
```

| | `room` before | `room` after | Status |
|---|---|---|---|
| The first 42 steps | start 0, count 64 | start 64, count 0: the window is full | `NeedOutput` |
| The last step | start 0, count 64 | start 12, count 52: 12 bytes were written | `Done` |

| Status of `Step` | What to do |
|---|---|
| NeedInput | `input` is used up. Offer more, or call `Finish` if there is none |
| NeedOutput | `room` is full. Empty it and call again with the rest of `input` |
| Done | Decoder only, and not for `GzipMembers`. The stream is complete and verified. `input` starts at the first byte after it |
| InvalidRange | A range lies outside its array. Nothing changed |
| InvalidState | The stream was never opened, or the encoder has been finished. Nothing changed |
| Any other | Decoder only. The stream has failed, and stays failed until `Open` |

**`Finish` says that there is no more input, and returns `Done` when all is well.** The decoder's
returns `Truncated` if the end is missing. `GzipMembers` always needs it: another member could
follow, so `Step` never returns `Done` for that format. The encoder's writes the rest of the stream.
Call it with new room while it returns `NeedOutput`.

**What the decoder has written is unverified until `Done`.** It may belong to a stream that later
fails its checksum. For a download that is too large to hold, write each window to a temporary file.
After `Done` rename the file and use it. After any other end delete it.

`ErrorAt` is the place of a failure, counted from 0 over all input. After `Truncated` it is the first
byte that is missing, so the number of bytes read. After any other failure it is the last byte that
was read. If nothing has failed it is -1.

Both records can be reused with `Open`, need no closing, and can be copied by assignment to get an
independent stream. A `Decoder` takes about 40 KB and an `Encoder` about 340 KB, so module
variables suit them better than small stacks. Keep `src` and `dst` separate arrays, and `input`
and `room` separate variables.

## Size and speed

The encoder searches the last 32 KiB for repeats, and writes each 32 KiB as the smallest of a stored block, a block with the fixed
Huffman code, and one with a code of its own. There are no levels to choose from. Input that cannot be compressed grows by at most six
bytes for each 32 KiB begun, plus the format's own header and trailer: 18 bytes for gzip, 6 for zlib.

4,000,000 bytes of English technical text, on an Apple M1, beside the `gzip` of macOS, which uses zlib:

| | Size | Time to pack | Time to unpack |
|---|---|---|---|
| `Gzip.Compress`, `Gzip.Decompress` | 1,388,626 | 0.49 s | 0.08 s |
| gzip at level 1 | 1,639,988 | 0.08 s | 0.01 s |
| gzip at level 6, its usual one | 1,373,637 | 0.31 s | 0.01 s |

So the files are about as small as zlib's, and zlib is faster: about 1.6 times when it packs at level 6, and six to eight times when it
unpacks. For 4,000,000 random bytes, which nothing can make smaller, it is 0.41 s against 0.16 s.
The library is plain Oberon: every index is checked, and a value of type `BYTES` is read byte by byte. The optimizer is needed for these
times: build with `oberon build -O`.

## Limits and what is not supported

- Every call that unpacks takes a limit for the output, from 0 to the largest INTEGER. No call works without one.
  The time used is proportional to input plus output. On an Apple M1, 32 MB of zeros unpacked in 0.25 seconds.
- [LIMITS.md](LIMITS.md) has the reasons for the numbers in the code.
- Preset dictionaries, access to the gzip name, time and other header fields, and flushing in the
  middle of a stream are not supported.
- As in zlib, a zlib stream may refer further back than its header announces, up to 32 KiB.
- Zero bytes used as padding after a gzip member are `TrailingData` or `Corrupt`, not skipped.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-compress.git
cd oberon-compress
gritpack sync
oberon run --member tests/stream
oberon run --member tests/whole
```

Exit status 0 means that every test passed. A failure names the line that failed.

`tests/oracle` compares the library with a second decoder, and with the gzip of the system. The first command takes seeded data, and
`-- SEED ROUNDS` after it takes other data. The others build a program and hand it to a script, with an empty folder for its files:

```sh
oberon run -O --member tests/oracle
oberon build -O --member tests/oracle -o oracle.bin
mkdir files
sh tests/oracle/gzip.sh ./oracle.bin files
sh tests/oracle/same.sh ./oracle.bin files
```

## Checking

Checked on macOS arm64 and Linux x86-64 with Oberon 1.2.0, and on Linux with 1.3.1. The streams run with and without optimization under
`--heap none`; the whole-value calls run in the arena heap with no live records left at exit.

`tests/oracle` holds a second decoder and a stream builder, written from RFC 1950, 1951 and 1952, that
share nothing with the library. It builds the streams of `tests/stream`: 42 valid ones, among them 28
that zlib itself made at each level and with each strategy, and 54 invalid ones. `same.sh` checks that it
still gives the stored file byte for byte. `tests/stream` tries every split and every truncation of the
small ones, windows of one byte, and seeded damage.

The second decoder also reads what the library compresses, and the library reads seeded streams in every
form the formats allow, and damaged ones, where the status must agree. `gzip.sh` lets the gzip of the
system read what the library writes, and the library what gzip writes at levels 1 to 9, and checks that
the library's files are not larger than those of level 1.

MIT licensed. Depends on `@oberon/hash` and `@oberon/stdlib`.
