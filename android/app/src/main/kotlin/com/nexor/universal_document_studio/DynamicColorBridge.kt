package com.nexor.universal_document_studio

import android.content.Context
import android.content.res.Resources
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class DynamicColorBridge(context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.nexor.universal_document_studio/dynamic_color"
        private const val METHOD_READ_PALETTES = "readPalettes"

        private val PRIMARY_RESOURCES = intArrayOf(
            android.R.color.system_accent1_1000,
            android.R.color.system_accent1_900,
            android.R.color.system_accent1_800,
            android.R.color.system_accent1_700,
            android.R.color.system_accent1_600,
            android.R.color.system_accent1_500,
            android.R.color.system_accent1_400,
            android.R.color.system_accent1_300,
            android.R.color.system_accent1_200,
            android.R.color.system_accent1_100,
            android.R.color.system_accent1_50,
            android.R.color.system_accent1_10,
            android.R.color.system_accent1_0,
        )
        private val SECONDARY_RESOURCES = intArrayOf(
            android.R.color.system_accent2_1000,
            android.R.color.system_accent2_900,
            android.R.color.system_accent2_800,
            android.R.color.system_accent2_700,
            android.R.color.system_accent2_600,
            android.R.color.system_accent2_500,
            android.R.color.system_accent2_400,
            android.R.color.system_accent2_300,
            android.R.color.system_accent2_200,
            android.R.color.system_accent2_100,
            android.R.color.system_accent2_50,
            android.R.color.system_accent2_10,
            android.R.color.system_accent2_0,
        )
        private val TERTIARY_RESOURCES = intArrayOf(
            android.R.color.system_accent3_1000,
            android.R.color.system_accent3_900,
            android.R.color.system_accent3_800,
            android.R.color.system_accent3_700,
            android.R.color.system_accent3_600,
            android.R.color.system_accent3_500,
            android.R.color.system_accent3_400,
            android.R.color.system_accent3_300,
            android.R.color.system_accent3_200,
            android.R.color.system_accent3_100,
            android.R.color.system_accent3_50,
            android.R.color.system_accent3_10,
            android.R.color.system_accent3_0,
        )
        private val NEUTRAL_RESOURCES = intArrayOf(
            android.R.color.system_neutral1_1000,
            android.R.color.system_neutral1_900,
            android.R.color.system_neutral1_800,
            android.R.color.system_neutral1_700,
            android.R.color.system_neutral1_600,
            android.R.color.system_neutral1_500,
            android.R.color.system_neutral1_400,
            android.R.color.system_neutral1_300,
            android.R.color.system_neutral1_200,
            android.R.color.system_neutral1_100,
            android.R.color.system_neutral1_50,
            android.R.color.system_neutral1_10,
            android.R.color.system_neutral1_0,
        )
        private val NEUTRAL_VARIANT_RESOURCES = intArrayOf(
            android.R.color.system_neutral2_1000,
            android.R.color.system_neutral2_900,
            android.R.color.system_neutral2_800,
            android.R.color.system_neutral2_700,
            android.R.color.system_neutral2_600,
            android.R.color.system_neutral2_500,
            android.R.color.system_neutral2_400,
            android.R.color.system_neutral2_300,
            android.R.color.system_neutral2_200,
            android.R.color.system_neutral2_100,
            android.R.color.system_neutral2_50,
            android.R.color.system_neutral2_10,
            android.R.color.system_neutral2_0,
        )
    }

    private val resources: Resources = context.applicationContext.resources

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != METHOD_READ_PALETTES) {
            result.notImplemented()
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success(null)
            return
        }
        try {
            result.success(
                mapOf(
                    "primary" to readPalette(PRIMARY_RESOURCES),
                    "secondary" to readPalette(SECONDARY_RESOURCES),
                    "tertiary" to readPalette(TERTIARY_RESOURCES),
                    "neutral" to readPalette(NEUTRAL_RESOURCES),
                    "neutralVariant" to readPalette(NEUTRAL_VARIANT_RESOURCES),
                ),
            )
        } catch (error: Exception) {
            result.error(
                "dynamic_color_unavailable",
                "Could not read system colors",
                null,
            )
        }
    }

    private fun readPalette(resourceIds: IntArray): List<Int> {
        return resourceIds.map { resources.getColor(it, null) }
    }
}
