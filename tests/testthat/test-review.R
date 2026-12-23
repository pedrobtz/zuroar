# Regression tests for the Stage 11 critical review (#21). Each test names
# the issue it closes.

test_that("roar64(optimize = FALSE) of a zuroar owns its containers (#31)", {
  withr::local_seed(31)
  for (name in names(gen_values())) {
    v <- oracle(gen_values()[[name]])
    x <- roar(v, optimize = TRUE)
    # A second bitmap sharing x's containers through copy-on-write.
    shared <- roar_add(x, 3)
    z <- roar64(x, optimize = FALSE)
    expect_identical(as.character(z), text64(v), label = name)
    expect_match(format(z), "<zuroar64>", fixed = TRUE, label = name)
    expect_identical(
      as.character(roar_add(z, "4294967296")),
      text64(c(v, 2^32)),
      label = name
    )
    expect_true(roar64_unserialize(roar_serialize(z)) == roar64(v))
    rm(z)
    gc()
    expect_identical(as.double(x), v, label = name)
    expect_identical(as.double(shared), oracle(c(v, 3)), label = name)
  }
})

test_that("integer NA and negative values are errors for both widths (#36)", {
  expect_error(roar(c(1L, -1L)), class = "zuroar_error_value")
  expect_error(roar(c(1L, NA)), class = "zuroar_error_value")
  expect_error(roar_contains(roar(1), -1L), class = "zuroar_error_value")
  expect_error(roar_add(roar(1), c(2L, NA)), class = "zuroar_error_value")
  expect_error(roar64(c(1L, -1L)), class = "zuroar_error_value")
  expect_error(roar64(c(1L, NA)), class = "zuroar_error_value")
  expect_error(roar_contains(roar64(1), -1L), class = "zuroar_error_value")
  expect_identical(as.double(roar(c(3L, 0L))), c(0, 3))
  expect_identical(as.character(roar64(c(3L, 0L))), c("0", "3"))
})

test_that("every condition inherits from zuroar_error and error (#37)", {
  z <- roar64(1)
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(z, path)
  null64 <- readRDS(path)
  raised <- list(
    # Raised from C.
    value_c = function() roar(-1),
    format_c = function() roar_unserialize(as.raw(1:3)),
    index_c = function() .subset(roar(1:3), 5),
    unsupported_c = function() test_dataptr(roar(1)),
    pointer_c = function() length(null64),
    memory_c = function() roar64_range("0", 2^41),
    # Raised from R.
    value_r = function() min(roar()),
    format_r = function() roar_unserialize(1),
    index_r = function() roar(1:3)[[4]],
    unsupported_r = function() rev(roar(1)),
    bare_r = function() roar_serialize(1)
  )
  leaf <- c(
    value_c = "zuroar_error_value",
    format_c = "zuroar_error_format",
    index_c = "zuroar_error_index",
    unsupported_c = "zuroar_error_unsupported",
    pointer_c = "zuroar_error_pointer",
    memory_c = "zuroar_error_memory",
    value_r = "zuroar_error_value",
    format_r = "zuroar_error_format",
    index_r = "zuroar_error_index",
    unsupported_r = "zuroar_error_unsupported",
    bare_r = "zuroar_error"
  )
  for (name in names(raised)) {
    cnd <- tryCatch(raised[[name]](), zuroar_error = function(e) e)
    expect_s3_class(cnd, c(leaf[[name]], "zuroar_error", "error"))
    expect_true(inherits(cnd, "condition"), label = name)
  }
})

test_that("anyNA(), is.unsorted() and sort() never read the values (#38)", {
  x <- roar_range(0, 4294967295)
  before <- test_reads()
  expect_false(anyNA(x))
  expect_false(anyNA(x, recursive = TRUE))
  expect_false(is.unsorted(x))
  expect_true(sort(x) == x)
  expect_identical(test_reads() - before, 0)
  # The counter does count: one value read through Elt.
  expect_identical(.subset2(x, 2), 1)
  expect_gt(test_reads() - before, 0)
})

