package net.htkenterprises.shizuku

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import net.htkenterprises.shizuku.audio.AmbientSoundEngine
import net.htkenterprises.shizuku.audio.HapticsManager
import net.htkenterprises.shizuku.services.BillingManager
import net.htkenterprises.shizuku.services.GardenStorage
import net.htkenterprises.shizuku.ui.ShizukuApp
import net.htkenterprises.shizuku.ui.theme.ShizukuTheme

class MainActivity : ComponentActivity() {
    private lateinit var billingManager: BillingManager

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        billingManager = BillingManager(this).also { it.connect() }
        val storage = GardenStorage(this)
        val haptics = HapticsManager(this)
        AmbientSoundEngine.start()

        setContent {
            ShizukuTheme {
                ShizukuApp(
                    billingManager = billingManager,
                    storage = storage,
                    haptics = haptics
                )
            }
        }
    }

    override fun onResume() {
        super.onResume()
        AmbientSoundEngine.start()
        billingManager.queryPurchases()
    }

    override fun onPause() {
        super.onPause()
        AmbientSoundEngine.stopRake()
    }

    override fun onDestroy() {
        super.onDestroy()
        billingManager.endConnection()
        AmbientSoundEngine.stop()
    }
}
