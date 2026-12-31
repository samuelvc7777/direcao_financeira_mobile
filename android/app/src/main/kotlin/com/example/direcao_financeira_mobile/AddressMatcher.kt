package com.example.direcao_financeira_mobile

import java.text.Normalizer
import kotlin.math.abs

/**
 * Pure-Kotlin, zero-dependency Brazilian address matcher resilient to OCR noise
 * and missing-number truncation while strictly preserving distinct streets and house numbers.
 */
internal object AddressMatcher {
    private val accents = Regex("""\p{InCombiningDiacriticalMarks}+""")
    private val nonAlnum = Regex("""[^a-z0-9]+""")
    private val spaces = Regex("""\s+""")
    private val statusPrefixes = Regex("""^(?:voce esta (?:offline|online)|ficar (?:offline|online))\s+""")
    private val isolatedLeadingNoise = Regex("""^[a-z]\s+(?=(?:rua|avenida|praca|alameda|travessa|rodovia|estrada)\b)""")
    private val streetAbbreviations = listOf(
        Regex("""\b(?:r|ra)\b""") to "rua",
        Regex("""\b(?:av|avda|ave)\b""") to "avenida",
        Regex("""\b(?:pca|prc)\b""") to "praca",
        Regex("""\bal\b""") to "alameda",
        Regex("""\b(?:tv|trav)\b""") to "travessa",
        Regex("""\brod\b""") to "rodovia",
        Regex("""\bsta\b""") to "santa",
        Regex("""\bsto\b""") to "santo",
        Regex("""\bdr\b""") to "doutor",
        Regex("""\bs\s+n\b""") to "sn",
    )
    private val ignoredMeaningfulTokens = setOf(
        "avenida", "alameda", "bairro", "brasil", "de", "da", "das", "definir",
        "do", "dos", "estrada", "minas", "para", "praca", "rodovia", "rua",
        "santa", "sao", "sn", "travessa",
    )
    private val numericToken = Regex("""^\d{1,5}$""")
    private val ocrConfusionPairs = setOf(
        setOf('o', '0'),
        setOf('i', '1'),
        setOf('l', '1'),
        setOf('s', '5'),
        setOf('b', '8'),
        setOf('z', '2'),
    )

    data class ParsedAddress(
        val normalized: String,
        val streetPrefix: String,
        val houseNumber: String?,
        val tokens: Set<String>,
        val meaningfulTokens: Set<String>,
    )

    fun parse(raw: String?, isUber: Boolean): ParsedAddress {
        val normalized = normalize(raw, isUber)
        if (normalized.isEmpty()) {
            return ParsedAddress("", "", null, emptySet(), emptySet())
        }

        val rawSegment = extractStreetSegment(raw.orEmpty(), isUber)
        val normalizedSegment = normalize(rawSegment, isUber)
        val segmentTokens = normalizedSegment.split(' ').filter { it.isNotBlank() }
        val houseIndex = findHouseNumberIndex(segmentTokens)
        val houseNumber = houseIndex?.let { segmentTokens[it] }
        val streetPrefix = if (houseIndex != null && houseIndex > 0) {
            segmentTokens.take(houseIndex).joinToString(" ")
        } else if (hasExplicitDelimiter(raw.orEmpty())) {
            normalizedSegment
        } else {
            ""
        }

        val allTokens = normalized.split(' ').filter { it.isNotBlank() }.toSet()
        val meaningful = allTokens.filter { it.length >= 3 && it !in ignoredMeaningfulTokens }.toSet()
        return ParsedAddress(
            normalized = normalized,
            streetPrefix = streetPrefix,
            houseNumber = houseNumber,
            tokens = allTokens,
            meaningfulTokens = meaningful,
        )
    }