test_that("a 64-bit reader refuses buckets out of order or repeated (#40)", {
  le64 <- function(n) {
    out <- raw(8)
    for (i in 1:8) {
      out[i] <- as.raw(n %% 256)
      n <- n %/% 256
    }
    out
  }
  # One bucket each, after the 8-byte bucket count: high key 0 and 1.
  key0 <- roar_serialize(roar64("1"))[-(1:8)]
  key1 <- roar_serialize(roar64("4294967296"))[-(1:8)]
  expect_true(
    roar64_unserialize(c(le64(2), key0, key1)) == roar64(c(1, 2^32))
  )
  expect_error(
    roar64_unserialize(c(le64(2), key1, key0)),
    class = "zuroar_error_format"
  )
  expect_error(
    roar64_unserialize(c(le64(2), key0, key0)),
    class = "zuroar_error_format"
  )
  # The real fixture with its first two buckets swapped. A bucket is a
  # 4-byte high key and a 32-bit portable bitmap, whose size its own
  # reader gives.
  high <- fixture_bytes("high", "java64")
  bucket_end <- function(start) {
    rest <- high[(start + 4):length(high)]
    start + 3 + roar_size(roar_unserialize(rest, trailing = "ignore"))
  }
  end1 <- bucket_end(9)
  end2 <- bucket_end(end1 + 1)
  expect_gt(end2, end1)
  swapped <- c(
    high[1:8],
    high[(end1 + 1):end2],
    high[9:end1],
    if (end2 < length(high)) high[(end2 + 1):length(high)]
  )
  expect_identical(length(swapped), length(high))
  expect_true(roar64_unserialize(high) == fixture_sets64()$high$bitmap)
  expect_error(roar64_unserialize(swapped), class = "zuroar_error_format")
})

test_that("roar_serialize(optimize = TRUE) leaves its argument unchanged (#41)", {
  y <- roar(c(1:10, 100000:200000), optimize = FALSE)
  stats <- roar_stats(y)
  size <- roar_size(y)
  b <- roar_serialize(y, optimize = TRUE)
  expect_identical(roar_stats(y), stats)
  expect_identical(roar_size(y), size)
  expect_lt(length(b), size)
  z <- roar64(c(1:10, 100000:200000), optimize = FALSE)
  stats64 <- roar_stats(z)
  size64 <- roar_size(z)
  b64 <- roar_serialize(z, optimize = TRUE)
  expect_identical(roar_stats(z), stats64)
  expect_identical(roar_size(z), size64)
  expect_lt(length(b64), size64)
})

test_that("the rest of the 64-bit API matches the oracle (#42)", {
  withr::local_seed(42)
  sets <- gen_values64()
  for (i in names(sets)) {
    for (j in names(sets)) {
      a <- sets[[i]]
      b <- sets[[j]]
      x <- roar64(a)
      y <- roar64(b)
      label <- paste(i, j)
      n_and <- length(intersect(a, b))
      n_or <- length(union(a, b))
      n_andnot <- length(setdiff(a, b))
      n_xor <- n_andnot + length(setdiff(b, a))
      expect_equal(roar_cardinality(x, y, "and"), n_and, label = label)
      expect_equal(roar_cardinality(x, y, "xor"), n_xor, label = label)
      expect_equal(roar_cardinality(x, y, "andnot"), n_andnot, label = label)
      expect_equal(
        roar_jaccard(x, y),
        if (n_or == 0) NaN else n_and / n_or,
        label = label
      )
      expect_identical(
        as.character(roar_intersect(x, y)),
        text64(intersect(a, b)),
        label = label
      )
      expect_identical(roar_disjoint(x, y), n_and == 0, label = label)
      subset <- all(b %in% a)
      equal <- setequal(a, b)
      expect_identical(x != y, !equal, label = label)
      expect_identical(x >= y, subset, label = label)
      expect_identical(x > y, subset && !equal, label = label)
    }
    x <- roar64(sets[[i]], optimize = FALSE)
    o <- roar_optimize(x)
    expect_true(o == x, label = i)
    st <- roar_stats(x)
    expect_identical(st$kind, c("array", "bitset", "run"), label = i)
    expect_equal(sum(st$values), length(unique(sets[[i]])), label = i)
  }
  # A run is a run container in 64 bits too, and dense values a bitset.
  st <- roar_stats(roar64(2^32 * 3 + 0:60000))
  expect_equal(st$values[st$kind == "run"], 60001)
  st <- roar_stats(roar64(2^32 * 7 + seq(0, 65534, by = 2), optimize = FALSE))
  expect_equal(st$values[st$kind == "bitset"], 32768)

  z <- roar64(c(5, 2^40))
  expect_identical(roar_next(z, 2^40 + 1), NA_character_)
  expect_identical(roar_prev(z, 4), NA_character_)
  expect_identical(roar_next(z, 6), "1099511627776")
  expect_identical(roar_prev(z, 2^40 - 1), "5")
  expect_identical(
    roar_values(roar64(c(1, 7)), n = 2, type = "integer"),
    c(1L, 7L)
  )
  expect_error(
    roar_values(roar64(2^31), n = 1, type = "integer"),
    class = "zuroar_error_value"
  )
  expect_error(as.integer(roar64(2^31)), class = "zuroar_error_value")
  expect_identical(as.integer(roar64(2^31 - 1)), .Machine$integer.max)
  expect_identical(as.double(roar64(c(2^31, 2^52))), c(2^31, 2^52))
})

