# Compress · bounded streaming decompression first

Phase 6 · @oberon/compress currently has no source. The catalogue lists stdlib only. Reuse @oberon/hash for CRC-32 and Adler-32 through an explicit dependency for gzip and zlib wrappers, with the catalogue updated before shipping. Keep raw DEFLATE independent of host I/O. External tools are fixture oracles only.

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
PROCEDURE Step*(VAR d: Decoder; src: ARRAY OF BYTE; start, count: INTEGER;
                VAR dst: ARRAY OF BYTE; offset, room: INTEGER;
                VAR consumed, written: INTEGER): INTEGER;
PROCEDURE Finish*(VAR d: Decoder): INTEGER;
```

Decoder owns a fixed 32 KiB history, bit reservoir, bounded code tables and pending match state. No retained input or output arrays. Keep source and destination disjoint. Report exact committed progress even if a later check fails. NeedInput requests another span. NeedOutput resumes with a new destination and the unconsumed input. Done leaves bytes after one stream untouched. InvalidRange changes no state. TooLarge, Corrupt and Truncated are terminal. Do not publish earlier output as verified until the wrapper checksum passes.

## Delivery and checks

- [ ] Decode raw stored blocks first. Feed 01 00 00 FF FF hex as empty and 01 03 00 FC FF 61 62 63 as abc. Change FC to FD to fail the length complement check. Split at every byte. A zero output limit permits the empty stream only.
- [ ] Add fixed and dynamic Huffman blocks with validated canonical tables. Bound code-length repeats, reject invalid history distances and reserved symbols. Support overlapping matches across output pauses. Enforce cumulative decoded bytes before emitting each prefix. Bound empty-block work per turn and check arithmetic before additions.
- [ ] Add zlib and gzip framing with bounded optional fields. Check Adler, CRC and size modulo 2^32. Treat concatenated gzip members as an explicit caller policy with shared limits. Require Finish to reject a missing trailer. Compare generated fixtures with an independent decoder and test a large expansion with a 1 KiB cap.
- [ ] Add compression separately. Start with stored blocks and a bounded encoder workspace. Round-trip binary input and multiple independent states before optimizing match search.
