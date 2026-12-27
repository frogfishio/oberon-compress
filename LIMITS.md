# Limits

The most bytes that a stream may unpack to is not in this list. You give it with every call that unpacks, because only you know what
is too much. There is no call without it, and it can be any INTEGER from 0 on.

## fixed-by-the-standard
- Value: 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 14, 15, 16, 17, 18, 19, 20, 22, 24, 28, 29, 30, 31, 32, 48, 112, 143, 144, 192, 254, 255, 256, 257, 258, 261, 265, 279, 280, 285, 286, 287, 288, 576, 32768, 65535, 65536, 4294967296
- Why: RFC 1950, 1951 and 1952 fix them: the magic bytes, the widths of the fields, the codes for lengths and distances, the longest
  match of 258 bytes, and the window of 32 KiB. With any other number no other program could read or write the same stream.
- At the limit: a stream that breaks them is `Corrupt`, or `Unsupported` if the format allows it and this library does not.

## text-in-a-gzip-header
- Value: 65535
- Why: a gzip header can hold a name and a comment. The library skips them, and your limit counts only what is unpacked. Without a
  limit here a stream could send a name that never ends, and nothing would refuse it. The number is the most that the third field of
  this kind, the extra field, can have by the standard.
- At the limit: a longer name or comment is `TooLarge`.

## search-for-repeats
- Value: 32, 4096, 16384, 2654435761
- Why: the encoder keeps 16,384 chains of earlier places and looks at the 32 newest in one of them. If the repeat that it finds has
  fewer than 32 bytes, it looks for a longer one at the next byte as well. A repeat of three bytes that is more than 4,096 back would
  take more bits than the three bytes. The last number spreads three bytes evenly over the chains. Measured with 4 MB of English text,
  and the work in instructions: 16 places gave 2.4 % more output for 0.92 of the work, 64 places 1.5 % less for 1.10, no second look
  2.5 % more for 0.87, and four times as many chains 0.1 % less for 1.02, and 192 KB more in each stream. A second look only below 16 bytes
  saves 2 % of the work on that text, but 3,000 lines of a log with times and numbers in them got 4 % larger.
- At the limit: a longer repeat is missed. The output gets larger, never wrong. Most can be lost where many places share their first
  three bytes: then a longer repeat can lie behind the 32 newest.

## bits-at-once
- Value: 2, 4, 16, 32, 256
- Why: the highest bit of a length or a distance, which has at most 15 bits, is found by halving: in the upper eight bits or not, then
  in four, two and one. Bits wait in one INTEGER until there are 32, and then go out as four bytes. No more than 31 wait and no more
  than 32 come at once, so that they fit into its 63 bits.
- At the limit: nothing changes for a caller.

## steps-of-the-decoder
- Value: 6, 7, 8, 9, 16, 32, 48, 512, 4096, 8192, 12288, 65536
- Why: a table with 512 places finds a code of up to 9 bits in one step, in the code for distances up to 8, in the code for lengths
  all 7. Longer codes are rare, since short codes are for what is frequent, and they are found bit by bit. A larger table takes
  longer to fill for each block: with 10 bits ordinary text was not faster. A length with its distance takes at most 48 bits, which
  are 6 bytes: 4 of them are read together, if fewer than 32 bits are left. The other numbers keep the parts of an entry in a table apart.
- At the limit: a longer code takes the slower way. The result is the same.

## blocks-for-working
- Value: 64, 16384, 32768, 65536
- Why: `Compress.Gzip` and the other calls for whole values hand the data to the stream in pieces, 16 KiB when they pack and 64 KiB
  when they unpack, twice in both cases. It is memory on the stack. With 16 KiB unpacking took 10 % longer. The encoder writes a
  block for each 32 KiB, as much as the window, and never more than that and 64 bytes for the headers.
- At the limit: nothing happens. The next piece or block follows.
