package com.example.direcao_financeira_mobile

import java.net.URLEncoder

internal enum class RideNavigation(val title: String, val packageName: String) {
    WAZE("Waze", "com.waze"),
    MAPS("Maps", "com.google.android.apps.maps");

    fun routeUrl(address: String): String {
        val target = URLEncoder.encode(address, "UTF-8").replace("+", "%20")
        return when (this) {
            WAZE -> "https://www.waze.com/ul?q=$target&navigate=yes"
            MAPS -> "https://www.google.com/maps/dir/?api=1&destination=$target&travelmode=driving&dir_action=navigate"
        }
    }

    companion object {
        private val unavailable = Regex(
            """(?:(?:origem|destino|endere[cç]o)\s+)?(?:n[aã]o informad[oa]|indispon[ií]vel)|null|[-–—]+""",
            RegexOption.IGNORE_CASE,
        )

        fun address(ride: Map<*, *>): String? {
            val key = when (ride["phase"]) {
                "ACCEPTED" -> if (ride["pickupStarted"] == true) "origin" else return null
                "IN_PROGRESS" -> "destination"
                else -> return null
            }
            return (ride[key] as? String)?.trim()?.takeIf { it.isNotBlank() && !unavailable.matches(it) }
        }
    }
}
