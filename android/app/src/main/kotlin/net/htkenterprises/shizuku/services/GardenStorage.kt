package net.htkenterprises.shizuku.services

import android.content.Context
import net.htkenterprises.shizuku.model.MossRecord
import net.htkenterprises.shizuku.model.StoneRecord
import net.htkenterprises.shizuku.model.StoneVariant
import org.json.JSONArray
import org.json.JSONObject

class GardenStorage(context: Context) {
    private val prefs = context.getSharedPreferences("shizuku_prefs", Context.MODE_PRIVATE)

    fun saveGarden(stones: List<StoneRecord>, mosses: List<MossRecord>) {
        val sArr = JSONArray()
        stones.forEach { s ->
            sArr.put(JSONObject().apply {
                put("id", s.id)
                put("nx", s.nx.toDouble())
                put("ny", s.ny.toDouble())
                put("radiusRatio", s.radiusRatio.toDouble())
                put("rotation", s.rotation.toDouble())
                put("variant", s.variant.name)
                put("aspectRatio", s.aspectRatio.toDouble())
            })
        }
        val mArr = JSONArray()
        mosses.forEach { m ->
            mArr.put(JSONObject().apply {
                put("id", m.id)
                put("nx", m.nx.toDouble())
                put("ny", m.ny.toDouble())
                put("scale", m.scale.toDouble())
                put("rotation", m.rotation.toDouble())
                put("hasBlossom", m.hasBlossom)
                put("colorSeed", m.colorSeed)
            })
        }
        prefs.edit()
            .putString("stones", sArr.toString())
            .putString("mosses", mArr.toString())
            .apply()
    }

    fun loadStones(): List<StoneRecord> {
        val raw = prefs.getString("stones", null) ?: return emptyList()
        return runCatching {
            val arr = JSONArray(raw)
            List(arr.length()) { i ->
                val o = arr.getJSONObject(i)
                StoneRecord(
                    id = o.optString("id"),
                    nx = o.getDouble("nx").toFloat(),
                    ny = o.getDouble("ny").toFloat(),
                    radiusRatio = o.getDouble("radiusRatio").toFloat(),
                    rotation = o.getDouble("rotation").toFloat(),
                    variant = runCatching { StoneVariant.valueOf(o.getString("variant")) }.getOrDefault(StoneVariant.RIVER_SLATE),
                    aspectRatio = o.getDouble("aspectRatio").toFloat()
                )
            }
        }.getOrDefault(emptyList())
    }

    fun loadMosses(): List<MossRecord> {
        val raw = prefs.getString("mosses", null) ?: return emptyList()
        return runCatching {
            val arr = JSONArray(raw)
            List(arr.length()) { i ->
                val o = arr.getJSONObject(i)
                MossRecord(
                    id = o.optString("id"),
                    nx = o.getDouble("nx").toFloat(),
                    ny = o.getDouble("ny").toFloat(),
                    scale = o.getDouble("scale").toFloat(),
                    rotation = o.getDouble("rotation").toFloat(),
                    hasBlossom = o.getBoolean("hasBlossom"),
                    colorSeed = o.getInt("colorSeed")
                )
            }
        }.getOrDefault(emptyList())
    }

    fun saveAccount(name: String, email: String?) {
        prefs.edit()
            .putBoolean("signed_in", true)
            .putString("account_name", name)
            .putString("account_email", email)
            .apply()
    }

    fun isSignedIn(): Boolean = prefs.getBoolean("signed_in", false)
    fun accountName(): String = prefs.getString("account_name", "Guest Gardener") ?: "Guest Gardener"
    fun accountEmail(): String? = prefs.getString("account_email", null)

    fun signOut() {
        prefs.edit()
            .putBoolean("signed_in", false)
            .remove("account_name")
            .remove("account_email")
            .apply()
    }

    fun deleteAccountAndData() {
        prefs.edit().clear().apply()
    }
}
