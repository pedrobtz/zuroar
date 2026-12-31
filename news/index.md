# Changelog

## zuroar 0.1.0

- New package: compressed sets of unsigned integers built on a bundled
  copy of CRoaring 5.4.0. First release.

- [`zuroar_info()`](https://pedrobtz.github.io/zuroar/reference/zuroar_info.md)
  reports the bundled CRoaring version, the SIMD paths compiled in, and
  the instruction sets the processor offers.

- [`roar()`](https://pedrobtz.github.io/zuroar/reference/roar.md) and
  [`roar_range()`](https://pedrobtz.github.io/zuroar/reference/roar.md)
  build a 32-bit bitmap;
  [`roar_add()`](https://pedrobtz.github.io/zuroar/reference/roar_add.md)
  and
  [`roar_remove()`](https://pedrobtz.github.io/zuroar/reference/roar_add.md)
  return a changed copy, sharing unchanged containers;
  [`roar_contains()`](https://pedrobtz.github.io/zuroar/reference/roar_contains.md)
  tests membership.

- A bitmap is an ALTREP double vector that reads its values from the
  compressed form on demand and never expands behind your back: it
  survives [`saveRDS()`](https://rdrr.io/r/base/readRDS.html),
  [`serialize()`](https://rdrr.io/r/base/serialize.html) and a trip to a
  `mirai` or `parallel` worker, can be a data-frame column, and answers
  [`length()`](https://rdrr.io/r/base/length.html), `x[[k]]`, `x[i]` (a
  bitmap), [`head()`](https://rdrr.io/r/utils/head.html),
  [`tail()`](https://rdrr.io/r/utils/head.html), `%in%`,
  [`match()`](https://rdrr.io/r/base/match.html),
  [`sum()`](https://rdrr.io/r/base/sum.html),
  [`min()`](https://rdrr.io/r/base/Extremes.html),
  [`max()`](https://rdrr.io/r/base/Extremes.html),
  [`range()`](https://rdrr.io/r/base/range.html),
  [`as.integer()`](https://rdrr.io/r/base/integer.html),
  [`as.double()`](https://rdrr.io/r/base/double.html),
  [`format()`](https://rdrr.io/r/base/format.html),
  [`print()`](https://rdrr.io/r/base/print.html), `for` and
  [`lapply()`](https://rdrr.io/r/base/lapply.html). An operation that
  would need the values as a plain vector, such as `x[1] <- 5` or
  `identical(x, y)`, is an error; compare sets with `==`.

- Errors inherit from `zuroar_error`, with `zuroar_error_value`,
  `zuroar_error_index`, `zuroar_error_unsupported`,
  `zuroar_error_format` and `zuroar_error_memory` for the specific
  cases.

- Set algebra: `|`, `&`,
  [`roar_xor()`](https://pedrobtz.github.io/zuroar/reference/roar_union.md),
  [`roar_andnot()`](https://pedrobtz.github.io/zuroar/reference/roar_union.md),
  [`roar_union()`](https://pedrobtz.github.io/zuroar/reference/roar_union.md),
  [`roar_intersect()`](https://pedrobtz.github.io/zuroar/reference/roar_union.md)
  and [`c()`](https://rdrr.io/r/base/c.html) build bitmaps; `==`, `!=`,
  `<=`, `<`, `>=` and `>` compare them as sets;
  [`roar_cardinality()`](https://pedrobtz.github.io/zuroar/reference/roar_cardinality.md),
  [`roar_jaccard()`](https://pedrobtz.github.io/zuroar/reference/roar_cardinality.md),
  [`roar_intersects()`](https://pedrobtz.github.io/zuroar/reference/roar_cardinality.md)
  and
  [`roar_disjoint()`](https://pedrobtz.github.io/zuroar/reference/roar_cardinality.md)
  answer without building one.
  [`roar_flip()`](https://pedrobtz.github.io/zuroar/reference/roar_union.md)
  flips a range.

- `x + k`, `x - k` and
  [`roar_shift()`](https://pedrobtz.github.io/zuroar/reference/roar_shift.md)
  shift every value; leaving the domain is an error unless
  `roar_shift(drop = TRUE)`.

- Ordered queries:
  [`roar_rank()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md),
  [`roar_select()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md)
  (from 1),
  [`roar_next()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md),
  [`roar_prev()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md),
  [`roar_count()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md)
  and
  [`roar_contains_range()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md),
  with inclusive ranges;
  [`roar_values()`](https://pedrobtz.github.io/zuroar/reference/roar_values.md)
  extracts a bounded number of values.
  [`roar_add()`](https://pedrobtz.github.io/zuroar/reference/roar_add.md)
  and
  [`roar_remove()`](https://pedrobtz.github.io/zuroar/reference/roar_add.md)
  take `from` and `to` for a range.

- [`sort()`](https://rdrr.io/r/base/sort.html) and
  [`unique()`](https://rdrr.io/r/base/unique.html) return the bitmap;
  `[<-`, `[[<-`, [`rev()`](https://rdrr.io/r/base/rev.html) and
  `sort(decreasing = TRUE)` are errors.

- [`roar_optimize()`](https://pedrobtz.github.io/zuroar/reference/roar_optimize.md),
  [`roar_stats()`](https://pedrobtz.github.io/zuroar/reference/roar_optimize.md)
  and
  [`roar_size()`](https://pedrobtz.github.io/zuroar/reference/roar_optimize.md)
  show and tune how a bitmap is stored.

- [`roar_serialize()`](https://pedrobtz.github.io/zuroar/reference/roar_serialize.md)
  and
  [`roar_unserialize()`](https://pedrobtz.github.io/zuroar/reference/roar_serialize.md)
  write and read the portable Roaring format shared with Java, Go, Rust
  and Python. Reading treats the bytes as untrusted: bounded, validated,
  and a `zuroar_error_format` on anything corrupt, including a corrupt
  `.rds` file.
  [`roar_serial_config()`](https://pedrobtz.github.io/zuroar/reference/roar_serial_config.md)
  configures `mirai` daemons for the 64-bit class to come; 32-bit
  bitmaps need no configuration.

- [`roar64()`](https://pedrobtz.github.io/zuroar/reference/roar64.md)
  and
  [`roar64_range()`](https://pedrobtz.github.io/zuroar/reference/roar64.md)
  build a `zuroar64`, a bitmap of values up to 2^64 - 1 that crosses
  into R as decimal text or doubles below 2^53. It has the 32-bit API;
  [`roar64_length()`](https://pedrobtz.github.io/zuroar/reference/roar64_length.md)
  gives its exact size and
  [`roar64_unserialize()`](https://pedrobtz.github.io/zuroar/reference/roar_serialize.md)
  reads its portable bytes. Every change to a `zuroar64` copies it,
  since CRoaring’s 64-bit bitmaps have no copy-on-write.

- A README, the Get started article and a benchmarks article that
  measures time and memory against base R and the bit package.

### Fixes from the pre-release review

- `roar64(x, optimize = FALSE)` of a 32-bit bitmap no longer crashes R
  when the result is read
  ([\#31](https://github.com/pedrobtz/zuroar/issues/31)).

- A bitmap is accepted wherever values are taken: `roar(y)`,
  `roar_add(x, y)`, `roar_contains(x, y)` and the rest read its values
  without expanding it. Values of every kind are read by region, never
  through a data pointer
  ([\#35](https://github.com/pedrobtz/zuroar/issues/35)).

- A number with a class, such as a bit64 `integer64` or a `Date`, is a
  `zuroar_error_value` instead of having its class stripped;
  `roar(bit64::NA_integer64_)` used to give `{0}`
  ([\#34](https://github.com/pedrobtz/zuroar/issues/34)).

- `%in%` and [`match()`](https://rdrr.io/r/base/match.html) on a
  `zuroar64` are errors on every R version, `zuroar_error_unsupported`
  naming
  [`roar_contains()`](https://pedrobtz.github.io/zuroar/reference/roar_contains.md)
  where R consults [`mtfrm()`](https://rdrr.io/r/base/mtfrm.html); on R
  4.6 they used to compare printed text and miss values such as 100000
  ([\#76](https://github.com/pedrobtz/zuroar/issues/76)).

- [`anyNA()`](https://rdrr.io/r/base/NA.html) on a bitmap is `FALSE`
  without reading a value
  ([\#38](https://github.com/pedrobtz/zuroar/issues/38)).

- C code that subsets a bitmap without dispatch, such as
  `.subset(x, i)`, gets an error for positions that are not strictly
  increasing, instead of a bitmap whose names no longer match its values
  ([\#33](https://github.com/pedrobtz/zuroar/issues/33)).

- `?zuroar-index` says that reordering the rows of a data frame with a
  bitmap column does not keep the column aligned
  ([\#32](https://github.com/pedrobtz/zuroar/issues/32)).

- A whole double range end from 2^52 + 1 to 2^53 - 1 is exact on Windows
  arm64, where R’s own formatter could write it one too high, so
  [`roar64_range()`](https://pedrobtz.github.io/zuroar/reference/roar64.md),
  [`roar_add()`](https://pedrobtz.github.io/zuroar/reference/roar_add.md),
  [`roar_remove()`](https://pedrobtz.github.io/zuroar/reference/roar_add.md),
  [`roar_flip()`](https://pedrobtz.github.io/zuroar/reference/roar_union.md),
  [`roar_count()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md)
  and
  [`roar_contains_range()`](https://pedrobtz.github.io/zuroar/reference/roar_rank.md)
  of a `zuroar64` used the wrong end there
  ([\#80](https://github.com/pedrobtz/zuroar/issues/80)).