test_that("roar_serial_config() names both classes and its readers (#44)", {
  skip_if_not_installed("mirai", "2.3.0")
  cfg <- roar_serial_config()
  expect_identical(cfg[[1]], c("zuroar", "zuroar64"))
  expect_identical(cfg[[2]], list(roar_serialize, roar_serialize))
  expect_identical(cfg[[3]], list(roar_unserialize, roar64_unserialize))
})

test_that("roar_serial_config() without mirai is a zuroar_error (#44)", {
  local_mocked_bindings(has_mirai = function() FALSE)
  cnd <- tryCatch(roar_serial_config(), error = function(e) e)
  expect_s3_class(cnd, "zuroar_error")
  expect_false(inherits(cnd, "packageNotFoundError"))
})

test_that("bad 64-bit range ends are zuroar_error_value (#45)", {
  z <- roar64(c(1, 5))
  bad <- list(
    function() roar64_range("5", "4"),
    function() roar64_range(5, 4),
    function() roar64_range(-1, 4),
    function() roar64_range(2^53, 2^53 + 2),
    function() roar_count(z, 2^53, 2^53),
    function() roar_contains_range(z, 0, 2^53),
    function() roar64_range(0.5, 2),
    function() roar64_range(NA, 2),
    function() roar64_range(c(1, 2), 3),
    function() roar64_range(factor(1), 2),
    function() roar64_range("01", "2"),
    function() roar_count(z, c(1, 2), 3),
    function() roar_add(z, from = "9", to = "8"),
    function() roar_remove(z, from = 9, to = 8),
    function() roar_flip(z, "9", "8"),
    function() roar_contains_range(z, "9", "8")
  )
  for (k in seq_along(bad)) {
    expect_error(bad[[k]](), class = "zuroar_error_value", label = k)
  }
  # The same end, given as text or as a double, gives the same range.
  expect_true(roar64_range("4", "6") == roar64_range(4, 6))
  expect_identical(as.character(roar64_range("5", "5")), "5")
})

