# Compress: what remains

- [ ] Decide whether clients need the gzip name and time, a sync flush, or preset dictionaries.
- [ ] Unpacking takes five to six times as long as zlib. Of the time for 4 MB of text, the table loop takes 49 %, reading the packed `BYTES`
  byte by byte about 25 %, CRC-32 10 %, the last 32 KiB 7 %, and long codes 3 %. Only a whole value of type `BYTES` can be copied at once.
  In a trial with a buffer for the whole input the time fell by 28 %, to about four times that of zlib, but the buffer took 2 MiB of the
  stack. Look again when the language can hand a value of type `BYTES` to a procedure without a copy.
