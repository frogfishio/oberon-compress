# Changelog

## 1.0.0

- The first version.
- `Compress.Gzip`, `Compress.Zlib` and `Compress.Deflate`: read and write whole values. Reading always takes a limit.
- `Compress.Decoder` and `Compress.Encoder`: the same piece by piece, in fixed memory and without a heap.
