# Limits

## stored-block
- Value: 65535, 5
- Why: [RFC 1951 section 3.2.4](https://www.rfc-editor.org/rfc/rfc1951#section-3.2.4) defines a stored block's length and one's complement as two 16-bit fields, following its block header. A stored block therefore carries at most 65535 bytes and needs five bytes of framing when byte-aligned.
- At the limit: The encoder starts another stored block when needed; the decoder rejects a mismatched length complement.

## bit-packing
- Value: 8
- Why: DEFLATE packs its bits into eight-bit bytes in the wire order specified by [RFC 1951 section 3.1.1](https://www.rfc-editor.org/rfc/rfc1951#section-3.1.1).
- At the limit: The encoder emits a byte whenever eight bits are available and retains any partial byte until the block ends.

## match-lengths
- Value: 3, 4, 5, 6, 7, 8, 9, 10, 12, 14, 16, 18, 22, 26, 30, 34, 42, 50, 58, 66, 82, 98, 114, 130, 162, 194, 226, 257, 258
- Why: These are the length-code range ends in the DEFLATE table in [RFC 1951 section 3.2.5](https://www.rfc-editor.org/rfc/rfc1951#section-3.2.5). Matches cover at least three and at most 258 bytes. Replacing these boundaries would select the wrong code or extra bits.
- At the limit: A longer run is split into multiple matches. The receiver rejects reserved length codes.

## dynamic-trees
- Value: 3, 4, 5, 15, 16, 18, 19, 286, 318
- Why: [RFC 1951 section 3.2.7](https://www.rfc-editor.org/rfc/rfc1951#section-3.2.7) gives the dynamic-header field widths, the 19-symbol code-length alphabet, maximum 15-bit code length, and at most 286 literal/length and 32 distance symbols. Sixteen count slots include length zero, and 318 length slots hold those two alphabets; zero-based last alphabet index is 18.
- At the limit: Reserved counts, oversubscribed trees and invalid repetitions return Corrupt. Fixed Huffman codes are decoded separately and do not require a 288-entry dynamic tree.

## fixed-codes
- Value: 3, 4, 8, 23, 30, 48, 191, 192, 199, 256, 285, 400, 511
- Why: [RFC 1951 sections 3.2.3, 3.2.5 and 3.2.6](https://www.rfc-editor.org/rfc/rfc1951#section-3.2.6) define block-header width, fixed-code ranges, literal/end/length symbols and reserved distance symbols. The byte-oriented states consume eight bits at a time.
- At the limit: End-of-block closes the block; reserved symbols and invalid distances return Corrupt instead of emitting data.

## history-window
- Value: 32768
- Why: [RFC 1951 section 3.2.5](https://www.rfc-editor.org/rfc/rfc1951#section-3.2.5) permits backward distances up to 32768 bytes. The decoder retains that history to resume overlapping matches across output buffers.
- At the limit: A valid maximum-distance match remains readable; a distance beyond available history or the advertised zlib window returns Corrupt.

## gzip-optional-legacy
- Value: 65536
- Why: The existing `Open` contract admitted this many cumulative optional gzip header bytes. Keeping the legacy bound and Corrupt result preserves existing callers; `OpenWith` accepts a caller-selected budget instead.
- At the limit: `Open` accepts exactly 65536 optional bytes and returns sticky Corrupt after consuming the next one. `OpenWith` accepts exactly its caller-selected budget and returns sticky TooLarge after consuming the first excess byte. XLEN bytes are excluded; extra data and name/comment bytes including NUL terminators are included.

## wrapper-fields
- Value: 3, 4, 7, 8, 10, 65536
- Why: [RFC 1950 sections 2.2 and 2.3](https://www.rfc-editor.org/rfc/rfc1950#section-2.2) and [RFC 1952 sections 2.3.1 and 2.3.1.1](https://www.rfc-editor.org/rfc/rfc1952#section-2.3.1) define zlib window-size bits and the gzip fixed header and little-endian checksum and size fields. The gzip trailer has separate four-byte CRC-32 and ISIZE fields; the zero-based loop for each field ends at index 3.
- At the limit: Invalid wrapper headers, checksums or sizes return Corrupt; one complete gzip member leaves any following input unconsumed.