test_that("the ALTREP Extract_subset follows R's index or refuses (#33)", {
  withr::local_seed(33)
  for (name in c("sparse", "runs", "boundaries", "mixed")) {
    s <- oracle(gen_values()[[name]])
    x <- roar(s)
    len <- length(s)
    cases <- list(
      seq_len(min(len, 70)),
      c(1, 3, len),
      len,
      integer(),
      c(1L, 2L, 3L),
      as.double(seq(2, len, by = 2))
    )
    # .subset() and unclass() drop the class, so the result is read one
    # element at a time, as R reads any vector.
    values <- function(v) vapply(seq_along(v), function(k) v[[k]], 0)
    for (i in cases) {
      expect_identical(values(.subset(x, i)), s[i], label = name)
      expect_identical(values(unclass(x)[i]), s[i], label = name)
    }
    for (i in list(c(3, 1), c(2, 2), c(len, 1))) {
      expect_error(.subset(x, i), class = "zuroar_error_unsupported")
    }
    expect_error(.subset(x, len + 1), class = "zuroar_error_index")
    expect_error(.subset(x, NA_real_), class = "zuroar_error_index")
    expect_error(.subset(x, NA_integer_), class = "zuroar_error_index")
  }
  # Names stay with their values, or the subset is refused.
  y <- roar(c(2, 5, 9, 70000))
  names(y) <- letters[1:4]
  got <- .subset(y, c(1, 3))
  expect_identical(names(got), c("a", "c"))
  expect_identical(values(unname(got)), c(2, 9))
  expect_error(rev(unclass(y)), class = "zuroar_error_unsupported")
  # Positions compared as 64-bit numbers: 2^32 does not wrap to 0.
  full <- roar_range(0, 4294967295)
  expect_error(
    .subset(full, c(4294967296, 1)),
    class = "zuroar_error_unsupported"
  )
  got <- .subset(full, c(4294967295, 4294967296))
  expect_identical(values(got), c(4294967294, 4294967295))
})

test_that("integer64 and other classed numbers are refused (#34)", {
  skip_if_not_installed("bit64")
  na64 <- bit64::NA_integer64_
  five <- bit64::as.integer64(5)
  expect_error(roar(na64), class = "zuroar_error_value")
  expect_error(roar(five), class = "zuroar_error_value")
  expect_error(roar_contains(roar(0), na64), class = "zuroar_error_value")
  expect_error(roar_add(roar(0), five), class = "zuroar_error_value")
  expect_error(roar64(na64), class = "zuroar_error_value")
  expect_error(roar64(five), class = "zuroar_error_value")
  expect_error(roar_contains(roar64(0), five), class = "zuroar_error_value")
  expect_error(roar_range(five, 6), class = "zuroar_error_value")
  expect_error(roar64_range(five, 6), class = "zuroar_error_value")
})

test_that("classed numbers other than bitmaps are refused (#34)", {
  day <- as.Date("2026-01-02")
  expect_error(roar(day), class = "zuroar_error_value")
  expect_error(roar64(day), class = "zuroar_error_value")
  expect_error(
    roar(structure(5, class = "money")),
    class = "zuroar_error_value"
  )
  # Plain attributes such as names or dim are dropped, as before.
  expect_identical(as.double(roar(c(a = 2, b = 1))), c(1, 2))
  expect_identical(as.double(roar(matrix(c(4, 3), 1))), c(3, 4))
})

test_that("a bitmap is accepted wherever values are taken (#35)", {
  x <- roar(c(1, 5, 9, 70000))
  y <- roar(c(5, 6, 4294967295))
  expect_true(roar(y) == y)
  expect_true(roar_add(x, y) == (x | y))
  expect_true(roar_remove(x, y) == roar_andnot(x, y))
  expect_identical(roar_contains(x, y), c(TRUE, FALSE, FALSE))
  expect_identical(roar_rank(x, y), c(2, 2, 4))
  expect_identical(roar_next(x, y), c(5, 9, NA))
  expect_identical(roar_prev(x, y), c(5, 5, 70000))
  expect_true(roar64(y) == roar64(c(5, 6, 4294967295)))
  z <- roar64(c("1", "18446744073709551615"))
  w <- roar64(c("2", "18446744073709551615"))
  expect_true(roar64(w) == w)
  expect_true(roar_add(z, w) == (z | w))
  expect_true(roar_remove(z, w) == roar_andnot(z, w))
  expect_identical(roar_contains(z, w), c(FALSE, TRUE))
  # Widths do not mix, as for two bitmaps in one operation.
  expect_error(roar_add(x, z), class = "zuroar_error_unsupported")
  expect_error(roar_add(z, y), class = "zuroar_error_unsupported")
  expect_error(roar_contains(z, y), class = "zuroar_error_unsupported")
  expect_error(roar(z), class = "zuroar_error_unsupported")
})

