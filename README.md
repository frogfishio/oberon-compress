# Compress for Oberon

Compress.Inflate decodes raw DEFLATE, zlib, and gzip streams in bounded memory, with incremental input and output. Stored, fixed Huffman, and dynamic Huffman blocks are supported. Compress.Deflate provides a one-shot encoder using fixed Huffman distance-one runs or stored blocks. Reserved block types return `Corrupt`.

## Getting started

The commands below use a Unix shell. Gritpack shows you the
[Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/compress '=0.1.0'
gritpack add @oberon/hash '=0.1.0'
gritpack add @oberon/stdlib '=1.0.0'
```

Put this in `src/main.ob`:

```oberon
(* SPDX-FileCopyrightText: Copyright (C) Alexander R. Croft *)
(* SPDX-License-Identifier: MIT *)
MODULE Main;
IMPORT D := Compress.Inflate, IO, C := IO.Console, Bytes;
PROCEDURE main(): INTEGER;
VAR decoder: D.Decoder; input: ARRAY 8 OF BYTE; output: ARRAY 4 OF BYTE;
    part: Bytes.Range; rc, used, written, sent: INTEGER;
BEGIN
  input[0] := 1; input[1] := 3; input[2] := 0; input[3] := 252;
  input[4] := 255; input[5] := 97; input[6] := 98; input[7] := 99;
  ASSERT(D.OpenWith(decoder, D.Raw, 3, 0) = D.Ok);
  rc := D.Step(decoder, input, 0, 8, output, 0, 3, used, written);
  ASSERT((rc = D.Done) & (used = 8) & (written = 3));
  ASSERT((output[0] = 97) & (output[1] = 98) & (output[2] = 99));
  output[written] := 10; part.start := 0; part.count := written + 1;
  ASSERT(C.WriteAllRange(C.Stdout, output, part, sent) = IO.Ok); ASSERT(sent = part.count)
RETURN 0 END main;
END Main.
```

`oberon run` prints:

```text
abc
```

## Reference

`Raw`, `Zlib` and `Gzip` select the stream format. Zlib Adler-32 and gzip CRC-32 and size trailers are checked before `Done`. Output produced before `Done` is not yet verified. One gzip member is decoded per `Open`; trailing bytes remain unconsumed. Preset zlib dictionaries are unsupported. Legacy `Open` permits 65536 bytes across gzip extra data, name and comment and reports `Corrupt` on excess. `OpenWith` lets the caller choose the optional-byte budget and reports sticky `TooLarge` on excess; it consumes the first excess byte. Extra data and name/comment bytes, including their zero terminators, count toward the budget; the two XLEN bytes do not.

`Decoder` owns its state and 32 KiB history. `Open(d, Raw, outputLimit)` starts a stream using the legacy optional-field budget. `OpenWith(d, format, outputLimit, optionalLimit)` starts one with both nonnegative budgets selected by the caller. Both return `Ok` or `InvalidRange`; invalid arguments leave the previous decoder unchanged. The nonnegative limit is cumulative decoded bytes. The input and output spans supplied to `Step(d, src, start, count, dst, offset, room, consumed, written)` must be disjoint. `Step` reports exact progress in both counters, and retains no references to the arrays. Invalid ranges return `InvalidRange` without changing decoder state and with both counters zero.

`NeedInput` asks for more compressed bytes; `NeedOutput` asks for output space. Supply unconsumed input on the next call. `Done` marks the end of one stream and leaves trailing bytes unconsumed. `TooLarge` means the output limit was reached before another output byte or the `OpenWith` optional-header budget was exceeded; `Corrupt` means malformed input or an unsupported block. Both are terminal. `Finish` returns `Done` after success, preserves terminal errors, and otherwise returns terminal `Truncated` when no more input is available. A new `Open` resets the decoder.

`Compress.Deflate.Encode(format, src, start, count, dst, offset, capacity, written)`
encodes one raw, zlib, or gzip stream. It uses `Raw`, `Zlib`, `Gzip`, `Ok`,
`NeedOutput` and `InvalidRange` from `Compress.Deflate`; `TooLarge` remains exported for compatibility and is not returned by the current encoder. `NeedOutput` means no complete encoding fits the supplied capacity, and `InvalidRange` means the format or a range is invalid. Source and destination ranges must be disjoint. On refusal, destination bytes and `written`
are unchanged. The encoder selects a fixed-Huffman stream with distance-one runs
only when it is smaller than stored blocks; it is not a general-purpose match
finder. Sizing is limited by the supplied destination capacity, with checked arithmetic. Each stored block is at most
65535 bytes. Zlib and gzip checksums cover the complete source range.

## What it costs

Each decoder owns a fixed 32768-byte history and bounded Huffman tables and state. Input and output buffers belong to the caller. Huffman symbols are read incrementally; match copying costs time proportional to output length. The history bound is the DEFLATE window size. A provisional benchmark target of 1,000 batches of 1,000 small fixed-block decodes per second is listed for validation; it has not yet been measured.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-compress
cd oberon-compress
gritpack sync
oberon run --member tests
```

Success exits with status 0. The test client covers stored, fixed and dynamic blocks, one-byte streaming, output limits, malformed distances, and raw, zlib and gzip encoding.

## Learn more

- [oberonlang.org](https://oberonlang.org) teaches the language.
- [gritpack.org](https://gritpack.org/install/) explains the package manager.

## Licence

[MIT](LICENSE). Copyright (c) 2026 Alexander R. Croft. Published by Frogfish LLC.
