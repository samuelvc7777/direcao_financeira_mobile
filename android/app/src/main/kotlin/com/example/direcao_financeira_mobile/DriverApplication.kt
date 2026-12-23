package com.example.direcao_financeira_mobile

import android.app.Application
import com.google.mlkit.common.internal.CommonComponentRegistrar
import com.google.mlkit.common.sdkinternal.MlKitContext
import com.google.mlkit.common.sdkinternal.SharedPrefManager
import com.google.mlkit.vision.common.internal.VisionCommonRegistrar
import com.google.mlkit.vision.text.internal.TextRegistrar

class DriverApplication : Application() {
    var mlKitStatus = "ML Kit ainda não inicializado"
        private set

    override fun onCreate() {
        super.onCreate()
        // Build 155 failed in InputImage when discovery left SharedPrefManager absent.
        // Keep this list in sync with the ML Kit registrars in the merged manifest
        // when updating the SDK or adding a new detector.
        mlKitStatus = try {
            val kit = MlKitContext.initializeIfNeeded(
                this,
                listOf(CommonComponentRegistrar(), VisionCommonRegistrar(), TextRegistrar()),
            )
            val preferences: SharedPrefManager? = kit.get(SharedPrefManager::class.java)
            if (preferences != null) "ML Kit · SharedPrefManager disponível"
            else "ML Kit · SharedPrefManager ausente"
        } catch (error: Exception) {
            // Keep the rest of the app and the diagnostic panel accessible.
            "Falha ao iniciar ML Kit · " + error.javaClass.simpleName
        }
    }
}