test_that("values are read without a data pointer (#35)", {
  # A compact sequence, read by region rather than expanded.
  expect_identical(length(roar(0:1e6)), 1000001L)
  expect_identical(length(roar(seq(0, 1e6))), 1000001L)
  expect_identical(length(roar64(0:1e6)), 1000001L)
  # A wrapper ALTREP vector (an unclassed, sorted copy).
  v <- sort(c(9L, 1L, 4L))
  expect_identical(as.double(roar(v)), c(1, 4, 9))
  # Values spanning more than one read chunk.
  big <- c(seq(0, 2e5, by = 3), 4294967295)
  expect_identical(as.double(roar(big)), big)
  expect_error(roar(c(seq(0, 2e5), -1)), class = "zuroar_error_value")
  expect_identical(as.character(roar64(big)), text64(big))
})

test_that("a zuroar64 refuses %in% and match() (#76, #64)", {
  z <- roar64(c(1, 100000, 2^40))
  # R 4.6 converts a classed table or x through mtfrm(); R 4.5 rejects a
  # non-vector before it gets there, with R's own error. Either way an
  # error, never an answer: mtfrm() itself carries the class.
  expect_error(mtfrm(z), class = "zuroar_error_unsupported")
  expect_error(100000 %in% z)
  expect_error(match(1, z))
  expect_error(z %in% c(1, 100000))
  expect_identical(roar_contains(z, c(100000, 2^40, 2)), c(TRUE, TRUE, FALSE))
})

test_that("design section 6 behaviours without a test (#64)", {
  s <- c(2, 5, 9)
  x <- roar(s)
  # Fractional positions truncate toward zero.
  expect_identical(as.double(x[3.5]), s[3.5])
  expect_identical(as.double(x[c(1.9, 2.1)]), s[c(1.9, 2.1)])
  expect_identical(as.double(x[-1.5]), s[-1.5])
  expect_error(x[[1, 2]], class = "zuroar_error_index")
  expect_error(all(x), class = "zuroar_error_unsupported")
  # union(), intersect() and setdiff() of two bitmaps are bitmaps.
  y <- roar(c(1, 9))
  u <- union(x, y)
  expect_s3_class(u, "zuroar")
  expect_identical(as.double(u), sort(union(s, c(1, 9))))
  expect_identical(as.double(intersect(x, y)), intersect(s, c(1, 9)))
  expect_identical(as.double(setdiff(x, y)), setdiff(s, c(1, 9)))
  expect_identical(union(x, c(1, 9)), union(s, c(1, 9)))

  t <- c("2", "5", "9", "18446744073709551615")
  z <- roar64(t)
  expect_error(sort(z, decreasing = TRUE), class = "zuroar_error_unsupported")
  expect_true(unique(z) == z)
  expect_true(z[] == z)
  expect_error(z[[c(1, 2)]], class = "zuroar_error_index")
  expect_error(z[1, 2], class = "zuroar_error_index")
  expect_error(z[[1, 2]], class = "zuroar_error_index")
  expect_identical(as.character(z[3.5]), t[3])
  expect_identical(length(head(z, 0)), 0L)
  expect_identical(length(tail(z, 0)), 0L)
  expect_identical(as.character(head(z, -3)), t[1])
  expect_output(p <- print(z), format(z), fixed = TRUE)
  expect_true(p == z)
  expect_identical(format(roar64()), "<zuroar64> empty")
  expect_error(min(z, z), class = "zuroar_error_unsupported")
  expect_error(max(z, roar64(1)), class = "zuroar_error_unsupported")
  expect_error(roar_shift(z, 2^53), class = "zuroar_error_value")
  # Refused by size, even where every value would stay in the domain.
  expect_error(roar_shift(roar64(0), 2^53), class = "zuroar_error_value")
  expect_error(roar64(0) + 2^53, class = "zuroar_error_value")
  expect_error(z - 2^53, class = "zuroar_error_value")
  expect_identical(
    as.character(roar_shift(roar64(0), 2^53 - 1)),
    "9007199254740991"
  )
  b <- roar_serialize(z)
  expect_error(roar64_unserialize(b, trailing = "drop"), class = "zuroar_error")
  expect_error(roar64_unserialize(b, trailing = NA), class = "zuroar_error")
  expect_true(roar64_unserialize(b, trailing = "ignore") == z)
})