    fun normalize(raw: String?, isUber: Boolean): String {
        if (raw.isNullOrBlank()) return ""
        var text = Normalizer.normalize(raw, Normalizer.Form.NFD)
            .replace(accents, "")
            .lowercase()
            .replace(nonAlnum, " ")
            .replace(spaces, " ")
            .trim()
        if (isUber) {
            while (statusPrefixes.containsMatchIn(text)) {
                text = text.replaceFirst(statusPrefixes, "").trim()
            }
        }
        text = text.replaceFirst(isolatedLeadingNoise, "").trim()
        for ((pattern, replacement) in streetAbbreviations) {
            text = pattern.replace(text, replacement)
        }
        return text.replace(spaces, " ").trim()
    }

    fun matches(left: ParsedAddress, right: ParsedAddress): Boolean {
        if (left.normalized.isEmpty() || right.normalized.isEmpty()) return false
        if (left.normalized == right.normalized) return true

        // Hard guard: never merge distinct extracted house numbers (12 != 13, 42 != 420, 12 != 123).
        if (left.houseNumber != null && right.houseNumber != null && left.houseNumber != right.houseNumber) {
            return false
        }

        if (isSafeTruncatedMatch(left, right)) return true
        return isSameStreetWithLocalityNoise(left, right)
    }

    fun isBetterAddress(candidate: String?, current: String?, isUber: Boolean): Boolean {
        val candNorm = normalize(candidate, isUber)
        val currNorm = normalize(current, isUber)
        if (candNorm.isEmpty()) return false
        if (currNorm.isEmpty()) return true
        if (candNorm == currNorm) return false
        val candParsed = parse(candidate, isUber)
        val currParsed = parse(current, isUber)
        if (isSafeTruncatedMatch(currParsed, candParsed) && candNorm.length > currNorm.length) {
            return true
        }
        return false
    }

    private fun isSafeTruncatedMatch(left: ParsedAddress, right: ParsedAddress): Boolean {
        val shorter = if (left.normalized.length <= right.normalized.length) left else right
        val longer = if (shorter === left) right else left
        val s = shorter.normalized
        val l = longer.normalized
        if (!l.startsWith("$s ")) return false

        // Never allow an unnumbered street prefix to swallow a numbered address ("Av. Brasil" vs "Av. Brasil, 42").
        val remainder = l.removePrefix(s).trim()
        val firstRemainderToken = remainder.substringBefore(' ')
        if (shorter.houseNumber == null && numericToken.matches(firstRemainderToken)) {
            return false
        }

        val hasNumberedPrefix = s.length >= 8 && s.any(Char::isLetter) && s.any(Char::isDigit)
        val hasEnoughMeaningfulTokens = shorter.meaningfulTokens.size >= 2
        return hasNumberedPrefix || hasEnoughMeaningfulTokens
    }

    private fun isSameStreetWithLocalityNoise(left: ParsedAddress, right: ParsedAddress): Boolean {
        val sharedStreet = resolveSharedStreetPrefix(left, right) ?: return false
        if (sharedStreet.length < 8) return false

        val leftAfterStreet = stripHousePrefix(left.normalized.removePrefix(sharedStreet).trim(), left.houseNumber)
        val rightAfterStreet = stripHousePrefix(right.normalized.removePrefix(sharedStreet).trim(), right.houseNumber)
        if (minOf(leftAfterStreet.length, rightAfterStreet.length) < 5) return false

        // Never tolerate a changed digit in the locality suffix either.
        if (digitsOnly(leftAfterStreet) != digitsOnly(rightAfterStreet)) return false

        if (leftAfterStreet == rightAfterStreet) return true
        if (abs(leftAfterStreet.length - rightAfterStreet.length) <= 1 &&
            weightedOcrDistance(leftAfterStreet, rightAfterStreet) <= 1.0
        ) {
            return true
        }
        return tokenSetRatio(leftAfterStreet, rightAfterStreet) >= 0.90 &&
            leftAfterStreet.split(' ').intersect(rightAfterStreet.split(' ').toSet())
                .any { it.length >= 4 && it !in ignoredMeaningfulTokens }
    }

