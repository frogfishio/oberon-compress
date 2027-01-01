# Compress · bounded DEFLATE and wrappers

Phase 6 · Stored, fixed and dynamic raw DEFLATE decoding and zlib/gzip wrappers are implemented. A one-shot encoder chooses stored blocks or fixed-code runs; qualification remains pending. Gzip and zlib checksums use the explicit @oberon/hash dependency. Keep raw DEFLATE independent of host I/O. External tools are fixture oracles only.

## Proposed first client

```oberon
IMPORT D := Compress.Inflate;
VAR d: D.Decoder; input: ARRAY 5 OF BYTE; output: ARRAY 1 OF BYTE;
    rc, used, written: INTEGER;
BEGIN
  input[0] := 1; input[3] := 255; input[4] := 255;
  ASSERT(D.Open(d, D.Raw, 1024) = D.Ok);
  rc := D.Step(d, input, 0, 5, output, 0, 1, used, written);
  ASSERT((rc = D.Done) & (used = 5) & (written = 0))
```

```oberon
PROCEDURE Open*(VAR d: Decoder; format, outputLimit: INTEGER): INTEGER;
PROCEDURE OpenWith*(VAR d: Decoder; format, outputLimit, optionalLimit: INTEGER): INTEGER;
PROCEDURE Step*(VAR d: Decoder; src: ARRAY OF BYTE; start, count: INTEGER;
                VAR dst: ARRAY OF BYTE; offset, room: INTEGER;
                VAR consumed, written: INTEGER): INTEGER;
PROCEDURE Finish*(VAR d: Decoder): INTEGER;
```

Decoder owns a fixed 32 KiB history, bit reservoir, bounded code tables and pending match state. No retained input or output arrays. Keep source and destination disjoint. Report exact committed progress even if a later check fails. NeedInput requests another span. NeedOutput resumes with a new destination and the unconsumed input. Done leaves bytes after one stream untouched. InvalidRange changes no state. TooLarge, Corrupt and Truncated are terminal. Do not publish earlier output as verified until the wrapper checksum passes.

## Delivery and checks

- [x] Decode raw stored blocks first. Feed 01 00 00 FF FF hex as empty and 01 03 00 FC FF 61 62 63 as abc. Change FC to FD to fail the length complement check. Split at every byte. A zero output limit permits the empty stream only.
- [ ] Validate fixed and dynamic Huffman blocks with independently generated fixtures and canonical table boundary tests. Bound code-length repeats, reject invalid history distances and reserved symbols. Support overlapping matches across output pauses. Enforce cumulative decoded bytes before emitting each prefix. Bound empty-block work per turn and check arithmetic before additions.
- [ ] Qualify zlib and gzip framing with caller-selected optional-field budgets. Check Adler, CRC and size modulo 2^32. Treat concatenated gzip members as an explicit caller policy with shared limits. Require Finish to reject a missing trailer. Compare generated fixtures with an independent decoder and test a large expansion with a 1 KiB cap.
- [x] Add bounded one-shot stored and fixed-run encoding with wrapper checksums.
- [ ] Qualify encoder output against independent decoders and expand match search only with separate performance and correctness evidence.

## Pattern review

The decoder follows reverse communication: each call reports consumed input and produced output, then resumes with fresh spans. The decoder retains bits and history, not caller buffers. `OptionalBudget` checks fragmented progress, exact limits, sticky errors and reset without trusting unused bytes. The encoder follows preflight and commit: `EncodeLargeBoundaries` verifies a too-short output leaves all bytes and the count unchanged before an exact-fit retry. No new handbook entry is proposed.