    private fun resolveSharedStreetPrefix(left: ParsedAddress, right: ParsedAddress): String? {
        if (left.streetPrefix.isNotEmpty() && right.streetPrefix.isNotEmpty()) {
            return if (left.streetPrefix == right.streetPrefix) left.streetPrefix else null
        }
        // Fallback when one OCR frame dropped the comma after the street name.
        val known = left.streetPrefix.ifEmpty { right.streetPrefix }
        if (known.length < 8) return null
        val other = if (left.streetPrefix.isEmpty()) left.normalized else right.normalized
        return if (other.startsWith("$known ")) known else null
    }

    private fun stripHousePrefix(tail: String, houseNumber: String?): String {
        if (houseNumber == null) return tail
        return when {
            tail == houseNumber -> ""
            tail.startsWith("$houseNumber ") -> tail.removePrefix("$houseNumber ").trim()
            else -> tail
        }
    }

    private fun extractStreetSegment(raw: String, isUber: Boolean): String {
        val cleaned = if (isUber) normalize(raw, isUber = true) else raw
        val source = if (isUber) {
            // Preserve commas/hyphens when locating the street segment even after status stripping.
            raw.replace(Regex("""(?i)\b(?:voc[eê]\s+est[aá]\s+(?:offline|online)|ficar\s+(?:offline|online))\b"""), " ").trim()
        } else {
            cleaned
        }
        val beforeComma = source.substringBefore(',')
        val beforeDash = source.substringBefore(" - ")
        return when {
            ',' in source && " - " in source -> if (beforeComma.length <= beforeDash.length) beforeComma else beforeDash
            ',' in source -> beforeComma
            " - " in source -> beforeDash
            else -> source
        }.trim()
    }

    private fun hasExplicitDelimiter(raw: String): Boolean = ',' in raw || " - " in raw

    private fun findHouseNumberIndex(tokens: List<String>): Int? {
        for (i in tokens.indices) {
            val token = tokens[i]
            if (!numericToken.matches(token)) continue
            if (i == 0) continue
            // Avoid mistaking "Rua 15 de Novembro" or "Avenida 7 de Setembro" for a house number.
            if (tokens.getOrNull(i + 1) == "de") continue
            return i
        }
        return null
    }

    private fun digitsOnly(value: String): String = value.filter(Char::isDigit)

    private fun weightedOcrDistance(source: String, target: String): Double {
        val dp = Array(source.length + 1) { DoubleArray(target.length + 1) }
        for (i in 0..source.length) dp[i][0] = i.toDouble()
        for (j in 0..target.length) dp[0][j] = j.toDouble()
        for (i in 1..source.length) {
            for (j in 1..target.length) {
                val c1 = source[i - 1]
                val c2 = target[j - 1]
                val subCost = when {
                    c1 == c2 -> 0.0
                    ocrConfusionPairs.contains(setOf(c1, c2)) -> 0.25
                    else -> 1.0
                }
                dp[i][j] = minOf(
                    dp[i - 1][j] + 1.0,
                    dp[i][j - 1] + 1.0,
                    dp[i - 1][j - 1] + subCost,
                )
            }
        }
        return dp[source.length][target.length]
    }

    private fun tokenSetRatio(left: String, right: String): Double {
        val t1 = left.split(' ').filter { it.isNotBlank() }.toSet()
        val t2 = right.split(' ').filter { it.isNotBlank() }.toSet()
        if (t1.isEmpty() || t2.isEmpty()) return 0.0
        val inter = t1.intersect(t2)
        val sortedInter = inter.sorted().joinToString(" ")
        val sorted1 = t1.sorted().joinToString(" ")
        val sorted2 = t2.sorted().joinToString(" ")
        return maxOf(
            ratio(sortedInter, sorted1),
            ratio(sortedInter, sorted2),
            ratio(sorted1, sorted2),
        )
    }

    private fun ratio(a: String, b: String): Double {
        if (a.isEmpty() && b.isEmpty()) return 1.0
        val maxLen = maxOf(a.length, b.length)
        if (maxLen == 0) return 0.0
        return (maxLen - weightedOcrDistance(a, b)).coerceAtLeast(0.0) / maxLen.toDouble()
    }
}
